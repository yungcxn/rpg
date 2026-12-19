//! Glowy as drawn: thrown, the blade flies (fight/effect.zig add_thrown) and the hand is bare

const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const Glowy = @import("../../system/weapon/Glowy.zig");
const layout = @import("engine:shader/layout.zig");
const player_look = @import("../../player/look.zig");

pub fn add(_: *Sorted, _: FightSeen) void {}

// the throw's own frames past the coil hold only the hand's whip
pub fn hand(_: *Sorted, seen: FightSeen, _: layout.Sprite, _: f32) bool {
    const flying = Glowy.thrown(seen.shots) != null;
    return flying and player_look.pose(seen.player).arc != .glowy_throw;
}
