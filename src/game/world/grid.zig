//! the overworld's tile grid: its size and the forest band, over the engine's grid

const engine_tiles_grid = @import("engine:tiles/grid.zig");

const engine_tiles_sight = @import("engine:tiles/sight.zig");

pub const w = 96;
pub const h = 64;
pub const forest_band = 4;

pub const Tiles = engine_tiles_grid.Grid(w, h);
pub const Sight = engine_tiles_sight.Sight(Tiles);
