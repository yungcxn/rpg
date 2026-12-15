//! the leopard on the world: a thump and dust where a bound lands and pushes, its eyes at night
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const world_lighting = @import("../../world/lighting.zig");
const player_bound = @import("../../player/bound.zig");
const fx_particles = @import("../fx/particles.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

// the eyes' light: sand, small, at the head (cell row 19 of 48 is 28 px over the feet)
const eyes_up = 28;
const eyes_radius = 6;
const eyes_color = 0xffc76e;

pub fn step(scene: Scene) void {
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

pub fn light(
    player: *const Player,
    hour: f32,
    sprite: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Light {
    if (player.form != .leopard or player.mode == .morph) return null;
    return .{
        .x = sprite.x + engine_shaders_layout.tile_px / 2,
        .y = engine_cull.bottom(sprite) - 1,
        .radius = eyes_radius,
        .color = world_lighting.by_night(eyes_color, hour),
        .height = eyes_up,
    };
}
