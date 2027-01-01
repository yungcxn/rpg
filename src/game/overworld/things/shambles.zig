//! the way into the butcher's clearing: an old wall, two dead trees, between them a field of crows

const Site = @import("Site.zig");
const Way = @import("Way.zig");

const tile = Site.tile;

/// between the trees, shut to who has a heart
pub const way: Way = .of(267, 225, 6);

// tiles on each side: a dead tree, then the wall, the last one under the wood's crowns
const tree_wide = 1;
const wall_wide = 3;

pub fn lay_all(site: *Site) void {
    const left = way.box[0];
    const right = left + way.box[2];
    const y = way.box[1];
    const tree = tree_wide * tile;
    const wall = wall_wide * tile;
    site.block(.{ .x = left - tree, .y = y, .w = tree, .h = tile }, .low);
    site.block(.{ .x = right, .y = y, .w = tree, .h = tile }, .low);
    site.block(.{ .x = left - tree - wall, .y = y, .w = wall, .h = tile }, .hides);
    site.block(.{ .x = right + tree, .y = y, .w = wall, .h = tile }, .hides);
}
