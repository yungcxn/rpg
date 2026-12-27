//! the player hurt: by a mob (a worn perk may take it), by ground hazards, the cool down after

// health 0 is the death, Game.zig respawns at the tick's end

const std = @import("std");
const health = @import("../../player/health.zig");
const fixed = @import("engine:fixed.zig");
const hp = @import("../../fight/hp.zig");
const game_fight_status = @import("../../fight/status.zig");
const recipe = @import("recipe");
const Rng = @import("engine:Rng.zig");
const game_overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const Guard = @import("../../fight/Guard.zig");
const card_worn = @import("../card/worn.zig");
const fight_form_zombie = @import("../../fight/form/zombie.zig");
const player_form_zombie_door = @import("../../player/form/zombie/door.zig");
const player_form_dragon = @import("../../player/form/dragon.zig");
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

/// a mob's hit aimed at the player: a guard or a worn perk may take it instead (false)
pub fn by_mob(scene: Scene, harm: u16, from: @Vector(2, i32), kind: Guard.Kind) bool {
    if (stopped(scene, harm, from, kind)) return false;
    if (card_worn.soaks(scene, from)) return false;
    const met = player_form_zombie_door.meets(scene.player, harm, from);
    take(scene, met.harm, from);
    if (met.topples) player_form_zombie_door.topple(scene.player);
    return true;
}

/// a landed blow leaves a stack of `kind` on the player, heard as it catches
pub fn afflict(scene: Scene, kind: game_fight_status.Kind, ticks: u16, max: u3) void {
    scene.statuses.add(.player, kind, ticks, max);
    const caught: recipe.Id = switch (kind) {
        .burn => .ignite,
        .poison => .sap_drip,
        .slow => .mist_hiss,
        .mend, .annoying, .gunk, .charge, .clap, .stun, .hamstrung => return,
        .wound, .agility, .clawed, .fearshock, .x_mark => return,
    };
    scene.sounds.insert(caught);
}

/// what burn and poison take from the player this tick: no blow, no push, no cool down
pub fn ail(scene: Scene) void {
    const vitals = scene.vitals;
    const burnt = scene.statuses.burn(.player);
    const drained = scene.statuses.drain(.player, scene.player.feet_middle());
    const before = vitals.health;
    vitals.health -|= burnt + drained;
    if (scene.statuses.stacks(.player, .burn) > 0) {
        const roll = Rng.hash(scene.tick, crackle_salt);
        if (roll % crackle_every == 0) scene.sounds.insert(.burn_crackle);
    }
    const drips = drained > 0 and before / drip_hp != vitals.health / drip_hp;
    if (drips) scene.sounds.insert(.sap_drip);
}

const crackle_salt = 0x1c0;
const crackle_every = 12;
// a poisoned step is heard once every so many hp
const drip_hp = 5;

/// what his level leaves of a blow: a heart's 20 is 16 at the last, a scratch stays one
fn armored(harm: u16, level: u3) u16 {
    const whole = 20;
    return @intCast((@as(u32, harm) * (whole + 1 - @as(u32, level)) + whole - 1) / whole);
}

test "a level takes a twentieth off a blow, a small one still lands" {
    const t = std.testing;
    for ([_]u16{ 20, 19, 18, 17, 16 }, 1..) |left, level| {
        try t.expectEqual(left, armored(hp.heart, @intCast(level)));
        try t.expectEqual(1, armored(1, @intCast(level)));
        try t.expectEqual(0, armored(0, @intCast(level)));
    }
}

pub fn take(scene: Scene, harm: u16, from: @Vector(2, i32)) void {
    const vitals = scene.vitals;
    const player = scene.player;
    const middle = player.feet_middle();
    // the vampire's blood stacks soak a share and one pops (kb/design/forms.txt)
    const blow = armored(harm, player.level);
    const taken = switch (player.form) {
        .vampire => player.blood.soak(blow),
        .dragon => player_form_dragon.through_hide(player, blow),
        .human, .wolf, .cyborg, .pirate, .alien, .zombie => blow,
    };
    vitals.health = health.hit(vitals.health, taken).left;
    vitals.hurt_cool = health.hurt_ticks;
    player.edge.hurt();
    player.arms.charge = 0;
    player.beast.struck();
    player.dragon.struck();
    const kit = scene.kit();
    scene.cue(.hurt, kit.hurt, 0);
    const last = vitals.health > 0 and vitals.health <= hp.heart;
    if (last) if (kit.hurt_last) |last_sound| scene.put(last_sound, Mixer.full, 0, 0);

    player.knock = fixed.scale(fixed.unit_or(middle - from, .{ 0, 0 }), knock_speed);
    card_worn.knocked(scene);
    if (player.form == .zombie) {
        const away = fixed.unit_or(middle - from, .{ 0, 0 });
        player.knock = fixed.scale(away, fight_form_zombie.sways);
        player.zombie.struck();
    } else if (player.armored()) {
        player.knock = .{ 0, 0 };
    } else if (player.mode == .attack or player.mode == .swap) {
        player.set_mode(.idle);
        player.swap_again = false;
    }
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
