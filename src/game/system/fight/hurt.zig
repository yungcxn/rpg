//! the player hurt: by a mob (a worn perk may take it), by ground hazards, the cool down after

// health 0 is the death, Game.zig respawns at the tick's end

const health = @import("../../player/health.zig");
const fixed = @import("engine:fixed.zig");
const hp = @import("../../fight/hp.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const Guard = @import("../../fight/Guard.zig");
const card_worn = @import("../card/worn.zig");
const Mixer = @import("engine:audio/Mixer.zig");

const knock_speed = fixed.sub(3);
const blocked_speed = fixed.sub(1.5);

/// no hurt cool down running and no move that cannot be hit
pub fn allowed(scene: Scene) bool {
    return scene.vitals.hurt_cool == 0 and !scene.player.invulnerable();
}

/// true: an arm's guard met the blow, its weapon hears of it
pub fn stopped(scene: Scene, harm: u16, from: @Vector(2, i32), kind: Guard.Kind) bool {
    const player = scene.player;
    const middle = player.feet_middle();
    const blow: Guard.Blow = .{ .kind = kind, .how = .open, .harm = harm, .from = from };
    switch (player.arms.guard.meet(blow, middle, player.dir.way())) {
        .open => return false,
        .catches => {},
        .blocks => {
            const away = fixed.unit_or(middle - from, .{ 0, 0 });
            player.knock = fixed.scale(away, blocked_speed);
        },
    }
    return true;
}

/// a mob's hit aimed at the player: a guard or a worn perk may take it instead
pub fn by_mob(scene: Scene, harm: u16, from: @Vector(2, i32), kind: Guard.Kind) void {
    if (stopped(scene, harm, from, kind)) return;
    if (card_worn.soaks(scene, from)) return;
    take(scene, harm, from);
}

pub fn take(scene: Scene, harm: u16, from: @Vector(2, i32)) void {
    const vitals = scene.vitals;
    const player = scene.player;
    const middle = player.feet_middle();
    // the vampire's blood stacks soak a share and one pops (kb/design/forms.txt)
    const taken = if (player.form == .vampire) player.blood.soak(harm) else harm;
    vitals.health = health.hit(vitals.health, taken).left;
    vitals.hurt_cool = health.hurt_ticks;
    scene.edge.hurt();
    player.arms.charge = 0;
    const kit = scene.kit();
    scene.cue(.hurt, kit.hurt, 0);
    const last = vitals.health > 0 and vitals.health <= hp.heart;
    if (last) if (kit.hurt_last) |last_sound| scene.put(last_sound, Mixer.full, 0, 0);

    player.knock = fixed.scale(fixed.unit_or(middle - from, .{ 0, 0 }), knock_speed);
    card_worn.knocked(scene);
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
    for (game_overworld.built.hazards) |box| {
        if (!fixed.overlaps(feet, box)) continue;
        take(scene, hp.half_heart, fixed.middle(box));
        return;
    }
}
