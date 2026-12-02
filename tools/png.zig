// 8 bit rgba png, non interlaced: decode for the sheet build, encode for the art tool.
const std = @import("std");
const flate = std.compress.flate;

pub const Error = error{ NotPng, Unsupported, BadFilter, Truncated } || std.mem.Allocator.Error;

const signature = "\x89PNG\r\n\x1a\n";
const rgba8 = [5]u8{ 8, 6, 0, 0, 0 };
const filter_sub = 1;

pub const Rgba = struct {
    w: u32,
    h: u32,
    px: []u8,

    pub fn at(self: Rgba, x: usize, y: usize) *[4]u8 {
        return self.px[(y * self.w + x) * 4 ..][0..4];
    }
};

fn be32(b: []const u8) u32 {
    return std.mem.readInt(u32, b[0..4], .big);
}

pub fn decode(gpa: std.mem.Allocator, png: []const u8) Error!Rgba {
    if (png.len < signature.len or !std.mem.eql(u8, png[0..signature.len], signature))
        return error.NotPng;
    var idat: std.ArrayList(u8) = .empty;
    defer idat.deinit(gpa);
    var w: u32 = 0;
    var h: u32 = 0;
    var p: usize = signature.len;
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
    var window: [flate.max_window_len]u8 = undefined;
    var z: flate.Decompress = .init(&in, .zlib, &window);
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

// every row with the sub filter: flat pixel art runs turn into zeros that deflate well
pub fn encode(gpa: std.mem.Allocator, img: Rgba) Error![]u8 {
    const stride = img.w * 4;
    const raw = try gpa.alloc(u8, (stride + 1) * img.h);
    defer gpa.free(raw);
    for (0..img.h) |y| {
        const row = img.px[y * stride ..][0..stride];
        const line = raw[y * (stride + 1) ..][0 .. stride + 1];
        line[0] = filter_sub;
        for (line[1..], row, 0..) |*o, v, i| o.* = v -% (if (i >= 4) row[i - 4] else 0);
    }

    // the compressor needs room in its output buffer from the start
    var zout: std.Io.Writer.Allocating = try .initCapacity(gpa, raw.len / 4 + 64);
    defer zout.deinit();
    var window: [flate.max_window_len]u8 = undefined;
    var z = flate.Compress.init(&zout.writer, &window, .zlib, .default) catch
        return error.OutOfMemory;
    z.writer.writeAll(raw) catch return error.OutOfMemory;
    z.finish() catch return error.OutOfMemory;

    var out: std.Io.Writer.Allocating = .init(gpa);
    errdefer out.deinit();
    const w = &out.writer;
    var ihdr: [13]u8 = undefined;
    std.mem.writeInt(u32, ihdr[0..4], img.w, .big);
    std.mem.writeInt(u32, ihdr[4..8], img.h, .big);
    ihdr[8..13].* = rgba8;
    w.writeAll(signature) catch return error.OutOfMemory;
    chunk(w, "IHDR", &ihdr) catch return error.OutOfMemory;
    chunk(w, "IDAT", zout.written()) catch return error.OutOfMemory;
    chunk(w, "IEND", "") catch return error.OutOfMemory;
    return out.toOwnedSlice();
}

fn chunk(w: *std.Io.Writer, kind: *const [4]u8, data: []const u8) !void {
    try w.writeInt(u32, @intCast(data.len), .big);
    try w.writeAll(kind);
    try w.writeAll(data);
    var crc: std.hash.Crc32 = .init();
    crc.update(kind);
    crc.update(data);
    try w.writeInt(u32, crc.final(), .big);
}

test "paeth" {
    try std.testing.expectEqual(@as(u8, 10), paeth(10, 20, 20));
    try std.testing.expectEqual(@as(u8, 20), paeth(10, 20, 10));
}

test "encode then decode gives the same pixels" {
    const gpa = std.testing.allocator;
    var px: [5 * 3 * 4]u8 = undefined;
    for (&px, 0..) |*b, i| b.* = @truncate(i * 37);
    const png = try encode(gpa, .{ .w = 5, .h = 3, .px = &px });
    defer gpa.free(png);
    const back = try decode(gpa, png);
    defer gpa.free(back.px);
    try std.testing.expectEqual(@as(u32, 5), back.w);
    try std.testing.expectEqualSlices(u8, &px, back.px);
}

// fuzz (opt-in: `zig build test --fuzz=100K`): any bytes decode or fail, never crash or leak
test "fuzz: decode takes any bytes" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, s: *std.testing.Smith) !void {
            var buf: [512]u8 = undefined;
            const n = s.slice(&buf);
            var bytes = buf[0..n];
            // most inputs start like a png so the fuzzer gets past the signature
            if (s.boolWeighted(1, 3) and n >= signature.len)
                @memcpy(bytes[0..signature.len], signature);
            const img = decode(std.testing.allocator, bytes) catch return;
            std.testing.allocator.free(img.px);
        }
    }.one, .{});
}
