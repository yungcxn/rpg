//! png decode to rgba and encode of 8 bit rgba, for the sheet build and the art tools

const std = @import("std");
const flate = std.compress.flate;

pub const Error = error{ NotPng, Unsupported, BadFilter, Truncated } || std.mem.Allocator.Error;

const signature = "\x89PNG\r\n\x1a\n";
const rgba8 = [5]u8{ 8, 6, 0, 0, 0 };
const filter_sub = 1;

const Color = enum(u8) { gray = 0, rgb = 2, palette = 3, gray_alpha = 4, rgba = 6 };

const Format = struct {
    color: Color = .rgba,
    depth: u8 = 8,
    plte: []const u8 = "",
    trns: []const u8 = "",

    fn bits(format: Format) u32 {
        const channels: u32 = switch (format.color) {
            .gray, .palette => 1,
            .gray_alpha => 2,
            .rgb => 3,
            .rgba => 4,
        };
        return channels * format.depth;
    }

    fn pixel(format: Format, row: []const u8, x: usize) Error![4]u8 {
        return switch (format.color) {
            .rgba => row[x * 4 ..][0..4].*,
            .rgb => .{ row[x * 3], row[x * 3 + 1], row[x * 3 + 2], 255 },
            .gray => .{ row[x], row[x], row[x], 255 },
            .gray_alpha => .{ row[x * 2], row[x * 2], row[x * 2], row[x * 2 + 1] },
            .palette => {
                const bit = x * format.depth;
                const shift: u3 = @intCast(8 - format.depth - bit % 8);
                const mask: u8 = @intCast((@as(u16, 1) << @intCast(format.depth)) - 1);
                const i: usize = (row[bit / 8] >> shift) & mask;
                if (i * 3 + 3 > format.plte.len) return error.Unsupported;
                const alpha = if (i < format.trns.len) format.trns[i] else 255;
                const rgb = format.plte[i * 3 ..][0..3];
                return .{ rgb[0], rgb[1], rgb[2], alpha };
            },
        };
    }
};

pub const Rgba = struct {
    w: u32,
    h: u32,
    px: []u8,

    pub fn at(self: Rgba, x: usize, y: usize) *[4]u8 {
        return self.px[(y * self.w + x) * 4 ..][0..4];
    }
};

fn be32(bytes: []const u8) u32 {
    return std.mem.readInt(u32, bytes[0..4], .big);
}

pub fn decode(gpa: std.mem.Allocator, png: []const u8) Error!Rgba {
    if (png.len < signature.len or !std.mem.eql(u8, png[0..signature.len], signature))
        return error.NotPng;
    var idat: std.ArrayList(u8) = .empty;
    defer idat.deinit(gpa);
    var w: u32 = 0;
    var h: u32 = 0;
    var f: Format = .{};
    var p: usize = signature.len;
    while (p + 12 <= png.len) {
        const len = be32(png[p..]);
        const kind = png[p + 4 .. p + 8];
        if (p + 12 + len > png.len) return error.Truncated;
        const data = png[p + 8 .. p + 8 + len];
        if (std.mem.eql(u8, kind, "IHDR")) {
            if (data.len < 13) return error.Truncated;
            w = be32(data);
            h = be32(data[4..]);
            f.depth = data[8];
            f.color = std.enums.fromInt(Color, data[9]) orelse return error.Unsupported;
            const low = f.color == .palette and (f.depth == 1 or f.depth == 2 or f.depth == 4);
            if ((f.depth != 8 and !low) or data[12] != 0) return error.Unsupported;
        } else if (std.mem.eql(u8, kind, "PLTE")) {
            f.plte = data;
        } else if (std.mem.eql(u8, kind, "tRNS")) {
            f.trns = data;
        } else if (std.mem.eql(u8, kind, "IDAT")) {
            try idat.appendSlice(gpa, data);
        } else if (std.mem.eql(u8, kind, "IEND")) break;
        p += 12 + len;
    }
    if (w == 0 or h == 0) return error.NotPng;

    const bpp = @max(1, f.bits() / 8);
    const stride = (w * f.bits() + 7) / 8;
    const raw = try gpa.alloc(u8, (stride + 1) * h);
    defer gpa.free(raw);
    var in: std.Io.Reader = .fixed(idat.items);
    var window: [flate.max_window_len]u8 = undefined;
    var z: flate.Decompress = .init(&in, .zlib, &window);
    z.reader.readSliceAll(raw) catch return error.Truncated;

    // rgba unfilters straight into the pixels, other formats through their rows
    const rgba = f.color == .rgba;
    const px = try gpa.alloc(u8, @as(usize, w) * h * 4);
    errdefer gpa.free(px);
    const lines = if (rgba) px else try gpa.alloc(u8, stride * h);
    defer if (!rgba) gpa.free(lines);
    const zero_row = try gpa.alloc(u8, stride);
    defer gpa.free(zero_row);
    @memset(zero_row, 0);
    for (0..h) |y| {
        const line = raw[y * (stride + 1) ..][0 .. stride + 1];
        const prev = if (y == 0) zero_row else lines[(y - 1) * stride ..][0..stride];
        try unfilter(line[0], bpp, line[1..], prev, lines[y * stride ..][0..stride]);
    }
    if (!rgba) for (0..h) |y| {
        const row = lines[y * stride ..][0..stride];
        for (0..w) |x| px[(y * w + x) * 4 ..][0..4].* = try f.pixel(row, x);
    };
    return .{ .w = w, .h = h, .px = px };
}

fn unfilter(filter: u8, bpp: usize, src: []const u8, prev: []const u8, out: []u8) Error!void {
    for (src, 0..) |x, i| {
        const a: u8 = if (i >= bpp) out[i - bpp] else 0;
        const above = prev[i];
        const c: u8 = if (i >= bpp) prev[i - bpp] else 0;
        out[i] = x +% switch (filter) {
            0 => 0,
            1 => a,
            2 => above,
            3 => @as(u8, @intCast((@as(u16, a) + above) / 2)),
            4 => paeth(a, above, c),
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

    var ihdr: [13]u8 = undefined;
    std.mem.writeInt(u32, ihdr[0..4], img.w, .big);
    std.mem.writeInt(u32, ihdr[4..8], img.h, .big);
    ihdr[8..13].* = rgba8;
    return file_of(gpa, ihdr, "", "", raw) catch return error.OutOfMemory;
}

/// an 8 bit palette png of an image of at most 256 colors (game frames: 5.6 KB against encode's
/// 9.8 KB on the 39 goldens, 2026-12-20), null past 256; rows unfiltered (the spec's advice
/// for palettes), tRNS only when a color is not opaque
pub fn encode_indexed(gpa: std.mem.Allocator, img: Rgba) Error!?[]u8 {
    var slots: std.AutoArrayHashMapUnmanaged([4]u8, void) = .empty;
    defer slots.deinit(gpa);
    const raw = try gpa.alloc(u8, (img.w + 1) * img.h);
    defer gpa.free(raw);
    var opaque_only = true;
    for (0..img.h) |y| {
        const line = raw[y * (img.w + 1) ..][0 .. img.w + 1];
        line[0] = 0;
        for (line[1..], 0..) |*index, x| {
            const color = img.at(x, y).*;
            const slot = try slots.getOrPut(gpa, color);
            if (slot.index > 255) return null;
            opaque_only = opaque_only and color[3] == 255;
            index.* = @intCast(slot.index);
        }
    }
    const colors = slots.keys();
    var plte: [256 * 3]u8 = undefined;
    var trns: [256]u8 = undefined;
    for (colors, 0..) |color, i| {
        plte[i * 3 ..][0..3].* = color[0..3].*;
        trns[i] = color[3];
    }
    var ihdr: [13]u8 = undefined;
    std.mem.writeInt(u32, ihdr[0..4], img.w, .big);
    std.mem.writeInt(u32, ihdr[4..8], img.h, .big);
    ihdr[8..13].* = .{ 8, @backingInt(Color.palette), 0, 0, 0 };
    const alpha = if (opaque_only) "" else trns[0..colors.len];
    return file_of(gpa, ihdr, plte[0 .. colors.len * 3], alpha, raw) catch error.OutOfMemory;
}

// the png file of filtered rows: their zlib stream, the header and the optional palette chunks
fn file_of(
    gpa: std.mem.Allocator,
    ihdr: [13]u8,
    plte: []const u8,
    trns: []const u8,
    raw: []const u8,
) ![]u8 {
    // the compressor needs room in its output buffer from the start
    var zout: std.Io.Writer.Allocating = try .initCapacity(gpa, raw.len / 4 + 64);
    defer zout.deinit();
    var window: [flate.max_window_len]u8 = undefined;
    var z = try flate.Compress.init(&zout.writer, &window, .zlib, .default);
    try z.writer.writeAll(raw);
    try z.finish();

    var out: std.Io.Writer.Allocating = .init(gpa);
    errdefer out.deinit();
    const w = &out.writer;
    try w.writeAll(signature);
    try chunk(w, "IHDR", &ihdr);
    if (plte.len > 0) try chunk(w, "PLTE", plte);
    if (trns.len > 0) try chunk(w, "tRNS", trns);
    try chunk(w, "IDAT", zout.written());
    try chunk(w, "IEND", "");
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

test "encode_indexed: the same pixels back, trns only with alpha, null past 256 colors" {
    const gpa = std.testing.allocator;
    var px: [4 * 2 * 4]u8 = undefined;
    for (0..8) |i| px[i * 4 ..][0..4].* = .{ @intCast(i % 3), 7, 9, 255 };
    const flat = (try encode_indexed(gpa, .{ .w = 4, .h = 2, .px = &px })).?;
    defer gpa.free(flat);
    try std.testing.expect(std.mem.indexOf(u8, flat, "tRNS") == null);
    const back = try decode(gpa, flat);
    defer gpa.free(back.px);
    try std.testing.expectEqualSlices(u8, &px, back.px);
    px[3] = 0;
    const clear = (try encode_indexed(gpa, .{ .w = 4, .h = 2, .px = &px })).?;
    defer gpa.free(clear);
    const seen = try decode(gpa, clear);
    defer gpa.free(seen.px);
    try std.testing.expectEqualSlices(u8, &px, seen.px);
    var many: [257 * 4]u8 = undefined;
    for (0..257) |i| many[i * 4 ..][0..4].* = .{ @truncate(i), @intCast(i / 256), 0, 255 };
    try std.testing.expect(try encode_indexed(gpa, .{ .w = 257, .h = 1, .px = &many }) == null);
}

test "palette (4 bit, trns) and rgb (sub filter) decode to rgba" {
    const gpa = std.testing.allocator;
    const plte = [_]u8{ 10, 20, 30, 200, 100, 50, 1, 2, 3 };
    // 3x2, 4 bit indices: row 0 = 0 1 2, row 1 = 2 2 1 (filter none)
    const pal_raw = [_]u8{ 0, 0x01, 0x20, 0, 0x22, 0x10 };
    const ihdr_pal = [13]u8{ 0, 0, 0, 3, 0, 0, 0, 2, 4, 3, 0, 0, 0 };
    const pal = try file_of(gpa, ihdr_pal, &plte, &.{0}, &pal_raw);
    defer gpa.free(pal);
    const a = try decode(gpa, pal);
    defer gpa.free(a.px);
    try std.testing.expectEqual(@as(u32, 3), a.w);
    try std.testing.expectEqualSlices(u8, &.{ 10, 20, 30, 0 }, a.at(0, 0));
    try std.testing.expectEqualSlices(u8, &.{ 200, 100, 50, 255 }, a.at(1, 0));
    try std.testing.expectEqualSlices(u8, &.{ 1, 2, 3, 255 }, a.at(0, 1));
    try std.testing.expectEqualSlices(u8, &.{ 200, 100, 50, 255 }, a.at(2, 1));
    // 2x1 rgb with the sub filter: the second pixel is stored as its difference
    const rgb_raw = [_]u8{ 1, 5, 6, 7, 1, 1, 1 };
    const ihdr_rgb = [13]u8{ 0, 0, 0, 2, 0, 0, 0, 1, 8, 2, 0, 0, 0 };
    const rgb = try file_of(gpa, ihdr_rgb, "", "", &rgb_raw);
    defer gpa.free(rgb);
    const b = try decode(gpa, rgb);
    defer gpa.free(b.px);
    try std.testing.expectEqualSlices(u8, &.{ 5, 6, 7, 255, 6, 7, 8, 255 }, b.px);
    const ihdr_bad = [13]u8{ 0, 0, 0, 2, 0, 0, 0, 1, 16, 2, 0, 0, 0 };
    const bad = try file_of(gpa, ihdr_bad, "", "", &rgb_raw);
    defer gpa.free(bad);
    try std.testing.expectError(error.Unsupported, decode(gpa, bad));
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
