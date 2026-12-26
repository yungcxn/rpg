//! where he stood as he changed, and what a change does to the ground there

/// px his feet stood on
at: [2]i16 = .{ 0, 0 },
/// what grows there is torn up too
grass: bool = false,
/// the ground he tears lies about; not on wood, and water closes over it
earth: bool = true,
water: bool = false,

const Stood = @This();

const fixed = @import("engine:fixed.zig");
const stored = @import("../../art/base/stored.zig");
const player_look = @import("../../player/look.zig");
const Scene = @import("../Scene.zig");
const game_overworld = @import("../../overworld.zig");

pub fn here(scene: Scene) Stood {
    const player = scene.player;
    const stands = stored.stand(player_look.sprite(player));
    const spot = fixed.px(player.feet_middle());
    const surface = game_overworld.grids.surface[game_overworld.tile_index(spot)];
    const water = scene.wetness.is_water(spot);
    return .{
        .at = .{ @intFromFloat(stands[0]), @intFromFloat(stands[1]) },
        .grass = surface == .grass and !water,
        .earth = surface != .wood and !water,
        .water = water,
    };
}
