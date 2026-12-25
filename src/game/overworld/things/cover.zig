//! solid things in the open that a shot springs back from: a mast's stump, a heap of boulders

const Site = @import("Site.zig");
const things_mast = @import("mast.zig");
const land_iron = @import("../../art/land/iron.zig");

// both about 5 tiles from the gunslinger's place, 925 345; 6 tiles to its sides and 3 up and down
// stay free for his steps
const stump_at = [2]i32{ 930, 340 };
const heap_at = Site.foot_of(919, 350);
const heap_foot: Site.Rect = .{ .x = -24, .y = -28, .w = 48, .h = 28 };

const Boulder = struct { stone: usize, x: i32, y: i32, mirrored: bool = false };
// back to front, px off its foot
const heap = [_]Boulder{
    .{ .stone = 0, .x = 3, .y = -15 },
    .{ .stone = 4, .x = -13, .y = -10 },
    .{ .stone = 1, .x = 17, .y = -7, .mirrored = true },
    .{ .stone = 3, .x = -4, .y = -1, .mirrored = true },
};

pub fn lay_all(site: *Site) Site.Error!void {
    try things_mast.stump(site, stump_at);
    try site.claim("a heap of boulders", Site.from(heap_at, heap_foot), .land, .low);
    for (heap) |one| {
        const foot = heap_at.y + one.y;
        const boulder = Site.on_foot(land_iron.stones[one.stone], heap_at.x + one.x, foot);
        try site.stand(foot, Site.flipped_if(boulder, one.mirrored));
    }
}
