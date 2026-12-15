//! the overworld's tile grid: its size and the forest band, over the engine's grid

const engine_tile_grid = @import("engine:tile/grid.zig");

const engine_tile_sight = @import("engine:tile/sight.zig");

pub const w = 96;
pub const h = 64;
pub const forest_band = 4;

pub const Tiles = engine_tile_grid.Grid(w, h);
pub const Sight = engine_tile_sight.Sight(Tiles);
