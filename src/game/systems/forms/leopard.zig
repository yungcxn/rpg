//! the leopard on the world: a thump and dust where a bound lands and pushes

const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const fight_combat = @import("../../fight/combat.zig");
const recipes = @import("recipes");
const player_bound = @import("../../player/bound.zig");
const fx_particles = @import("../fx/particles.zig");

pub fn step(scene: Scene, _: bool) void {
    const player = scene.player;
    if (player.form != .leopard or player.mode != .roll) return;
    const at = player.feet_middle();
    if (player.mode_ticks == player_bound.first_landing) {
        scene.sounds.insert(.leo_thump);
        fx_particles.kick_up_ground(
            scene.parts,
            scene.vitals.wetness,
            at,
            fx_particles.behind_roll(scene.player),
            0.9,
            4,
        );
    } else if (player.mode_ticks == player_bound.turn_tick) {
        scene.sounds.insert(.leo_bound);
        fx_particles.kick_up_ground(
            scene.parts,
            scene.vitals.wetness,
            at,
            fx_particles.behind_roll(scene.player),
            0.7,
            3,
        );
    }
}

pub fn hold(_: Scene) void {}
pub fn release_sound(_: fight_combat.Weapon, _: fight_combat.Move) ?recipes.Id {
    return null;
}
pub fn own_change(_: *const Player) bool {
    return false;
}
