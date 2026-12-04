// golden frames: a rendered frame (bgra rows) against its stored image (rgba), exact. the
// diff shows the frame dimmed with every changed pixel in full red, for a person to look at
const std = @import("std");

const bytes_per_pixel = 4;
const opaque_alpha = 255;
const dim_divisor = 4;

pub const Result = struct {
    // pixels that differ in any channel, the largest channel difference
    changed: u32,
    max_delta: u8,
    same_size: bool,
};

pub fn compare(
    want_rgba: []const u8,
    want_size: [2]u32,
    bgra: []const u8,
    size: [2]u32,
) Result {
    if (want_size[0] != size[0] or want_size[1] != size[1]) {
        return .{ .changed = size[0] * size[1], .max_delta = 255, .same_size = false };
    }

    var result: Result = .{ .changed = 0, .max_delta = 0, .same_size = true };
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= bgra.len) : (byte += bytes_per_pixel) {
        const got = [3]u8{ bgra[byte + 2], bgra[byte + 1], bgra[byte] };
        var delta: u8 = 0;
        for (got, want_rgba[byte..][0..3]) |have, want| {
            delta = @max(delta, if (have > want) have - want else want - have);
        }
        result.changed += @intFromBool(delta > 0);
        result.max_delta = @max(result.max_delta, delta);
    }
    return result;
}

// the frame as opaque rgba (what a golden file holds)
pub fn to_rgba(bgra: []const u8, out: []u8) void {
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= bgra.len) : (byte += bytes_per_pixel) {
        out[byte..][0..4].* = .{ bgra[byte + 2], bgra[byte + 1], bgra[byte], opaque_alpha };
    }
}

// the frame at a quarter brightness, pixels that differ from `want_rgba` in red
pub fn diff(want_rgba: []const u8, bgra: []const u8, out: []u8) void {
    to_rgba(bgra, out);
    var byte: usize = 0;
    while (byte + bytes_per_pixel <= out.len) : (byte += bytes_per_pixel) {
        const same = std.mem.eql(u8, out[byte..][0..3], want_rgba[byte..][0..3]);
        out[byte..][0..3].* = if (same) .{
            out[byte] / dim_divisor,
            out[byte + 1] / dim_divisor,
            out[byte + 2] / dim_divisor,
        } else .{ 255, 0, 0 };
    }
}

test "compare counts changed pixels and the largest channel step" {
    const t = std.testing;
    const want = [_]u8{ 10, 20, 30, 255, 1, 2, 3, 255 };
    const same = [_]u8{ 30, 20, 10, 255, 3, 2, 1, 255 };
    try t.expectEqual(Result{ .changed = 0, .max_delta = 0, .same_size = true }, compare(
        &want,
        .{ 2, 1 },
        &same,
        .{ 2, 1 },
    ));
    const off = [_]u8{ 30, 20, 10, 255, 3, 9, 1, 255 };
    try t.expectEqual(Result{ .changed = 1, .max_delta = 7, .same_size = true }, compare(
        &want,
        .{ 2, 1 },
        &off,
        .{ 2, 1 },
    ));
    try t.expect(!compare(&want, .{ 2, 1 }, &off, .{ 1, 2 }).same_size);
}

test "diff marks changed pixels red and dims the rest" {
    const want = [_]u8{ 40, 80, 120, 255, 1, 2, 3, 255 };
    const got = [_]u8{ 120, 80, 40, 255, 3, 9, 1, 255 };
    var out: [8]u8 = undefined;
    diff(&want, &got, &out);
    try std.testing.expectEqualSlices(u8, &.{ 10, 20, 30, 255, 255, 0, 0, 255 }, &out);
}
