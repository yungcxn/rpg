//! the player hurt: by a mob (a worn perk may take it), by the ground's hazards, the cool down
// after; health 0 is the death, Game.zig respawns at the tick's end

const player_health = @import("../../player/health.zig");
const fight_hp = @import("../../fight/hp.zig");
const world_overworld = @import("../../world/overworld.zig");
const Scene = @import("Scene.zig");
const CardsWorn = @import("../cards/Worn.zig");
const engine = @import("engine");

const knock_speed = 3.0;

/// no hurt cool down running and no move that cannot be hit
pub fn open(scene: Scene) bool {
    return scene.vitals.hurt_cool == 0 and !scene.player.invulnerable();
}

/// a mob's hit aimed at the player: a worn perk may take it instead
pub fn by_mob(scene: Scene, hp: u16, from: @Vector(2, f32)) void {
    if (scene.worn.soaks(scene, from)) return;
    take(scene, hp, from);
}

pub fn take(scene: Scene, hp: u16, from: @Vector(2, f32)) void {
    const vitals = scene.vitals;
    const player = scene.player;
    const middle = player.feet_middle();
    vitals.health = player_health.hit(vitals.health, hp).left;
    vitals.hurt_cool = player_health.hurt_ticks;
    scene.edge.hurt();
    const kit = scene.kit();
    scene.cue(.hurt, kit.hurt, 0);
    const last = vitals.health > 0 and vitals.health <= fight_hp.heart;
    if (last) if (kit.hurt_last) |last_sound| scene.put(last_sound, engine.Mixer.full, 0, 0);

    const away = middle - from;
    const len: @Vector(2, f32) = @splat(@max(engine.vecmath.len(away), 0.01));
    player.knock = engine.vecmath.scale(away / len, knock_speed);
    CardsWorn.knocked(scene);
    if (player.armored()) {
        player.knock = .{ 0, 0 };
    } else if (player.mode == .attack) player.set_mode(.idle);
}

/// the cool down ticks away, else a hazard under the feet hurts half a heart
pub fn hazards(scene: Scene) void {
    if (scene.vitals.hurt_cool > 0) {
        scene.vitals.hurt_cool -= 1;
        return;
    }
    if (scene.player.invulnerable()) return;
    const feet = scene.player.feet();
    for (world_overworld.baked.hazards) |box| {
        if (!engine.vecmath.overlaps(feet, box)) continue;
        take(scene, fight_hp.half_heart, .{ box[0] + box[2] / 2, box[1] + box[3] / 2 });
        return;
    }
}
