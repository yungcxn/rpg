// build step: rgba png -> 4 bit palette indices, 8 pixels per little endian u32 texel.
// out file: u32 width in texels, u32 height in pixels, then the texels row by row.
const std = @import("std");
const palette = @import("palette");

pub const Error = error{
    NotPng,
    Unsupported,
    BadFilter,
    ColorNotInPalette,
    Truncated,
} || std.mem.Allocator.Error;

pub const Sheet = struct {
    w_texels: u32,
    h: u32,
    texels: []u32,
};

pub fn main(init: std.process.Init) !void {
    const argv = try init.minimal.args.toSlice(init.arena.allocator());
    if (argv.len != 3) return error.Usage;
    const io = init.io;
    const cwd = std.Io.Dir.cwd();
    const png = try cwd.readFileAlloc(io, argv[1], init.gpa, .unlimited);
    defer init.gpa.free(png);
    const sheet = decode(init.gpa, png) catch |err| {
        std.log.err("{s}: {s}", .{ argv[1], @errorName(err) });
        return err;
    };
    defer init.gpa.free(sheet.texels);
    const head = [2]u32{ sheet.w_texels, sheet.h };
    const f = try cwd.createFile(io, argv[2], .{});
    defer f.close(io);
    var buf: [4096]u8 = undefined;
    var w = f.writer(io, &buf);
    try w.interface.writeAll(std.mem.sliceAsBytes(&head));
    try w.interface.writeAll(std.mem.sliceAsBytes(sheet.texels));
    try w.interface.flush();
}

fn be32(b: []const u8) u32 {
    return std.mem.readInt(u32, b[0..4], .big);
}

pub fn decode(gpa: std.mem.Allocator, png: []const u8) Error!Sheet {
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
            // 8 bit depth, rgba, no interlace
            if (data[8] != 8 or data[9] != 6 or data[12] != 0) return error.Unsupported;
            if (w % 8 != 0) return error.Unsupported;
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

    const texels = try gpa.alloc(u32, w / 8 * h);
    errdefer gpa.free(texels);
    const rows = try gpa.alloc(u8, stride * 2);
    defer gpa.free(rows);
    var prev = rows[0..stride];
    var cur = rows[stride..];
    @memset(prev, 0);
    for (0..h) |y| {
        const line = raw[y * (stride + 1) ..][0 .. stride + 1];
        try unfilter(line[0], line[1..], prev, cur);
        for (0..w / 8) |tx| {
            var t: u32 = 0;
            for (0..8) |k| {
                const px = cur[(tx * 8 + k) * 4 ..][0..4];
                t |= @as(u32, try index(px)) << @intCast(k * 4);
            }
            texels[y * (w / 8) + tx] = t;
        }
        std.mem.swap([]u8, &prev, &cur);
    }
    return .{ .w_texels = w / 8, .h = h, .texels = texels };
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

fn index(px: *const [4]u8) Error!u4 {
    if (px[3] == 0) return 0;
    if (px[3] != 255) return error.ColorNotInPalette;
    const c = @as(u32, px[0]) << 16 | @as(u32, px[1]) << 8 | px[2];
    for (palette.rgb[1..], 1..) |p, i| if (p == c) return @intCast(i);
    return error.ColorNotInPalette;
}

test "paeth and index" {
    const t = std.testing;
    try t.expectEqual(@as(u8, 10), paeth(10, 20, 20));
    try t.expectEqual(@as(u8, 20), paeth(10, 20, 10));
    try t.expectEqual(@as(u4, 0), try index(&.{ 1, 2, 3, 0 }));
    try t.expectEqual(@as(u4, 15), try index(&.{ 0xdf, 0xe9, 0xf5, 255 }));
    try t.expectError(error.ColorNotInPalette, index(&.{ 1, 2, 3, 255 }));
}

test "decode the game sheet" {
    const png = @embedFile("sheet_png");
    const s = try decode(std.testing.allocator, png);
    defer std.testing.allocator.free(s.texels);
    try std.testing.expectEqual(@as(u32, 1664 / 8), s.w_texels);
    try std.testing.expectEqual(@as(u32, 1216), s.h);
    // tile (0,0) is solid ink, tile (1,0) is lime grass at its first pixel
    try std.testing.expectEqual(@as(u32, 0x11111111), s.texels[0]);
    try std.testing.expectEqual(@as(u4, 8), @as(u4, @truncate(s.texels[2])));
}
