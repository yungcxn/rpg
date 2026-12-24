//! the overworld's tile grid: its size, over the engine's grid

const tile_grid = @import("engine:tile/grid.zig");

const sight = @import("engine:tile/sight.zig");

pub const w = 1020;
pub const h = 966;

pub const Tiles = tile_grid.Of(w, h);
pub const Sight = sight.Of(Tiles);
