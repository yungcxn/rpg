//! a region of a png in px (x, y, w, h), and one laid on whole tiles

const Grid = @import("Grid.zig");

const Rect = @This();

x: usize,
y: usize,
w: usize,
h: usize,

pub fn tiles(tx: usize, ty: usize, w: usize, h: usize) Rect {
    return .{
        .x = tx * Grid.tile_px,
        .y = ty * Grid.tile_px,
        .w = w * Grid.tile_px,
        .h = h * Grid.tile_px,
    };
}
