//! build step: the sprite sheet png and its normal and elevation pngs to gpu texel files

// colors:   layout.ColorTexel, palette indices
// material: layout.MaterialTexel; normal and height computed from each tile's silhouette,
//           overridden where normals.png is painted; elevation (art px a terrain pixel stands
//           above its ground point, plateau tops and cliffs) is the red of elevation.png where
//           opaque
// each file: the texel type's blob stamp (u64), u32 width in texels, u32 height in pixels,
// the u64 engine draw.content_hash, then the little endian u32 texels row by row
// usage: sheet <sheet.png> <normals.png> <elevation.png> <colors.bin> <material.bin>
// all three come from tool/derive.zig, of one size: under the drawn rows the bodies and the blade
// pack, unpainted in the normals and the elevation, then the sheet's second page
const std = @import("std");
const palette = @import("palette");
const normals = @import("engine:shader/normals.zig");
const layout = @import("engine:shader/layout.zig");
const bevel = @import("engine:sheet/bevel.zig");
const draw = @import("engine:draw.zig");
const blob = @import("blob");

const png = @import("png");
const image = @import("image");
const art = @import("art");

pub const Error = error{ ColorNotInPalette, SizeMismatch } || png.Error;

const max_height = 3;
const max_elevation = 127;

const Texels = struct {
    w_texels: u32,
    h: u32,
    texels: []u32,
};

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 6) return error.Usage;
    const io = init.io;
    const gpa = init.gpa;
    const sheet = try image.file.read_png(io, gpa, argv[1]);
    defer gpa.free(sheet.px);
    const paint = try image.file.read_png(io, gpa, argv[2]);
    defer gpa.free(paint.px);
    const lift = try image.file.read_png(io, gpa, argv[3]);
    defer gpa.free(lift.px);

    const colors = pack_colors(gpa, sheet) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer gpa.free(colors.texels);
    const mat = try pack_material(gpa, sheet, paint, lift);
    defer gpa.free(mat.texels);
    try write(io, argv[4], layout.ColorTexel, colors);
    try write(io, argv[5], layout.MaterialTexel, mat);
}

pub fn write(io: std.Io, path: []const u8, comptime Texel: type, texels: Texels) !void {
    const file = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer file.close(io);
    var buf: [4096]u8 = undefined;
    var writer = file.writer(io, &buf);
    try writer.interface.writeInt(u64, blob.stamp(Texel), .little);
    try writer.interface.writeInt(u32, texels.w_texels, .little);
    try writer.interface.writeInt(u32, texels.h, .little);
    const hash = draw.content_hash(texels.w_texels, texels.h, texels.texels);
    try writer.interface.writeInt(u64, hash, .little);
    try writer.interface.writeAll(std.mem.sliceAsBytes(texels.texels));
    try writer.interface.flush();
}

pub fn pack_colors(gpa: std.mem.Allocator, img: png.Rgba) Error!Texels {
    const per = layout.color_px;
    if (img.w % per != 0) return error.Unsupported;
    const texels = try gpa.alloc(u32, img.w / per * img.h);
    errdefer gpa.free(texels);
    for (0..img.h) |y| for (0..img.w / per) |tx| {
        var t: u32 = 0;
        for (0..per) |k| {
            const index = try image.palette.index_of(img.at(tx * per + k, y));
            t |= @as(u32, index) << @intCast(k * layout.color_bits);
        }
        texels[y * (img.w / per) + tx] = t;
    };
    return .{ .w_texels = img.w / per, .h = img.h, .texels = texels };
}

fn pack_material(
    gpa: std.mem.Allocator,
    sheet: png.Rgba,
    paint: png.Rgba,
    lift: png.Rgba,
) Error!Texels {
    for ([_]png.Rgba{ paint, lift }) |map| {
        if (map.w != sheet.w or map.h != sheet.h) return error.SizeMismatch;
    }
    if (sheet.w % art.Grid.tile_px != 0 or
        sheet.h % art.Grid.tile_px != 0) return error.Unsupported;
    const per = layout.material_px;
    const texels = try gpa.alloc(u32, sheet.w / per * sheet.h);
    @memset(texels, 0);
    for (0..sheet.h / art.Grid.tile_px) |ty| for (0..sheet.w / art.Grid.tile_px) |tx| {
        const tile = bevel.of(ink_of(sheet, tx, ty));
        for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
            const sx = tx * art.Grid.tile_px + x;
            const sy = ty * art.Grid.tile_px + y;
            const m: u32 = painted(paint.at(sx, sy)) orelse tile[y][x];
            const lift_px = lift.at(sx, sy);
            const e: u32 = if (lift_px[3] == 0) 0 else @min(lift_px[0], max_elevation);
            const word =
                m | layout.put(layout.Material, "elevation", e);
            const shift = sx % per * @bitSizeOf(layout.Material);
            texels[sy * (sheet.w / per) + sx / per] |= word << @intCast(shift);
        };
    };
    return .{ .w_texels = sheet.w / per, .h = sheet.h, .texels = texels };
}

// a tile's inked px, bit x of row y
fn ink_of(sheet: png.Rgba, tx: usize, ty: usize) @Vector(art.Grid.tile_px, u16) {
    var rows: [art.Grid.tile_px]u16 = @splat(0);
    for (&rows, ty * art.Grid.tile_px..) |*row, y| for (0..art.Grid.tile_px) |x| {
        const inked = sheet.at(tx * art.Grid.tile_px + x, y)[3] != 0;
        row.* |= @as(u16, @intFromBool(inked)) << @intCast(x);
    };
    return rows;
}

// the low byte of a material: normal and height (elevation sits above it)
fn normal_height(normal: u32, height: u32) u32 {
    return layout.put(layout.Material, "normal", normal) |
        layout.put(layout.Material, "height", height);
}

// a painted override: rgb is a normal map color, alpha 1..255 sets the height 0..3
fn painted(px: *const [4]u8) ?u8 {
    if (px[3] == 0) return null;
    var v = art.normal_rgb.decode(px[0..3].*);
    const len = @sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
    if (len > 0) for (&v) |*c| {
        c.* /= len;
    };
    const height: u8 = @intFromFloat(@round(@as(f32, @floatFromInt(px[3])) / 255 * max_height));
    return @intCast(normal_height(@intCast(normals.nearest(v)), height));
}

test "decode the game sheet" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    const colors = try pack_colors(gpa, img);
    defer gpa.free(colors.texels);
    try std.testing.expectEqual(@as(u32, 256 * 16 / 8), colors.w_texels);
    try std.testing.expect(colors.h > 2560);
    // tile (0,0) is solid ink, tile (1,0) is lime grass at its first pixel
    try std.testing.expectEqual(@as(u32, 0x11111111), colors.texels[0]);
    try std.testing.expectEqual(@as(u4, 8), @as(u4, @truncate(colors.texels[2])));
}

test "material: opaque tiles are flat ground, silhouettes bevel" {
    const t = std.testing;
    const gpa = t.allocator;
    // two tiles side by side: left fully opaque, right an opaque 8x8 square in the middle
    const w = 2 * art.Grid.tile_px;
    var px: [w * art.Grid.tile_px * 4]u8 = @splat(0);
    for (0..art.Grid.tile_px) |y| for (0..w) |x| {
        const in_square = x >= art.Grid.tile_px + 4 and x < art.Grid.tile_px + 12 and y >= 4 and
            y < 12;
        if (x < art.Grid.tile_px or in_square) px[(y * w + x) * 4 + 3] = 255;
    };
    var none: [w * art.Grid.tile_px * 4]u8 = @splat(0);
    const sheet: png.Rgba = .{ .w = w, .h = art.Grid.tile_px, .px = &px };
    const flat: png.Rgba = .{ .w = w, .h = art.Grid.tile_px, .px = &none };
    const material = try pack_material(gpa, sheet, flat, flat);
    defer gpa.free(material.texels);
    const at = struct {
        fn f(tx: []const u32, x: usize, y: usize) u8 {
            return @truncate(tx[y * (w / 2) + x / 2] >> @intCast(x % 2 * 16));
        }
    }.f;
    try t.expectEqual(@as(u8, 0), at(material.texels, 5, 5));
    // square edge: height 1, steep, facing left
    const left_edge = at(material.texels, art.Grid.tile_px + 4, 8);
    try t.expectEqual(
        1,
        layout.get(layout.Material, "height", left_edge),
    );
    try t.expectEqual(
        normals.index(-1, 0, true),
        layout.get(layout.Material, "normal", left_edge),
    );
    // square middle: height 3 plateau, flat
    try t.expectEqual(normal_height(0, 3), at(material.texels, art.Grid.tile_px + 8, 8));
    // clear pixels stay 0
    try t.expectEqual(@as(u8, 0), at(material.texels, art.Grid.tile_px + 1, 1));

    // a painted pixel overrides: normal pointing right, full height
    var paint: [w * art.Grid.tile_px * 4]u8 = @splat(0);
    const p = (8 * w + art.Grid.tile_px + 8) * 4;
    paint[p..][0..4].* = .{ 255, 128, 128, 255 };
    const m2 = try pack_material(
        gpa,
        sheet,
        .{ .w = w, .h = art.Grid.tile_px, .px = &paint },
        flat,
    );
    defer gpa.free(m2.texels);
    const v = at(m2.texels, art.Grid.tile_px + 8, 8);
    try t.expectEqual(3, layout.get(layout.Material, "height", v));
    try t.expect(normals.vector(layout.get(
        layout.Material,
        "normal",
        v,
    ))[0] > 0.4);

    // elevation: the red of an opaque elevation pixel, clamped, in the top bits
    var lift: [w * art.Grid.tile_px * 4]u8 = @splat(0);
    lift[(3 * w + 5) * 4 ..][0..4].* = .{ 40, 0, 0, 255 };
    lift[(3 * w + 6) * 4 ..][0..4].* = .{ 200, 0, 0, 255 };
    lift[(3 * w + 7) * 4 ..][0..4].* = .{ 90, 0, 0, 0 };
    const m3 = try pack_material(gpa, sheet, flat, .{ .w = w, .h = art.Grid.tile_px, .px = &lift });
    defer gpa.free(m3.texels);
    const word = struct {
        fn f(tx: []const u32, x: usize, y: usize) u32 {
            return tx[y * (w / 2) + x / 2] >> @intCast(x % 2 * 16) & 0xffff;
        }
    }.f;
    try t.expectEqual(
        @as(u32, 40),
        layout.get(
            layout.Material,
            "elevation",
            word(m3.texels, 5, 3),
        ),
    );
    try t.expectEqual(
        @as(u32, max_elevation),
        layout.get(
            layout.Material,
            "elevation",
            word(m3.texels, 6, 3),
        ),
    );
    try t.expectEqual(
        @as(u32, 0),
        layout.get(
            layout.Material,
            "elevation",
            word(m3.texels, 7, 3),
        ),
    );
}
