//! presentation state beside the game: the blend toward the next tick and the glyph set

const View = @This();

draw_t: f32 = 1,
// the blend the world's own clocks (rain, blown leaves, fireflies) draw at: draw_t, held at 0
// while the world stands still
world_t: f32 = 1,
fps: ?f32 = null,
pad_glyphs: bool = false,
