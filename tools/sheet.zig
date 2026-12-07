//! build step: the sprite sheet png and its normal and elevation pngs to gpu texel files

// colors:   4 bit palette indices, 8 pixels per little endian u32 texel
// material: 16 bits per pixel (normal index | height << 5 | elevation << 7), 2 pixels per
//           u32 texel; normal and height computed from each tile's silhouette, overridden
//           where normals.png is painted; elevation (art px a terrain pixel stands above its
//           ground point, plateau tops and cliffs) is the red of elevation.png where opaque
// each file: u32 width in texels, u32 height in pixels, then the texels row by row.
// usage: sheet <sheet.png> <normals.png> <elevation.png> <colors.bin> <material.bin> <pack.png>
// the pack (bladepack.zig, the blade frames) goes under the sheet; normals.png and elevation.png
// cover the sheet alone, the pack's rows are unpainted
const std = @import("std");
const palette = @import("palette");
const normals = @import("normals");

const png = @import("png.zig");

pub const Error = error{ ColorNotInPalette, SizeMismatch } || png.Error;

pub const tile_px = 16;
const max_height = 3;
const height_shift = 5;
pub const elevation_shift = 7;
pub const max_elevation = 127;

const Rgba = png.Rgba;

pub const Texels = struct {
    w_texels: u32,
    h: u32,
    texels: []u32,
};

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 7) return error.Usage;
    const io = init.io;
    const gpa = init.gpa;
    const drawn = try load(io, gpa, argv[1]);
    defer gpa.free(drawn.px);
    const pack = try load(io, gpa, argv[6]);
    defer gpa.free(pack.px);
    const sheet = try stacked(gpa, drawn, pack);
    defer gpa.free(sheet.px);
    const paint = try load(io, gpa, argv[2]);
    defer gpa.free(paint.px);
    const lift = try load(io, gpa, argv[3]);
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

pub fn load(io: std.Io, gpa: std.mem.Allocator, path: []const u8) !Rgba {
    const bytes = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    defer gpa.free(bytes);
    return png.decode(gpa, bytes) catch |err| {
        std.log.err("{s}: {s}", .{ path, @errorName(err) });
        return err;
    };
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

pub fn color_index(px: *const [4]u8) Error!u4 {
    if (px[3] == 0) return 0;
    if (px[3] != 255) return error.ColorNotInPalette;
    const c = @as(u32, px[0]) << 16 | @as(u32, px[1]) << 8 | px[2];
    for (palette.rgb[1..], 1..) |p, i| if (p == c) return @intCast(i);
    return error.ColorNotInPalette;
}

pub fn pack_colors(gpa: std.mem.Allocator, img: Rgba) Error!Texels {
    if (img.w % 8 != 0) return error.Unsupported;
    const per = 8;
    const texels = try gpa.alloc(u32, img.w / per * img.h);
    errdefer gpa.free(texels);
    for (0..img.h) |y| for (0..img.w / per) |tx| {
        var t: u32 = 0;
        for (0..per) |k| t |= @as(u32, try color_index(img.at(tx * per + k, y))) << @intCast(k * 4);
        texels[y * (img.w / per) + tx] = t;
    };
    return .{ .w_texels = img.w / per, .h = img.h, .texels = texels };
}

// the pack's rows under the drawn sheet
pub fn stacked(gpa: std.mem.Allocator, drawn: Rgba, pack: Rgba) Error!Rgba {
    if (pack.w != drawn.w) return error.SizeMismatch;
    const px = try gpa.alloc(u8, drawn.px.len + pack.px.len);
    @memcpy(px[0..drawn.px.len], drawn.px);
    @memcpy(px[drawn.px.len..], pack.px);
    return .{ .w = drawn.w, .h = drawn.h + pack.h, .px = px };
}

// normals.png and elevation.png cover the drawn rows; rows under them are unpainted
pub fn pack_material(gpa: std.mem.Allocator, sheet: Rgba, paint: Rgba, lift: Rgba) Error!Texels {
    if (paint.w != sheet.w or paint.h > sheet.h) return error.SizeMismatch;
    if (lift.w != sheet.w or lift.h != paint.h) return error.SizeMismatch;
    if (sheet.w % tile_px != 0 or sheet.h % tile_px != 0) return error.Unsupported;
    const per = 2;
    const texels = try gpa.alloc(u32, sheet.w / per * sheet.h);
    @memset(texels, 0);
    var tile: [tile_px][tile_px]u8 = undefined;
    for (0..sheet.h / tile_px) |ty| for (0..sheet.w / tile_px) |tx| {
        tile_material(sheet, tx, ty, &tile);
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const sx = tx * tile_px + x;
            const sy = ty * tile_px + y;
            const drawn = sy < paint.h;
            const m: u32 = (if (drawn) painted(paint.at(sx, sy)) else null) orelse tile[y][x];
            const l = if (drawn) lift.at(sx, sy) else &[4]u8{ 0, 0, 0, 0 };
            const e: u32 = if (l[3] == 0) 0 else @min(l[0], max_elevation);
            const word = m | e << elevation_shift;
            texels[sy * (sheet.w / per) + sx / per] |= word << @intCast(sx % per * 16);
        };
    };
    return .{ .w_texels = sheet.w / per, .h = sheet.h, .texels = texels };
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
    return @as(u8, @intCast(normals.nearest(v))) | height << height_shift;
}

// silhouette bevel of one tile: height is the distance to the nearest clear pixel of the
// tile (capped), the normal points down that distance slope; opaque tiles are flat ground
fn tile_material(sheet: Rgba, tx: usize, ty: usize, out: *[tile_px][tile_px]u8) void {
    const far = 255;
    var d: [tile_px][tile_px]u8 = undefined;
    var any_clear = false;
    for (0..tile_px) |y| for (0..tile_px) |x| {
        const clear = sheet.at(tx * tile_px + x, ty * tile_px + y)[3] == 0;
        any_clear = any_clear or clear;
        d[y][x] = if (clear) 0 else far;
    };
    if (!any_clear) {
        out.* = @splat(@splat(0));
        return;
    }
    // chebyshev distance transform, forward then backward pass
    for (0..tile_px) |y| for (0..tile_px) |x| {
        var m = d[y][x];
        if (x > 0) m = @min(m, d[y][x - 1] +| 1);
        if (y > 0) {
            m = @min(m, d[y - 1][x] +| 1);
            if (x > 0) m = @min(m, d[y - 1][x - 1] +| 1);
            if (x + 1 < tile_px) m = @min(m, d[y - 1][x + 1] +| 1);
        }
        d[y][x] = m;
    };
    var y: usize = tile_px;
    while (y > 0) {
        y -= 1;
        var x: usize = tile_px;
        while (x > 0) {
            x -= 1;
            var m = d[y][x];
            if (x + 1 < tile_px) m = @min(m, d[y][x + 1] +| 1);
            if (y + 1 < tile_px) {
                m = @min(m, d[y + 1][x] +| 1);
                if (x + 1 < tile_px) m = @min(m, d[y + 1][x + 1] +| 1);
                if (x > 0) m = @min(m, d[y + 1][x - 1] +| 1);
            }
            d[y][x] = m;
        }
    }
    for (0..tile_px) |py| for (0..tile_px) |px| {
        const h = @min(d[py][px], max_height);
        if (h == 0) {
            out[py][px] = 0;
            continue;
        }
        const capped = struct {
            fn at(dd: *const [tile_px][tile_px]u8, cx: usize, cy: usize) f32 {
                return @floatFromInt(@min(dd[cy][cx], max_height));
            }
        };
        const gx = capped.at(&d, @min(px + 1, tile_px - 1), py) - capped.at(&d, px -| 1, py);
        const gy = capped.at(&d, px, @min(py + 1, tile_px - 1)) - capped.at(&d, px, py -| 1);
        const n = if (h == max_height) normals.flat else normals.index(-gx, -gy, h == 1);
        out[py][px] = @as(u8, @intCast(n)) | @as(u8, h) << height_shift;
    };
}

test "color index" {
    const t = std.testing;
    try t.expectEqual(@as(u4, 0), try color_index(&.{ 1, 2, 3, 0 }));
    try t.expectEqual(@as(u4, 15), try color_index(&.{ 0xdf, 0xe9, 0xf5, 255 }));
    try t.expectError(error.ColorNotInPalette, color_index(&.{ 1, 2, 3, 255 }));
}

test "decode the game sheet" {
    const gpa = std.testing.allocator;
    const img = try png.decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    const s = try pack_colors(gpa, img);
    defer gpa.free(s.texels);
    try std.testing.expectEqual(@as(u32, 3328 / 8), s.w_texels);
    try std.testing.expectEqual(@as(u32, 2560), s.h);
    // tile (0,0) is solid ink, tile (1,0) is lime grass at its first pixel
    try std.testing.expectEqual(@as(u32, 0x11111111), s.texels[0]);
    try std.testing.expectEqual(@as(u4, 8), @as(u4, @truncate(s.texels[2])));
}

test "material: opaque tiles are flat ground, silhouettes bevel" {
    const t = std.testing;
    const gpa = t.allocator;
    // two tiles side by side: left fully opaque, right an opaque 8x8 square in the middle
    const w = 2 * tile_px;
    var px: [w * tile_px * 4]u8 = @splat(0);
    for (0..tile_px) |y| for (0..w) |x| {
        const in_square = x >= tile_px + 4 and x < tile_px + 12 and y >= 4 and y < 12;
        if (x < tile_px or in_square) px[(y * w + x) * 4 + 3] = 255;
    };
    var none: [w * tile_px * 4]u8 = @splat(0);
    const sheet: Rgba = .{ .w = w, .h = tile_px, .px = &px };
    const flat: Rgba = .{ .w = w, .h = tile_px, .px = &none };
    const m = try pack_material(gpa, sheet, flat, flat);
    defer gpa.free(m.texels);
    const at = struct {
        fn f(tx: []const u32, x: usize, y: usize) u8 {
            return @truncate(tx[y * (w / 2) + x / 2] >> @intCast(x % 2 * 16));
        }
    }.f;
    try t.expectEqual(@as(u8, 0), at(m.texels, 5, 5));
    // square edge: height 1, steep, facing left
    const left_edge = at(m.texels, tile_px + 4, 8);
    try t.expectEqual(@as(u8, 1), left_edge >> height_shift);
    try t.expectEqual(@as(u8, @intCast(normals.index(-1, 0, true))), left_edge & 31);
    // square middle: height 3 plateau, flat
    try t.expectEqual(@as(u8, 3 << height_shift), at(m.texels, tile_px + 8, 8));
    // clear pixels stay 0
    try t.expectEqual(@as(u8, 0), at(m.texels, tile_px + 1, 1));

    // a painted pixel overrides: normal pointing right, full height
    var paint: [w * tile_px * 4]u8 = @splat(0);
    const p = (8 * w + tile_px + 8) * 4;
    paint[p..][0..4].* = .{ 255, 128, 128, 255 };
    const m2 = try pack_material(gpa, sheet, .{ .w = w, .h = tile_px, .px = &paint }, flat);
    defer gpa.free(m2.texels);
    const v = at(m2.texels, tile_px + 8, 8);
    try t.expectEqual(@as(u8, 3), v >> height_shift & 3);
    try t.expect(normals.vector(v & 31)[0] > 0.4);

    // elevation: the red of an opaque elevation pixel, clamped, in the top bits
    var lift: [w * tile_px * 4]u8 = @splat(0);
    lift[(3 * w + 5) * 4 ..][0..4].* = .{ 40, 0, 0, 255 };
    lift[(3 * w + 6) * 4 ..][0..4].* = .{ 200, 0, 0, 255 };
    lift[(3 * w + 7) * 4 ..][0..4].* = .{ 90, 0, 0, 0 };
    const m3 = try pack_material(gpa, sheet, flat, .{ .w = w, .h = tile_px, .px = &lift });
    defer gpa.free(m3.texels);
    const word = struct {
        fn f(tx: []const u32, x: usize, y: usize) u32 {
            return tx[y * (w / 2) + x / 2] >> @intCast(x % 2 * 16) & 0xffff;
        }
    }.f;
    try t.expectEqual(@as(u32, 40), word(m3.texels, 5, 3) >> elevation_shift);
    try t.expectEqual(@as(u32, max_elevation), word(m3.texels, 6, 3) >> elevation_shift);
    try t.expectEqual(@as(u32, 0), word(m3.texels, 7, 3) >> elevation_shift);
}

test "the pack's rows under the painted maps get the computed bevel and no elevation" {
    const t = std.testing;
    const gpa = t.allocator;
    var drawn_px: [tile_px * tile_px * 4]u8 = @splat(0);
    var pack_px: [tile_px * tile_px * 4]u8 = @splat(0);
    pack_px[(8 * tile_px + 8) * 4 ..][0..4].* = .{ 0, 0, 0, 255 };
    var paint_px: [tile_px * tile_px * 4]u8 = @splat(255);
    const drawn: Rgba = .{ .w = tile_px, .h = tile_px, .px = &drawn_px };
    const sheet = try stacked(gpa, drawn, .{ .w = tile_px, .h = tile_px, .px = &pack_px });
    defer gpa.free(sheet.px);
    try t.expectEqual(2 * tile_px, sheet.h);
    const paint: Rgba = .{ .w = tile_px, .h = tile_px, .px = &paint_px };
    const m = try pack_material(gpa, sheet, paint, paint);
    defer gpa.free(m.texels);
    const at = tile_px + 8;
    const word = m.texels[at * (tile_px / 2) + 4] & 0xffff;
    try t.expectEqual(@as(u32, 0), word >> elevation_shift);
    try t.expectEqual(@as(u32, 1), word >> height_shift & 3);
    try t.expectError(error.SizeMismatch, stacked(gpa, drawn, .{ .w = 8, .h = 0, .px = &.{} }));
}
