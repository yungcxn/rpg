//! the leopard on the world: a thump and dust where a bound lands and pushes

const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const player_bound = @import("../../player/bound.zig");
const fx_particle = @import("../fx/particle.zig");

pub fn step(scene: Scene, _: bool) void {
    const player = scene.player;
    if (player.form != .leopard or player.mode != .roll) return;
    const at = engine_fixed.to_float(player.feet_middle());
    if (player.mode_ticks == player_bound.first_landing) {
        scene.sounds.insert(.leo_thump);
        fx_particle.kick_up_ground(
            scene.parts,
            scene.vitals.wetness,
            at,
            fx_particle.behind_roll(scene.player),
            0.9,
            4,
        );
    } else if (player.mode_ticks == player_bound.turn_tick) {
        scene.sounds.insert(.leo_bound);
        fx_particle.kick_up_ground(
            scene.parts,
            scene.vitals.wetness,
            at,
            fx_particle.behind_roll(scene.player),
            0.7,
            3,
        );
    }
}
