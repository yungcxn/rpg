//! the hollow giants: the only ways through the three giant woods, where each end lies on the map

const std = @import("std");
const world_grid = @import("../world/grid.zig");

pub const Way = enum {
    // he goes in to the north; the trunk goes on behind the ring to the top of the view
    ring,
    // the same, the trunk lies in the open and ends
    turn,
    // he goes in to the south, under the lying trunk
    trunk,

    /// down the screen 1, up -1
    pub fn inward(way: Way) i2 {
        return switch (way) {
            .ring, .turn => -1,
            .trunk => 1,
        };
    }
};

/// the tile in the middle of its floor
pub const End = struct { x: u16, y: u16, way: Way };

/// agent/workfiles/art/world/map_links.txt; the two of a pair stand side by side
pub const ends = [_]End{
    .{ .x = 276, .y = 559, .way = .ring }, .{ .x = 276, .y = 524, .way = .trunk },
    .{ .x = 188, .y = 427, .way = .turn }, .{ .x = 188, .y = 466, .way = .ring },
    .{ .x = 513, .y = 451, .way = .ring }, .{ .x = 513, .y = 417, .way = .trunk },
    .{ .x = 508, .y = 345, .way = .turn }, .{ .x = 508, .y = 379, .way = .ring },
    .{ .x = 750, .y = 558, .way = .ring }, .{ .x = 750, .y = 526, .way = .trunk },
    .{ .x = 856, .y = 427, .way = .turn }, .{ .x = 856, .y = 461, .way = .ring },
};

/// the end he comes out of when he goes in at `end`
pub fn other(end: usize) usize {
    return end ^ 1;
}

/// tiles to each side of the middle he can walk on
pub const side = 1;

/// the end whose inside the tile is: past its middle, where the trunk hides him
pub fn inside(x: usize, y: usize) ?usize {
    for (ends, 0..) |end, i| {
        const across = @as(i32, @intCast(x)) - end.x;
        const down = @as(i32, @intCast(y)) - end.y;
        if (@abs(across) <= side and down * end.way.inward() > 0 and @abs(down) <= 2) return i;
    }
    return null;
}

/// the first tile inside, in its middle
pub fn threshold(end: usize) [2]i32 {
    const it = ends[end];
    return .{ it.x, @as(i32, it.y) + it.way.inward() };
}

test "a pair's ends: each inside its own giant, one wood between them" {
    const t = std.testing;
    for (ends, 0..) |end, i| {
        const at = threshold(i);
        try t.expectEqual(i, inside(@intCast(at[0]), @intCast(at[1])).?);
        try t.expectEqual(null, inside(end.x, end.y));
        const far = ends[other(i)];
        try t.expectEqual(end.x, far.x);
        try t.expect(@abs(@as(i32, end.y) - far.y) < 40);
        try t.expect(end.x < world_grid.w and end.y < world_grid.h);
    }
}
