//! the overworld's tile grid: its size and the forest band, over the engine's grid

const engine_grid = @import("engine").grid;

pub const w = 96;
pub const h = 64;
pub const tile_px = @import("engine").frame.tile_px;
pub const forest_band = 4;

const tiles = engine_grid.Grid(w, h);
pub const Solid = tiles.Solid;
pub const first_solid_in = tiles.first_solid_in;
pub const is_solid_in = tiles.is_solid_in;
pub const tile_of = engine_grid.tile_of;
pub const tile_pos = engine_grid.tile_pos;
pub const sight = @import("engine").sight.Sight(tiles);
