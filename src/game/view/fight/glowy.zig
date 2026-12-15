//! Glowy as drawn: thrown, the blade flies (fight/effect.zig add_thrown) and the hand is bare

const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const SystemWeaponGlowy = @import("../../system/weapon/Glowy.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const player_look = @import("../../player/look.zig");

pub fn add(_: *EngineSorted, _: Seen) void {}

// the throw's own frames past the coil hold only the hand's whip
pub fn hand(_: *EngineSorted, seen: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    const flying = SystemWeaponGlowy.thrown(seen.shots) != null;
    return flying and player_look.pose(seen.player).arc != .glowy_throw;
}
