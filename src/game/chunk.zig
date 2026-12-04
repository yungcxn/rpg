// the beam's 1 px chunks (the survey tripod's lock): straight runs `len` px along the major
// axis, one sheet tile each, that px beam writes and the scene strings along a beam. a chunk
// that rises `r` px over its run has px k at minor offset `offset(k, r)` (r 0..len, a whole
// diagonal at len), so each chunk starts on the exact line px and none strays a px off it.
// per color two tile rows from tile `tx`, `ty`: flat (the minor y down as x goes right),
// then steep (the minor x right as y goes down); the tile x is `tx + r`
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
            const o = offset(@intCast(k), @intCast(r));
            try std.testing.expect(o >= last and o - last <= 1 and o < len);
            last = o;
        }
        try std.testing.expectEqual(@as(u32, 0), offset(0, @intCast(r)));
    }
}
