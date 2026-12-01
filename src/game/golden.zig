// golden frames: a rendered frame (bgra rows) against its stored image (rgba), exact. the
// diff shows the frame dimmed with every changed pixel in full red, for a person to look at
const std = @import("std");

pub const Result = struct {
    // pixels that differ in any channel, the largest channel difference
    changed: u32,
    max_delta: u8,
    same_size: bool,
};

pub fn compare(want_rgba: []const u8, want_wh: [2]u32, bgra: []const u8, wh: [2]u32) Result {
    if (want_wh[0] != wh[0] or want_wh[1] != wh[1]) {
        return .{ .changed = wh[0] * wh[1], .max_delta = 255, .same_size = false };
    }
    var r: Result = .{ .changed = 0, .max_delta = 0, .same_size = true };
    var i: usize = 0;
    while (i + 4 <= bgra.len) : (i += 4) {
        const got = [3]u8{ bgra[i + 2], bgra[i + 1], bgra[i] };
        var d: u8 = 0;
        for (got, want_rgba[i..][0..3]) |g, w| d = @max(d, if (g > w) g - w else w - g);
        r.changed += @intFromBool(d > 0);
        r.max_delta = @max(r.max_delta, d);
    }
    return r;
}

// the frame as opaque rgba (what a golden file holds)
pub fn to_rgba(bgra: []const u8, out: []u8) void {
    var i: usize = 0;
    while (i + 4 <= bgra.len) : (i += 4) {
        out[i..][0..4].* = .{ bgra[i + 2], bgra[i + 1], bgra[i], 255 };
    }
}

// the frame at a quarter brightness, pixels that differ from `want_rgba` in red
pub fn diff(want_rgba: []const u8, bgra: []const u8, out: []u8) void {
    to_rgba(bgra, out);
    var i: usize = 0;
    while (i + 4 <= out.len) : (i += 4) {
        const same = std.mem.eql(u8, out[i..][0..3], want_rgba[i..][0..3]);
        out[i..][0..3].* = if (same) .{ out[i] / 4, out[i + 1] / 4, out[i + 2] / 4 } else .{
            255, 0, 0,
        };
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
