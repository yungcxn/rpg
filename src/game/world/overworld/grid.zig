//! the overworld's tile grid: its size and the forest band, over the engine's grid

const engine = @import("engine");

pub const w = 96;
pub const h = 64;
pub const forest_band = 4;

pub const Tiles = engine.grid.Grid(w, h);
pub const Sight = engine.sight.Sight(Tiles);
