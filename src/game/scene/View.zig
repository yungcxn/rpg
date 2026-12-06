//! presentation state beside the game: the blend toward the next tick and the glyph set

const View = @This();

draw_t: f32 = 1,
fps: ?f32 = null,
pad_glyphs: bool = false,
