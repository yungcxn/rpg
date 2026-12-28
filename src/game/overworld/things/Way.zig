//! the only way through somewhere: a row of tiles a gate shuts and opens

left: usize,
row: usize,
wide: usize,
/// px of its middle
middle: [2]i32,
/// px: its corner and size
box: [4]i32,

const Way = @This();

const Site = @import("Site.zig");
const world_grid = @import("../../world/grid.zig");

const tile = Site.tile;

pub fn of(left: usize, row: usize, wide: usize) Way {
    const x: i32 = @intCast(left * tile);
    const y: i32 = @intCast(row * tile);
    const across: i32 = @intCast(wide * tile);
    return .{
        .left = left,
        .row = row,
        .wide = wide,
        .middle = .{ x + @divExact(across, 2), y + tile / 2 },
        .box = .{ x, y, across, tile },
    };
}

/// opened or shut on the map he walks on
pub fn close(way: Way, solid: *world_grid.Tiles.Solid, shut: bool) void {
    for (way.left..way.left + way.wide) |x| solid.setValue(way.row * world_grid.w + x, shut);
}

test "a way is shut and open again, nothing beside it is touched" {
    const t = @import("std").testing;
    var solid: world_grid.Tiles.Solid = .empty;
    const way: Way = .of(20, 30, 3);
    for ([_]bool{ true, false }) |shut| {
        way.close(&solid, shut);
        for (way.left - 1..way.left + way.wide + 1) |x| for (way.row - 1..way.row + 2) |y| {
            const of_way = y == way.row and x >= way.left and x < way.left + way.wide;
            try t.expectEqual(shut and of_way, solid.isSet(y * world_grid.w + x));
        };
    }
}
