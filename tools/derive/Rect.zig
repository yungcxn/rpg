//! a derived region of a png in px, laid on whole tiles

const art = @import("art");

const Rect = @This();

x: usize,
y: usize,
w: usize,
h: usize,

pub fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{
        .x = tx * art.Grid.tile_px,
        .y = ty * art.Grid.tile_px,
        .w = w * art.Grid.tile_px,
        .h = h * art.Grid.tile_px,
    };
}
