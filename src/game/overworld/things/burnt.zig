//! the way through the wood to the burnt clearing: the cyborg's wall of light stands across it

const Site = @import("Site.zig");
const Way = @import("Way.zig");

const tile = Site.tile;

/// between the wall's two posts, shut to all but him
pub const way: Way = .of(845, 643, 4);

pub fn lay_all(site: *Site) void {
    // the right post stands there, no way round it; the wood by both is cleared in the painted map
    const beside = way.box[0] + way.box[2];
    site.block(.{ .x = beside, .y = way.box[1], .w = 2 * tile, .h = tile }, .low);
}
