//! a pen for what only the grass shows: a mown swath, the shade of a beam; up to its drawn edge

pen: Layer.Pen,

const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const Layer = @import("Layer.zig");

const GrassPen = @This();

const rim = 7;

pub fn put(self: GrassPen, x: f64, y: f64, color: palette.Color) void {
    for ([_][2]f64{ .{ -rim, 0 }, .{ rim, 0 }, .{ 0, -rim }, .{ 0, rim } }) |off| {
        if (!grassy(x + off[0], y + off[1])) return;
    }
    self.pen.put(x, y, color);
}

pub fn kept(self: GrassPen, x: f64, y: f64, share: f64) bool {
    return self.pen.kept(x, y, share);
}

fn grassy(x: f64, y: f64) bool {
    const tile = [2]f64{ @floor(x / layout.tile_px), @floor(y / layout.tile_px) };
    for (tile, [2]f64{ world_grid.w, world_grid.h }) |place, size| {
        if (place < 0 or place >= size) return false;
    }
    const column: usize = @intFromFloat(tile[0]);
    const row: usize = @intFromFloat(tile[1]);
    return game_overworld.grids.surface[row * world_grid.w + column] == .grass;
}
