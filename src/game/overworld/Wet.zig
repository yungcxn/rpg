//! how wet the ground is: soaked by rain, a creek's bed, or under the sea at this hour of the tide

const Counters = @import("../world/Counters.zig");
const weather = @import("../world/weather.zig");
const game_overworld = @import("../overworld.zig");
const layout = @import("engine:shader/layout.zig");

const Wet = @This();

/// a step of `layout.Floor` in the shares depths are counted in: whole numbers, the sim pins bits
pub const step = 4 * layout.tile_px * layout.tile_px;
/// map_floor.png's low water line, and its steps up to a level of 1
const low_water = 60;
const steps_high = 100;

// the sea is kept this fine a step, all in 16 bits: Scene has no more room (its size assert)
const parts = 128;

now: packed struct(u16) { is_soaked: bool, sea_parts: u15 },

pub fn of(counters: *const Counters) Wet {
    return .{ .now = .{
        .is_soaked = counters.wetness > weather.wet_ground,
        .sea_parts = @round(level(counters) * parts),
    } };
}

/// dry ground, the sea `steps` of `layout.Floor` high
pub fn sea_at(steps: u8) Wet {
    return .{ .now = .{ .is_soaked = false, .sea_parts = @as(u15, steps) * parts } };
}

/// how high the sea stands, in the shares depths are counted in
pub fn sea(self: Wet) i32 {
    return @as(i32, self.now.sea_parts) * (step / parts);
}

/// how high the sea stands, in steps of `layout.Floor`
pub fn level(counters: *const Counters) f32 {
    return low_water + steps_high * counters.sea_level();
}

pub fn is_soaked(self: Wet) bool {
    return self.now.is_soaked;
}

/// how deep the sea stands over the ground at a whole px, 0 and less on dry land
pub fn depth(self: Wet, at: @Vector(2, i32)) i32 {
    const corners: layout.Floor = @bitCast(
        game_overworld.grids.floor[game_overworld.tile_index(at)],
    );
    // from the px's middle to the tile's sides, in half px
    const east = 2 * @mod(at[0], layout.tile_px) + 1;
    const south = 2 * @mod(at[1], layout.tile_px) + 1;
    const west = 2 * layout.tile_px - east;
    const north = 2 * layout.tile_px - south;
    const ground = (corners.north_west * west + corners.north_east * east) * north +
        (corners.south_west * west + corners.south_east * east) * south;
    return self.sea() - ground;
}

/// water he wades in: the sea's or a creek's
pub fn is_water(self: Wet, at: @Vector(2, i32)) bool {
    return game_overworld.grids.shallow.isSet(game_overworld.tile_index(at)) or self.depth(at) > 0;
}

/// water at all, the deep nobody walks in too
pub fn is_over_water(self: Wet, at: @Vector(2, i32)) bool {
    return game_overworld.grids.water.isSet(game_overworld.tile_index(at)) or self.is_water(at);
}

/// some water, the deep too, anywhere on a tile
pub fn reaches(self: Wet, tile: usize) bool {
    const grids = game_overworld.grids;
    if (grids.water.isSet(tile) or grids.shallow.isSet(tile)) return true;
    const ground: layout.Floor = @bitCast(grids.floor[tile]);
    const north = @min(ground.north_west, ground.north_east);
    const south = @min(ground.south_west, ground.south_east);
    return self.sea() > @as(i32, @min(north, south)) * step;
}
