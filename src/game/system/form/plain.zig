//! the forms with no system of their own (the human): every hook does nothing

const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const fight_combat = @import("../../fight/combat.zig");
const recipe = @import("recipe");

pub fn step(_: Scene, _: bool) void {}
pub fn hold(_: Scene) void {}
pub fn release_sound(_: fight_combat.Weapon, _: fight_combat.Move) ?recipe.Id {
    return null;
}
pub fn own_change(_: *const Player) bool {
    return false;
}
