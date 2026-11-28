// build step: the sprite sheet png (and its normal override png) -> gpu texel files.
// colors:   4 bit palette indices, 8 pixels per little endian u32 texel
// material: 8 bits per pixel (normal index | height << 5), 4 pixels per u32 texel;
//           computed from each tile's silhouette, overridden where normals.png is painted
// each file: u32 width in texels, u32 height in pixels, then the texels row by row.
// usage: sheet <sheet.png> <normals.png> <colors.bin> <material.bin>
const std = @import("std");
const palette = @import("palette");
const normals = @import("normals");

pub const Error = error{
    NotPng,
    Unsupported,
    BadFilter,
    ColorNotInPalette,
    Truncated,
    SizeMismatch,
} || std.mem.Allocator.Error;

pub const tile_px = 16;
const max_height = 3;
const height_shift = 5;

pub const Rgba = struct {
    w: u32,
    h: u32,
    px: []u8,

    fn at(self: Rgba, x: usize, y: usize) *const [4]u8 {
        return self.px[(y * self.w + x) * 4 ..][0..4];
    }
};

pub const Texels = struct {
    w_texels: u32,
    h: u32,
    texels: []u32,
};

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 5) return error.Usage;
    const io = init.io;
    const gpa = init.gpa;
    const sheet = try load(io, gpa, argv[1]);
    defer gpa.free(sheet.px);
    const paint = try load(io, gpa, argv[2]);
    defer gpa.free(paint.px);

    const colors = pack_colors(gpa, sheet) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer gpa.free(colors.texels);
    const mat = try pack_material(gpa, sheet, paint);
    defer gpa.free(mat.texels);
    try write(io, argv[3], colors);
    try write(io, argv[4], mat);
}

fn load(io: std.Io, gpa: std.mem.Allocator, path: []const u8) !Rgba {
    const png = try std.Io.Dir.cwd().readFileAlloc(io, path, gpa, .unlimited);
    defer gpa.free(png);
    return decode(gpa, png) catch |err| {
        std.log.err("{s}: {s}", .{ path, @errorName(err) });
        return err;
    };
}

fn write(io: std.Io, path: []const u8, t: Texels) !void {
    const f = try std.Io.Dir.cwd().createFile(io, path, .{});
    defer f.close(io);
    var buf: [4096]u8 = undefined;
    var w = f.writer(io, &buf);
    const head = [2]u32{ t.w_texels, t.h };
    try w.interface.writeAll(std.mem.sliceAsBytes(&head));
    try w.interface.writeAll(std.mem.sliceAsBytes(t.texels));
    try w.interface.flush();
}

fn be32(b: []const u8) u32 {
    return std.mem.readInt(u32, b[0..4], .big);
}

// 8 bit rgba, non interlaced pngs only
pub fn decode(gpa: std.mem.Allocator, png: []const u8) Error!Rgba {
    const sig = "\x89PNG\r\n\x1a\n";
    if (png.len < sig.len or !std.mem.eql(u8, png[0..sig.len], sig)) return error.NotPng;
    var idat: std.ArrayList(u8) = .empty;
    defer idat.deinit(gpa);
    var w: u32 = 0;
    var h: u32 = 0;
    var p: usize = sig.len;
    while (p + 12 <= png.len) {
        const len = be32(png[p..]);
        const kind = png[p + 4 .. p + 8];
        if (p + 12 + len > png.len) return error.Truncated;
        const data = png[p + 8 .. p + 8 + len];
        if (std.mem.eql(u8, kind, "IHDR")) {
            w = be32(data);
            h = be32(data[4..]);
            if (data[8] != 8 or data[9] != 6 or data[12] != 0) return error.Unsupported;
        } else if (std.mem.eql(u8, kind, "IDAT")) {
            try idat.appendSlice(gpa, data);
        } else if (std.mem.eql(u8, kind, "IEND")) break;
        p += 12 + len;
    }
    if (w == 0 or h == 0) return error.NotPng;

    const stride = w * 4;
    const raw = try gpa.alloc(u8, (stride + 1) * h);
    defer gpa.free(raw);
    var in: std.Io.Reader = .fixed(idat.items);
    var window: [std.compress.flate.max_window_len]u8 = undefined;
    var z: std.compress.flate.Decompress = .init(&in, .zlib, &window);
    z.reader.readSliceAll(raw) catch return error.Truncated;

    const px = try gpa.alloc(u8, stride * h);
    errdefer gpa.free(px);
    const zero_row = try gpa.alloc(u8, stride);
    defer gpa.free(zero_row);
    @memset(zero_row, 0);
    for (0..h) |y| {
        const line = raw[y * (stride + 1) ..][0 .. stride + 1];
        const prev = if (y == 0) zero_row else px[(y - 1) * stride ..][0..stride];
        try unfilter(line[0], line[1..], prev, px[y * stride ..][0..stride]);
    }
    return .{ .w = w, .h = h, .px = px };
}

fn unfilter(filter: u8, src: []const u8, prev: []const u8, out: []u8) Error!void {
    for (src, 0..) |x, i| {
        const a: u8 = if (i >= 4) out[i - 4] else 0;
        const b = prev[i];
        const c: u8 = if (i >= 4) prev[i - 4] else 0;
        out[i] = x +% switch (filter) {
            0 => 0,
            1 => a,
            2 => b,
            3 => @as(u8, @intCast((@as(u16, a) + b) / 2)),
            4 => paeth(a, b, c),
            else => return error.BadFilter,
        };
    }
}

fn paeth(a: u8, b: u8, c: u8) u8 {
    const p = @as(i16, a) + b - c;
    const pa = @abs(p - a);
    const pb = @abs(p - b);
    const pc = @abs(p - c);
    if (pa <= pb and pa <= pc) return a;
    return if (pb <= pc) b else c;
}

fn color_index(px: *const [4]u8) Error!u4 {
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

pub fn pack_material(gpa: std.mem.Allocator, sheet: Rgba, paint: Rgba) Error!Texels {
    if (paint.w != sheet.w or paint.h != sheet.h) return error.SizeMismatch;
    if (sheet.w % tile_px != 0 or sheet.h % tile_px != 0) return error.Unsupported;
    const per = 4;
    const texels = try gpa.alloc(u32, sheet.w / per * sheet.h);
    @memset(texels, 0);
    var tile: [tile_px][tile_px]u8 = undefined;
    for (0..sheet.h / tile_px) |ty| for (0..sheet.w / tile_px) |tx| {
        tile_material(sheet, tx, ty, &tile);
        for (0..tile_px) |y| for (0..tile_px) |x| {
            const sx = tx * tile_px + x;
            const sy = ty * tile_px + y;
            const m = painted(paint.at(sx, sy)) orelse tile[y][x];
            texels[sy * (sheet.w / per) + sx / per] |= @as(u32, m) << @intCast(sx % per * 8);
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

test "paeth and color index" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 10), paeth(10, 20, 20));
    try t.expectEqual(@as(u8, 20), paeth(10, 20, 10));
    try t.expectEqual(@as(u4, 0), try color_index(&.{ 1, 2, 3, 0 }));
    try t.expectEqual(@as(u4, 15), try color_index(&.{ 0xdf, 0xe9, 0xf5, 255 }));
    try t.expectError(error.ColorNotInPalette, color_index(&.{ 1, 2, 3, 255 }));
}

test "decode the game sheet" {
    const gpa = std.testing.allocator;
    const img = try decode(gpa, @embedFile("sheet_png"));
    defer gpa.free(img.px);
    const s = try pack_colors(gpa, img);
    defer gpa.free(s.texels);
    try std.testing.expectEqual(@as(u32, 1664 / 8), s.w_texels);
    try std.testing.expectEqual(@as(u32, 1216), s.h);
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
    const m = try pack_material(gpa, sheet, .{ .w = w, .h = tile_px, .px = &none });
    defer gpa.free(m.texels);
    const at = struct {
        fn f(tx: []const u32, x: usize, y: usize) u8 {
            return @truncate(tx[y * (w / 4) + x / 4] >> @intCast(x % 4 * 8));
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
    const m2 = try pack_material(gpa, sheet, .{ .w = w, .h = tile_px, .px = &paint });
    defer gpa.free(m2.texels);
    const v = at(m2.texels, tile_px + 8, 8);
    try t.expectEqual(@as(u8, 3), v >> height_shift);
    try t.expect(normals.vector(v & 31)[0] > 0.4);
}
