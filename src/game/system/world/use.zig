//! the held consumables used: flares burning, the slow heal, the bait (laid: item/Uses.zig)

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const item_catalog = @import("../../item/catalog.zig");
const world_lighting = @import("../../world/lighting.zig");
const player_health = @import("../../player/health.zig");
const fight_hp = @import("../../fight/hp.zig");
const Scene = @import("../Scene.zig");
const ItemUses = @import("../../item/Uses.zig");
const overworld = @import("../../overworld.zig");
const EntityStatus = @import("../../entity/Status.zig");
const interact = @import("interact.zig");
const engine_vecmath = @import("engine:vecmath.zig");

// four hours of the clock: most of a night lit, the place marked from afar
pub const flare_ticks = 4 * world_lighting.ticks_per_hour;
pub const toss_px = 28;
const toss_step = 4;
// the bait is laid with full annoying stacks, dropping one by one on the status clock
pub const bait_ticks = EntityStatus.rules.get(.annoying).max * ItemUses.bait_stack_ticks;
const swat_wisps = 4;
const spark_every = 9;
const ember_every = 4;
const scent_every = 6;
const shimmer_every = 3;
// a mob shied off by the light goes for a point this far past its give up range
const shy_past_px = 16;

// Slowheal's dose: a half heart a stack, one stack ending every mend tick
pub const mend_halves = EntityStatus.rules.get(.mend).max;

fn hands_free(mode: @import("../../Player.zig").Mode) bool {
    return switch (mode) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph => false,
    };
}

// E with nothing else in reach: the held consumable is used, false when none is held; a
// slow heal while one runs or at full health is refused (the tired sound, nothing taken)
pub fn use_held(scene: Scene) bool {
    const uses = scene.uses;
    const item = scene.inventory.held() orelse return false;
    const effect = item_catalog.table.getPtrConst(item).effect;
    if (effect == .none or !hands_free(scene.player.mode)) return false;
    const needless = effect == .mend and
        (mending(scene) or scene.vitals.health >= scene.skilltree.max_health);
    if (needless) {
        scene.cue(.tired, scene.kit().tired, 0);
        return true;
    }
    if (!scene.inventory.take(item)) return false;
    const ahead = landing(scene);
    switch (effect) {
        .none => unreachable,
        .flare => {
            uses.flares.take().* = .{ .at = ahead, .left = flare_ticks };
            scene.parts.burst(.zap, ahead, ItemUses.flare_height, 10, 1.4, 1.2);
            scene.sounds.insert(.flare_strike);
        },
        .mend => {
            const every = EntityStatus.rules.get(.mend).ticks;
            for (1..mend_halves + 1) |k| {
                scene.statuses.add(.player, .mend, @intCast(every * k), mend_halves);
            }
            scene.sounds.insert(.slowheal);
            const feet = engine_fixed.to_float(scene.player.feet_middle());
            scene.parts.burst(.balm, feet, 8, 8, 0.6, 0.4);
        },
        .bait => {
            uses.bait = .{ .at = ahead, .left = bait_ticks };
            scene.parts.burst(.scent, ahead, 2, 6, 0.5, 0.4);
            scene.sounds.insert(.bait_drop);
        },
    }
    return true;
}

// where a flare or the bait lands: a short toss ahead, kept off the hands so the mobs it
// draws are not on you; short of the first wall on the way
fn landing(scene: Scene) @Vector(2, f32) {
    const from = engine_fixed.to_float(scene.player.feet_middle());
    const dir = scene.player.dir.ahead();
    var at = interact.feet_and_reach(scene.player)[1];
    var d: f32 = interact.talk_reach_px + toss_step;
    while (d <= toss_px) : (d += toss_step) {
        const next = @Vector(2, f32){ from[0] + dir[0] * d, from[1] + dir[1] * d };
        const tile = overworld.tile_index(engine_fixed.px(engine_fixed.from_floats(next)));
        if (scene.solid[tile]) break;
        at = next;
    }
    return at;
}

pub fn step(scene: Scene) void {
    const uses = scene.uses;
    const parts = scene.parts;
    for (&uses.flares.items) |*flare| if (flare.left > 0) {
        flare.left -= 1;
        if (flare.left % ember_every == 0) {
            const velocity = [3]f32{ parts.range(-0.15, 0.15), 0, parts.range(0.3, 0.5) };
            const at = [2]f32{ flare.at[0] + parts.range(-1, 1), flare.at[1] };
            parts.emit(.ember, at, ItemUses.flare_height, velocity);
        }
        if (flare.left % spark_every == 0) {
            const velocity = [3]f32{
                parts.range(-0.6, 0.6),
                parts.range(-0.3, 0.3),
                parts.range(0.6, 1.1),
            };
            parts.emit(.zap, flare.at, ItemUses.flare_height, velocity);
        }
    };
    if (uses.bait.left > 0) {
        uses.bait.left -= 1;
        if (uses.bait.left % scent_every == 0) {
            const velocity = [3]f32{ parts.range(-0.1, 0.1), 0, parts.range(0.15, 0.25) };
            const at = [2]f32{ uses.bait.at[0] + parts.range(-2, 2), uses.bait.at[1] };
            parts.emit(.scent, at, 2, velocity);
        }
    }
    if (mending(scene) and scene.tick % shimmer_every == 0) {
        const feet = engine_fixed.box_to_float(scene.player.feet());
        const at = @Vector(2, f32){ feet[0] + parts.range(0, feet[2]), feet[1] + feet[3] };
        parts.emit(.balm, at, parts.range(2, 14), .{ 0, 0, parts.range(0.1, 0.25) });
    }
}

pub fn mending(scene: Scene) bool {
    return scene.statuses.stacks(.player, .mend) > 0;
}

// stacks that ran out this tick: each of Slowheal's gives its half heart
pub fn dropped(scene: Scene, drop: EntityStatus.Drop) void {
    if (drop.kind != .mend or drop.carrier != .player) return;
    const hp = @as(u16, drop.n) * fight_hp.half_heart;
    scene.vitals.health = player_health.heal(scene.vitals.health, hp, scene.skilltree.max_health);
    scene.parts.burst(.balm, engine_fixed.to_float(scene.player.feet_middle()), 10, 4, 0.5, 0.5);
}

// a mob's blow lands on the bait: it does nothing to it, only shakes the scent loose
pub fn swatted(scene: Scene) void {
    const uses = scene.uses;
    scene.parts.burst(.scent, uses.bait.at, 2, swat_wisps, 0.6, 0.5);
    scene.play_at(.bait_swat, engine_fixed.from_float(uses.bait.at[0]));
}

fn lighting_flare(
    uses: *const ItemUses,
    mid: @Vector(2, f32),
    player_at: @Vector(2, f32),
) ?@Vector(2, f32) {
    for (uses.flares.items) |flare| if (flare.left > 0) {
        const lit = ItemUses.flare_light.radius;
        const lights = engine_vecmath.near(flare.at, mid, lit) or
            engine_vecmath.near(flare.at, player_at, lit);
        if (lights) return flare.at;
    };
    return null;
}

/// by night a burning flare lighting mob i or the player `me` scares a shy one off: the
/// point it flees to
pub fn shied(scene: Scene, i: usize, player_at: engine_fixed.Vec) ?engine_fixed.Vec {
    const mobs = scene.mobs;
    if (!mobs.row(i).shies_light or !world_lighting.is_night(scene.hour)) return null;
    const mid = engine_fixed.to_float(mobs.middle(i));
    const me = engine_fixed.to_float(player_at);
    const flare = lighting_flare(scene.uses, mid, me) orelse return null;
    const give_up = engine_fixed.float_of(mobs.row(i).senses.give_up);
    return engine_fixed.from_floats(away_from(give_up, mid, flare));
}

// past the give up range, straight away from the light: a chase breaks off, nothing is spotted
fn away_from(give_up: f32, mid: @Vector(2, f32), light: @Vector(2, f32)) @Vector(2, f32) {
    const offset = mid - light;
    const len = engine_vecmath.len(offset);
    const dir: @Vector(2, f32) = if (len < 0.001)
        .{ 0, 1 }
    else
        .{ offset[0] / len, offset[1] / len };
    const far = give_up + shy_past_px;
    return .{ mid[0] + dir[0] * far, mid[1] + dir[1] * far };
}

test "away: past the give up range from where the mob stands, away from the light" {
    const t = std.testing;
    const away = away_from(150, .{ 100, 100 }, .{ 90, 100 });
    try t.expect(away[0] - 100 > 150 and away[1] == 100);
    const stays = away_from(150, .{ 5, 5 }, .{ 5, 5 });
    try t.expect(
        engine_vecmath.near(stays, .{ 5, 5 }, 170) and !engine_vecmath.near(stays, .{ 5, 5 }, 150),
    );
}
