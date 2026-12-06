//! the overworld built at comptime: gpu map cells, collision grid and y sorted props

const grid = @import("world/grid.zig");
const types = @import("world/types.zig");
const terrain = @import("world/terrain.zig");
const bake = @import("world/bake.zig");
const map = @import("world/map.zig");
pub const first_fill = bake.first_fill;

pub const w = grid.w;
pub const h = grid.h;
pub const forest_band = grid.forest_band;
pub const Solid = grid.Solid;
pub const first_solid_in = grid.first_solid_in;
pub const is_solid_in = grid.is_solid_in;
pub const World = types.World;
pub const Placed = types.Placed;
pub const PlacedHouse = types.PlacedHouse;
pub const Thing = types.Thing;
pub const Surface = types.Surface;
pub const Place = types.Place;
pub const Object = types.Object;
pub const Near = types.Near;
pub const places = types.places;
pub const far = types.far;
pub const max_pickups = types.max_pickups;
pub const max_heart_pieces = types.max_heart_pieces;
pub const max_things = types.max_things;
pub const max_objects = types.max_objects;
pub const lamp_height = types.lamp_height;
pub const max_houses = types.max_houses;
pub const thing_foot = types.thing_foot;
pub const max_blocks = terrain.max_blocks;
pub const terrain_blocks = terrain.terrain_blocks;
pub const bottom = terrain.bottom;

pub const overworld: World = map.build();

test {
    _ = @import("world/tests.zig");
}
