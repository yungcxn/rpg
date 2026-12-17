//! presentation state beside the game: the blend toward the next tick and the glyph set

const std = @import("std");

const View = @This();

// the player's blend from its last tick's place to its place now
draw_t: f32 = 1,
// the blend the world's own clocks (rain, blown leaves, fireflies) draw at
world_t: f32 = 1,
fps: ?f32 = null,
pad_glyphs: bool = false,

/// `t` of a tick since the last step; a step that left the clock still (a hit stop, a menu, the
/// rewind) holds both blends at 1, where the next tick goes on from, but a `carried` player (the
/// rewind tracing it home) keeps blending: else each still tick replays the last one's blend
pub fn blend(view: *View, t: f32, clock_held: bool, carried: bool) void {
    view.world_t = if (clock_held) 1 else t;
    view.draw_t = if (clock_held and !carried) 1 else t;
}

test "a still clock holds both blends, a carried player still blends, a running one both" {
    const t = std.testing;
    var view: View = .{};
    view.blend(0.3, true, false);
    try t.expectEqual(1, view.world_t);
    try t.expectEqual(1, view.draw_t);
    view.blend(0.3, true, true);
    try t.expectEqual(1, view.world_t);
    try t.expectEqual(0.3, view.draw_t);
    view.blend(0.3, false, false);
    try t.expectEqual(0.3, view.world_t);
    try t.expectEqual(0.3, view.draw_t);
}
