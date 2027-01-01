//! the way into the butcher's clearing: an old wall, in it the gate that listens for a heart

const Site = @import("Site.zig");
const Way = @import("Way.zig");

const tile = Site.tile;

/// between the gate's posts, shut to who has a heart
pub const way: Way = .of(269, 225, 2);

// tiles of the wall on each side, the last one under the wood's crowns
const wall_wide = 6;

pub fn lay_all(site: *Site) void {
    const wide = wall_wide * tile;
    for ([_]i32{ way.box[0] - wide, way.box[0] + way.box[2] }) |x| {
        site.block(.{ .x = x, .y = way.box[1], .w = wide, .h = tile }, .hides);
    }
}
