//! First frame of a gif as rgba (the reference sheets are gifs); a transparent index is alpha 0.
// FIXME: a codec in agent/tools while png.zig sits in tools/: both into the one image module
// (root FIXME.txt) with churn.zig read_image's pick by extension
const std = @import("std");
const png = @import("png");

pub fn decode(gpa: std.mem.Allocator, bytes: []const u8) !png.Rgba {
    if (bytes.len < 13 or !std.mem.eql(u8, bytes[0..3], "GIF")) return error.NotGif;
    const w = std.mem.readInt(u16, bytes[6..8], .little);
    const h = std.mem.readInt(u16, bytes[8..10], .little);
    const flags = bytes[10];
    var at: usize = 13;
    var global: []const u8 = &.{};
    if (flags & 0x80 != 0) {
        const n = (@as(usize, 2) << @intCast(flags & 7)) * 3;
        if (at + n > bytes.len) return error.Truncated;
        global = bytes[at..][0..n];
        at += n;
    }
    var transparent: ?u8 = null;
    while (at < bytes.len) {
        const tag = bytes[at];
        at += 1;
        switch (tag) {
            0x21 => {
                if (at + 1 >= bytes.len) return error.Truncated;
                const label = bytes[at];
                if (label == 0xF9 and bytes[at + 1] >= 4 and at + 5 < bytes.len and
                    bytes[at + 2] & 1 != 0) transparent = bytes[at + 5];
                at += 1;
                at = try skip_blocks(bytes, at);
            },
            0x2C => return image(gpa, bytes, at, .{ w, h, global, transparent }),
            else => return error.NoImage,
        }
    }
    return error.NoImage;
}

fn skip_blocks(bytes: []const u8, start: usize) !usize {
    var at = start;
    while (true) {
        if (at >= bytes.len) return error.Truncated;
        const n = bytes[at];
        at += 1;
        if (n == 0) return at;
        at += n;
    }
}

fn image(
    gpa: std.mem.Allocator,
    bytes: []const u8,
    start: usize,
    canvas: struct { u16, u16, []const u8, ?u8 },
) !png.Rgba {
    const w, const h, var table, const transparent = canvas;
    if (start + 9 > bytes.len) return error.Truncated;
    const left = std.mem.readInt(u16, bytes[start..][0..2], .little);
    const top = std.mem.readInt(u16, bytes[start + 2 ..][0..2], .little);
    const iw = std.mem.readInt(u16, bytes[start + 4 ..][0..2], .little);
    const ih = std.mem.readInt(u16, bytes[start + 6 ..][0..2], .little);
    const flags = bytes[start + 8];
    var at = start + 9;
    if (flags & 0x80 != 0) {
        const n = (@as(usize, 2) << @intCast(flags & 7)) * 3;
        if (at + n > bytes.len) return error.Truncated;
        table = bytes[at..][0..n];
        at += n;
    }
    if (at >= bytes.len) return error.Truncated;
    const min_code: u4 = @intCast(@min(bytes[at], 11));
    at += 1;
    var data: std.ArrayList(u8) = .empty;
    while (true) {
        if (at >= bytes.len) return error.Truncated;
        const n = bytes[at];
        at += 1;
        if (n == 0) break;
        if (at + n > bytes.len) return error.Truncated;
        try data.appendSlice(gpa, bytes[at..][0..n]);
        at += n;
    }
    const indices = try lzw(gpa, data.items, min_code, @as(usize, iw) * ih);
    const img: png.Rgba = .{ .w = w, .h = h, .px = try gpa.alloc(u8, @as(usize, w) * h * 4) };
    @memset(img.px, 0);
    const interlaced = flags & 0x40 != 0;
    for (0..ih) |row| {
        const y = top + if (interlaced) interlaced_row(row, ih) else row;
        if (y >= h) continue;
        for (0..iw) |col| {
            const x = left + col;
            const index = indices[row * iw + col];
            if (x >= w or index * 3 + 2 >= table.len or index == transparent) continue;
            img.at(x, y).* = .{ table[index * 3], table[index * 3 + 1], table[index * 3 + 2], 255 };
        }
    }
    return img;
}

fn interlaced_row(row: usize, h: usize) usize {
    const starts = [4]usize{ 0, 4, 2, 1 };
    const steps = [4]usize{ 8, 8, 4, 2 };
    var left = row;
    for (starts, steps) |s, step| {
        const count = if (h > s) (h - s + step - 1) / step else 0;
        if (left < count) return s + left * step;
        left -= count;
    }
    return row;
}

fn lzw(gpa: std.mem.Allocator, data: []const u8, min_code: u4, want: usize) ![]u8 {
    const out = try gpa.alloc(u8, want);
    @memset(out, 0);
    const clear: u16 = @as(u16, 1) << min_code;
    const end = clear + 1;
    var prefix: [4096]u16 = undefined;
    var suffix: [4096]u8 = undefined;
    var length: [4096]u16 = undefined;
    for (0..clear) |i| {
        suffix[i] = @intCast(i);
        length[i] = 1;
    }
    var next: u16 = end + 1;
    var bits: u4 = min_code + 1;
    var prev: ?u16 = null;
    var acc: u32 = 0;
    var have: u5 = 0;
    var at: usize = 0;
    var pos: usize = 0;
    while (pos < want) {
        while (have < bits) {
            if (at >= data.len) return out;
            acc |= @as(u32, data[at]) << have;
            at += 1;
            have += 8;
        }
        const code: u16 = @intCast(acc & ((@as(u32, 1) << bits) - 1));
        acc >>= bits;
        have -= bits;
        if (code == clear) {
            next = end + 1;
            bits = min_code + 1;
            prev = null;
            continue;
        }
        if (code == end) return out;
        if (prev) |p| {
            if (code > next or (code == next and next >= 4096)) return error.BadCode;
            var c = if (code < next) code else p;
            while (length[c] > 1) c = prefix[c];
            if (next < 4096) {
                prefix[next] = p;
                suffix[next] = suffix[c];
                length[next] = length[p] + 1;
                next += 1;
                if (next == (@as(u16, 1) << bits) and bits < 12) bits += 1;
            }
        } else if (code >= clear) return error.BadCode;
        var c = code;
        const n = length[c];
        var k: usize = n;
        while (k > 0) {
            k -= 1;
            if (pos + k < want) out[pos + k] = suffix[c];
            c = prefix[c];
        }
        pos += n;
        prev = code;
    }
    return out;
}

test "a hand made 2x2 gif decodes: palette, lzw, transparent index" {
    const bytes = [_]u8{
        'G',  'I', 'F', '8', '9', 'a', 2,    0,    2,    0, 0x81, 0, 0,
        255,  0,   0,   0,   255, 0,   0,    0,    0,    0, 0,    0, 0x21,
        0xF9, 4,   1,   0,   0,   2,   0,    0x2C, 0,    0, 0,    0, 2,
        0,    2,   0,   0,   2,   3,   0x44, 0x24, 0x05, 0, 0x3B,
    };
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const img = try decode(arena.allocator(), &bytes);
    try std.testing.expectEqual(@as(u32, 2), img.w);
    try std.testing.expectEqualSlices(u8, &.{ 255, 0, 0, 255 }, img.at(0, 0));
    try std.testing.expectEqualSlices(u8, &.{ 0, 255, 0, 255 }, img.at(1, 0));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0 }, img.at(0, 1));
    try std.testing.expectEqualSlices(u8, &.{ 0, 0, 0, 0 }, img.at(1, 1));
}

test "a gif cut short is an error, not a crash" {
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    try std.testing.expectError(error.NotGif, decode(arena.allocator(), "PNG"));
    const cut = "GIF89a\x02\x00\x02\x00\x81\x00\x00\x01";
    try std.testing.expectError(error.Truncated, decode(arena.allocator(), cut));
}
