//! the green isle in the mud flats: dark thickets close its height but for the way up between them

const std = @import("std");
const Site = @import("Site.zig");
const land_drawn = @import("../../art/land/drawn.zig");
const world_grid = @import("../../world/grid.zig");

const tile = Site.tile;

/// the tiles across the top of its one way up, where the dead arms stand: shut until they part
pub const way = struct {
    const left = 871;
    const row = 889;
    const wide = 3;

    /// px of its middle
    pub const middle: [2]i32 = .{ left * tile + wide * tile / 2, row * tile + tile / 2 };
    /// px: its corner and size
    pub const box: [4]i32 = .{ left * tile, row * tile, wide * tile, tile };

    /// opened or shut on the map he walks on
    pub fn close(solid: *world_grid.Tiles.Solid, shut: bool) void {
        for (left..left + wide) |x| solid.setValue(row * world_grid.w + x, shut);
    }
};

// px of a bush off the middle of the way: rows from the far one to the near one, each lies a bit
// aside of the last
const rows = [_]i32{ -26, -10, 6, 22, 33 };
const columns = [_]i32{ -128, -94, 17, 55 };
const aside = 9;
// the bush is a tree's crown: px of it off its piece's corner, and how high it is
const inset = [2]i32{ 1, 6 };
const bush_high = 42;
// px off the middle of the way: the ground each thicket stands on
const grounds = [_]Site.Rect{
    .{ .x = -120, .y = -72, .w = 96, .h = 64 },
    .{ .x = 24, .y = -72, .w = 96, .h = 64 },
};

pub fn lay_all(site: *Site) Site.Error!void {
    const top = way.middle[1] - 82;
    for (rows, 0..) |down, nth| for (columns) |across| {
        const shifted: i32 = if (nth % 2 == 1) aside else 0;
        const x = way.middle[0] + across + shifted;
        const y = top + down;
        const bush = Site.piece(land_drawn.land.c_oak, x - inset[0], y - inset[1]);
        try site.stand(y + bush_high, bush);
    };
    const at: Site.Point = .{ .x = way.middle[0], .y = way.middle[1] };
    for (grounds) |ground| site.block(Site.from(at, ground), .hides);
}

test "the way is shut and open again, nothing beside it is touched" {
    const t = std.testing;
    var solid: world_grid.Tiles.Solid = .empty;
    for ([_]bool{ true, false }) |shut| {
        way.close(&solid, shut);
        for (way.left - 1..way.left + way.wide + 1) |x| for (way.row - 1..way.row + 2) |y| {
            const of_way = y == way.row and x >= way.left and x < way.left + way.wide;
            try t.expectEqual(shut and of_way, solid.isSet(y * world_grid.w + x));
        };
    }
}
