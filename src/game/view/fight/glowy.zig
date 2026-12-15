//! Glowy as drawn: thrown, the blade flies (fight/effects.zig add_thrown) and the hand is bare

const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const SystemsWeaponsGlowy = @import("../../systems/weapons/Glowy.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const player_look = @import("../../player/look.zig");

pub fn add(_: *EngineSorted, _: Seen) void {}

// the throw's own frames past the coil hold only the hand's whip
pub fn hand(_: *EngineSorted, seen: Seen, _: engine_shaders_layout.Sprite, _: f32) bool {
    const flying = SystemsWeaponsGlowy.thrown(seen.shots) != null;
    return flying and player_look.pose(seen.player).arc != .glowy_throw;
}
