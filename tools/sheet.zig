//! build step: the sprite sheet png and its normal and elevation pngs to gpu texel files

// colors:   4 bit palette indices, 8 pixels per little endian u32 texel
// material: 16 bits per pixel (layout.Material: normal index, height, elevation), 2 pixels per
//           u32 texel; normal and height computed from each tile's silhouette, overridden
//           where normals.png is painted; elevation (art px a terrain pixel stands above its
//           ground point, plateau tops and cliffs) is the red of elevation.png where opaque
// each file: u32 width in texels, u32 height in pixels, then the texels row by row.
// usage: sheet <sheet.png> <normals.png> <elevation.png> <colors.bin> <material.bin>
// the sheet comes from tools/derive.zig with the blade pack's rows under the drawn ones;
// normals.png and elevation.png cover the drawn rows alone, the pack's rows are unpainted
// FIXME: the color texel layout lives as magic numbers here (per = 8, per = 2, the two u32
// header) and again in src/game/art/base/sheet.zig and tools/ink.zig: one layout every side
// imports (the material word is layout.Material)
// FIXME: colors.bin and material.bin carry no layout stamp while every other bake does
// (blob.zig): a changed bit layout on one side reads garbage instead of failing the build
const std = @import("std");
const palette = @import("palette");
const normals = @import("normals");
const layout = @import("layout");

const png = @import("png");
const image = @import("image");
const art = @import("art");

pub const Error = error{ ColorNotInPalette, SizeMismatch } || png.Error;

const max_height = 3;
pub const max_elevation = 127;

pub const Texels = struct {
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
    try write(io, argv[4], colors);
    try write(io, argv[5], mat);
}

pub fn write(io: std.Io, path: []const u8, t: Texels) !void {
    const f = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer f.close(io);
    var buf: [4096]u8 = undefined;
    var w = f.writer(io, &buf);
    const head = [2]u32{ t.w_texels, t.h };
    try w.interface.writeAll(std.mem.sliceAsBytes(&head));
    try w.interface.writeAll(std.mem.sliceAsBytes(t.texels));
    try w.interface.flush();
}

pub fn pack_colors(gpa: std.mem.Allocator, img: png.Rgba) Error!Texels {
    if (img.w % 8 != 0) return error.Unsupported;
    const per = 8;
    const texels = try gpa.alloc(u32, img.w / per * img.h);
    errdefer gpa.free(texels);
    for (0..img.h) |y| for (0..img.w / per) |tx| {
        var t: u32 = 0;
        for (0..per) |k| {
            const index = try image.palette.index_of(img.at(tx * per + k, y));
            t |= @as(u32, index) << @intCast(k * 4);
        }
        texels[y * (img.w / per) + tx] = t;
    };
    return .{ .w_texels = img.w / per, .h = img.h, .texels = texels };
}

// normals.png and elevation.png cover the drawn rows; rows under them are unpainted
pub fn pack_material(
    gpa: std.mem.Allocator,
    sheet: png.Rgba,
    paint: png.Rgba,
    lift: png.Rgba,
) Error!Texels {
    if (paint.w != sheet.w or paint.h > sheet.h) return error.SizeMismatch;
    if (lift.w != sheet.w or lift.h != paint.h) return error.SizeMismatch;
    if (sheet.w % art.Grid.tile_px != 0 or
        sheet.h % art.Grid.tile_px != 0) return error.Unsupported;
    const per = 2;
    const texels = try gpa.alloc(u32, sheet.w / per * sheet.h);
    @memset(texels, 0);
    var tile: [art.Grid.tile_px][art.Grid.tile_px]u8 = undefined;
    for (0..sheet.h / art.Grid.tile_px) |ty| for (0..sheet.w / art.Grid.tile_px) |tx| {
        tile_material(sheet, tx, ty, &tile);
        for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
            const sx = tx * art.Grid.tile_px + x;
            const sy = ty * art.Grid.tile_px + y;
            const drawn = sy < paint.h;
            const m: u32 = (if (drawn) painted(paint.at(sx, sy)) else null) orelse tile[y][x];
            const l = if (drawn) lift.at(sx, sy) else &[4]u8{ 0, 0, 0, 0 };
            const e: u32 = if (l[3] == 0) 0 else @min(l[0], max_elevation);
            const word = m | layout.put(layout.Material, "elevation", e);
            texels[sy * (sheet.w / per) + sx / per] |= word << @intCast(sx % per * 16);
        };
    };
    return .{ .w_texels = sheet.w / per, .h = sheet.h, .texels = texels };
}

// the low byte of a material: normal and height (elevation sits above it)
fn normal_height(normal: u32, height: u32) u32 {
    return layout.put(layout.Material, "normal", normal) |
        layout.put(layout.Material, "height", height);
}

// a painted override: rgb is a normal map color, alpha 1..255 sets the height 0..3
fn painted(px: *const [4]u8) ?u8 {
    if (px[3] == 0) return null;
    var v: [3]f32 = undefined;
    for (&v, px[0..3]) |*c, b| c.* = @as(f32, @floatFromInt(b)) / 127.5 - 1;
    const len = @sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]);
    if (len > 0) for (&v) |*c| {
        c.* /= len;
    };
    const height: u8 = @intFromFloat(@round(@as(f32, @floatFromInt(px[3])) / 255 * max_height));
    return @intCast(normal_height(@intCast(normals.nearest(v)), height));
}

// silhouette bevel of one tile: height is the distance to the nearest clear pixel of the
// tile (capped), the normal points down that distance slope; opaque tiles are flat ground
fn tile_material(
    sheet: png.Rgba,
    tx: usize,
    ty: usize,
    out: *[art.Grid.tile_px][art.Grid.tile_px]u8,
) void {
    const far = 255;
    var d: [art.Grid.tile_px][art.Grid.tile_px]u8 = undefined;
    var any_clear = false;
    for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
        const clear = sheet.at(tx * art.Grid.tile_px + x, ty * art.Grid.tile_px + y)[3] == 0;
        any_clear = any_clear or clear;
        d[y][x] = if (clear) 0 else far;
    };
    if (!any_clear) {
        out.* = @splat(@splat(0));
        return;
    }
    // chebyshev distance transform, forward then backward pass
    for (0..art.Grid.tile_px) |y| for (0..art.Grid.tile_px) |x| {
        var m = d[y][x];
        if (x > 0) m = @min(m, d[y][x - 1] +| 1);
        if (y > 0) {
            m = @min(m, d[y - 1][x] +| 1);
            if (x > 0) m = @min(m, d[y - 1][x - 1] +| 1);
            if (x + 1 < art.Grid.tile_px) m = @min(m, d[y - 1][x + 1] +| 1);
        }
        d[y][x] = m;
    };
    var y: usize = art.Grid.tile_px;
    while (y > 0) {
        y -= 1;
        var x: usize = art.Grid.tile_px;
        while (x > 0) {
            x -= 1;
            var m = d[y][x];
            if (x + 1 < art.Grid.tile_px) m = @min(m, d[y][x + 1] +| 1);
            if (y + 1 < art.Grid.tile_px) {
                m = @min(m, d[y + 1][x] +| 1);
                if (x + 1 < art.Grid.tile_px) m = @min(m, d[y + 1][x + 1] +| 1);
                if (x > 0) m = @min(m, d[y + 1][x - 1] +| 1);
            }
            d[y][x] = m;
        }
    }
    for (0..art.Grid.tile_px) |py| for (0..art.Grid.tile_px) |px| {
        const h = @min(d[py][px], max_height);
        if (h == 0) {
            out[py][px] = 0;
            continue;
        }
        const capped = struct {
            fn at(dd: *const [art.Grid.tile_px][art.Grid.tile_px]u8, cx: usize, cy: usize) f32 {
                return @floatFromInt(@min(dd[cy][cx], max_height));
            }
        };
        const gx = capped.at(
            &d,
            @min(px + 1, art.Grid.tile_px - 1),
            py,
        ) - capped.at(&d, px -| 1, py);
        const gy = capped.at(
            &d,
            px,
            @min(py + 1, art.Grid.tile_px - 1),
        ) - capped.at(&d, px, py -| 1);
        const n = if (h == max_height) normals.flat else normals.index(-gx, -gy, h == 1);
        out[py][px] = @intCast(normal_height(@intCast(n), h));
    };
}

test "decode the game sheet, the blade pack under its drawn rows" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    const s = try pack_colors(gpa, img);
    defer gpa.free(s.texels);
    try std.testing.expectEqual(@as(u32, 3328 / 8), s.w_texels);
    try std.testing.expect(s.h > 2560);
    // tile (0,0) is solid ink, tile (1,0) is lime grass at its first pixel
    try std.testing.expectEqual(@as(u32, 0x11111111), s.texels[0]);
    try std.testing.expectEqual(@as(u4, 8), @as(u4, @truncate(s.texels[2])));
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
    const m = try pack_material(gpa, sheet, flat, flat);
    defer gpa.free(m.texels);
    const at = struct {
        fn f(tx: []const u32, x: usize, y: usize) u8 {
            return @truncate(tx[y * (w / 2) + x / 2] >> @intCast(x % 2 * 16));
        }
    }.f;
    try t.expectEqual(@as(u8, 0), at(m.texels, 5, 5));
    // square edge: height 1, steep, facing left
    const left_edge = at(m.texels, art.Grid.tile_px + 4, 8);
    try t.expectEqual(1, layout.get(layout.Material, "height", left_edge));
    try t.expectEqual(normals.index(-1, 0, true), layout.get(layout.Material, "normal", left_edge));
    // square middle: height 3 plateau, flat
    try t.expectEqual(normal_height(0, 3), at(m.texels, art.Grid.tile_px + 8, 8));
    // clear pixels stay 0
    try t.expectEqual(@as(u8, 0), at(m.texels, art.Grid.tile_px + 1, 1));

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
    try t.expect(normals.vector(layout.get(layout.Material, "normal", v))[0] > 0.4);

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
        layout.get(layout.Material, "elevation", word(m3.texels, 5, 3)),
    );
    try t.expectEqual(
        @as(u32, max_elevation),
        layout.get(layout.Material, "elevation", word(m3.texels, 6, 3)),
    );
    try t.expectEqual(@as(u32, 0), layout.get(layout.Material, "elevation", word(m3.texels, 7, 3)));
}

test "the pack's rows under the painted maps get the computed bevel and no elevation" {
    const t = std.testing;
    const gpa = t.allocator;
    var sheet_px: [2 * art.Grid.tile_px * art.Grid.tile_px * 4]u8 = @splat(0);
    sheet_px[((art.Grid.tile_px + 8) * art.Grid.tile_px + 8) * 4 ..][0..4].* = .{ 0, 0, 0, 255 };
    var paint_px: [art.Grid.tile_px * art.Grid.tile_px * 4]u8 = @splat(255);
    const sheet: png.Rgba = .{ .w = art.Grid.tile_px, .h = 2 * art.Grid.tile_px, .px = &sheet_px };
    const paint: png.Rgba = .{ .w = art.Grid.tile_px, .h = art.Grid.tile_px, .px = &paint_px };
    const m = try pack_material(gpa, sheet, paint, paint);
    defer gpa.free(m.texels);
    const at = art.Grid.tile_px + 8;
    const word = m.texels[at * (art.Grid.tile_px / 2) + 4] & 0xffff;
    try t.expectEqual(0, layout.get(layout.Material, "elevation", word));
    try t.expectEqual(1, layout.get(layout.Material, "height", word));
}
