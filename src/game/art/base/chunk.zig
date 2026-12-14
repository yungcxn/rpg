//! the beam's 1 px chunks: straight runs along the major axis, one sheet tile each

// a chunk that rises `r` px over its run (0..len, a whole diagonal at len) has px k at minor
// offset `offset(k, r)`, so each chunk starts on the exact line px and none strays a px off it
// per color two tile rows from tile `tx`, `ty`: flat (minor y down as x goes right), then steep
// (minor x right as y goes down); the tile x is `tx + r`
pub const len = 16;
pub const rises = len + 1;
pub const tx = 82;
pub const ty = 34;
// palette indices: red, wine, snow, ink
pub const colors = [_]u4{ 4, 2, 15, 1 };

pub fn offset(k: u32, r: u32) u32 {
    return (2 * k * r + len) / (2 * len);
}

test "a chunk runs whole: from 0, monotone, ending at its rise rounded" {
    const std = @import("std");
    for (0..rises) |r| {
        var last: u32 = 0;
        for (0..len) |k| {
            const minor = offset(@intCast(k), @intCast(r));
            try std.testing.expect(minor >= last and minor - last <= 1 and minor < len);

            const ideal: i64 = 2 * @as(i64, @intCast(k)) * @as(i64, @intCast(r));
            const at: i64 = 2 * len * @as(i64, minor);
            try std.testing.expect(@abs(at - ideal) <= len);
            last = minor;
        }
        try std.testing.expectEqual(@as(u32, 0), offset(0, @intCast(r)));
    }
}
