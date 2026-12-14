//! the held consumables put to use: flares burning on the ground, the slow heal, the bait

const std = @import("std");
const catalog = @import("../../items/catalog.zig");
const lighting = @import("../../world/lighting.zig");
const player_health = @import("../../player/health.zig");
const Game = @import("../../Game.zig");
const overworld = @import("../../world/overworld.zig");
const Status = @import("../fight/Status.zig");
const interact = @import("interact.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");

const Uses = @This();

const max_flares = 4;
// four hours of the clock: most of a night lit, the place marked from afar
pub const flare_ticks = 4 * lighting.ticks_per_hour;
pub const flare_light: catalog.Light = .{ .radius = 80, .color = 0xff3820 };
pub const toss_px = 28;
const toss_step = 4;
pub const flare_height = 5;
// the bait is laid with full annoying stacks, dropping one by one on the status clock
const bait_stack_ticks = Status.rules.get(.annoying).ticks;
pub const bait_ticks = Status.rules.get(.annoying).max * bait_stack_ticks;
// a swat at the bait: how wide it is to a blow, the scent it throws off
const bait_box_px = 6;
const swat_wisps = 4;
const spark_every = 9;
const ember_every = 4;
const scent_every = 6;
const shimmer_every = 3;
// a mob shied off by the light goes for a point this far past its give up range
const shy_past_px = 16;

pub const Spot = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    left: u16 = 0,

    pub fn live(s: Spot) bool {
        return s.left > 0;
    }
};
// Slowheal's dose: a half heart a stack, one stack ending every mend tick
pub const mend_halves = Status.rules.get(.mend).max;

flares: engine.Pool(Spot, max_flares) = .{},
bait: Spot = .{},

// the hands are free to use a thing: standing, walking or running
fn hands_free(m: @import("../../Player.zig").Mode) bool {
    return switch (m) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph => false,
    };
}

// E with nothing else in reach: the held consumable is used, false when none is held; a
// slow heal while one runs or at full health is refused (the tired sound, nothing taken)
pub fn use_held(game: *Game) bool {
    const it = game.inventory.held() orelse return false;
    const effect = catalog.table.get(it).effect;
    if (effect == .none or !hands_free(game.player.mode)) return false;
    const u = &game.uses;
    if (effect == .mend and (mending(game) or game.vitals.health >= game.skilltree.max_health)) {
        game_sound.cue(game, .tired, game_sound.sound_kit(game).tired, 0);
        return true;
    }
    if (!game.inventory.take(it)) return false;
    const ahead = landing(game);
    switch (effect) {
        .none => unreachable,
        .flare => {
            u.flares.take().* = .{ .at = ahead, .left = flare_ticks };
            game.parts.burst(.zap, ahead, flare_height, 10, 1.4, 1.2);
            game.sounds.insert(.flare_strike);
        },
        .mend => {
            const every = Status.rules.get(.mend).ticks;
            for (1..mend_halves + 1) |k| {
                game.statuses.add(.player, .mend, @intCast(every * k), mend_halves);
            }
            game.sounds.insert(.slowheal);
            game.parts.burst(.balm, game.player.feet_middle(), 8, 8, 0.6, 0.4);
        },
        .bait => {
            u.bait = .{ .at = ahead, .left = bait_ticks };
            game.parts.burst(.scent, ahead, 2, 6, 0.5, 0.4);
            game.sounds.insert(.bait_drop);
        },
    }
    return true;
}

// where a flare or the bait lands: a short toss ahead, kept off the hands so the mobs it
// draws are not on you; short of the first wall on the way
fn landing(game: *const Game) @Vector(2, f32) {
    const from = game.player.feet_middle();
    const dir = game.player.dir.ahead();
    var at = interact.feet_and_reach(game)[1];
    var d: f32 = interact.talk_reach_px + toss_step;
    while (d <= toss_px) : (d += toss_step) {
        const next = @Vector(2, f32){ from[0] + dir[0] * d, from[1] + dir[1] * d };
        if (game.solid[overworld.tile_index(next)]) break;
        at = next;
    }
    return at;
}

// one tick: flares and the bait burn down, the slow heal gives its half hearts
pub fn step(game: *Game) void {
    const u = &game.uses;
    const p = &game.parts;
    for (&u.flares.items) |*f| if (f.left > 0) {
        f.left -= 1;
        if (f.left % ember_every == 0) {
            const v = [3]f32{ p.range(-0.15, 0.15), 0, p.range(0.3, 0.5) };
            p.emit(.ember, .{ f.at[0] + p.range(-1, 1), f.at[1] }, flare_height, v);
        }
        if (f.left % spark_every == 0) {
            const v = [3]f32{ p.range(-0.6, 0.6), p.range(-0.3, 0.3), p.range(0.6, 1.1) };
            p.emit(.zap, f.at, flare_height, v);
        }
    };
    if (u.bait.left > 0) {
        u.bait.left -= 1;
        if (u.bait.left % scent_every == 0) {
            const v = [3]f32{ p.range(-0.1, 0.1), 0, p.range(0.15, 0.25) };
            p.emit(.scent, .{ u.bait.at[0] + p.range(-2, 2), u.bait.at[1] }, 2, v);
        }
    }
    if (mending(game) and game.tick % shimmer_every == 0) {
        const f = game.player.feet();
        const at = @Vector(2, f32){ f[0] + p.range(0, f[2]), f[1] + f[3] };
        p.emit(.balm, at, p.range(2, 14), .{ 0, 0, p.range(0.1, 0.25) });
    }
}

pub fn mending(game: *const Game) bool {
    return game.statuses.stacks(.player, .mend) > 0;
}

// stacks that ran out this tick: each of Slowheal's gives its half heart
pub fn dropped(game: *Game, d: Status.Drop) void {
    if (d.kind != .mend or d.carrier != .player) return;
    const hp = @as(u16, d.n) * player_health.half_heart;
    game.vitals.health = player_health.heal(game.vitals.health, hp, game.skilltree.max_health);
    game.parts.burst(.balm, game.player.feet_middle(), 10, 4, 0.5, 0.5);
}

/// the bait's annoying stacks: full when laid, one fewer each stack's time, none once gone
pub fn bait_stacks(u: *const Uses) u3 {
    return @intCast((u.bait.left + bait_stack_ticks - 1) / bait_stack_ticks);
}

pub fn bait_box(u: *const Uses) [4]f32 {
    const half = bait_box_px / 2;
    return .{ u.bait.at[0] - half, u.bait.at[1] - half, bait_box_px, bait_box_px };
}

// a mob's blow lands on the bait: it does nothing to it, only shakes the scent loose
pub fn swatted(game: *Game) void {
    game.parts.burst(.scent, game.uses.bait.at, 2, swat_wisps, 0.6, 0.5);
    game_sound.play_at(game, .bait_swat, game.uses.bait.at[0]);
}

// the burning flare lighting mob i or the player, if any
fn lighting_flare(u: *const Uses, mid: @Vector(2, f32), me: @Vector(2, f32)) ?@Vector(2, f32) {
    for (u.flares.items) |f| if (f.left > 0) {
        const lit = flare_light.radius;
        if (engine.vecmath.near(f.at, mid, lit) or engine.vecmath.near(f.at, me, lit)) return f.at;
    };
    return null;
}

/// by night a burning flare lighting mob i or the player `me` scares a shy one off: the
/// point it flees to
pub fn shied(game: *const Game, i: usize, me: @Vector(2, f32)) ?@Vector(2, f32) {
    const r = &game.mobs;
    if (!r.row(i).shies_light or !lighting.is_night(game.hour())) return null;
    const mid = r.middle(i);
    const flare = lighting_flare(&game.uses, mid, me) orelse return null;
    return away_from(r.row(i).senses.give_up, mid, flare);
}

// past the give up range, straight away from the light: a chase breaks off, nothing is spotted
fn away_from(give_up: f32, mid: @Vector(2, f32), light: @Vector(2, f32)) @Vector(2, f32) {
    const d = mid - light;
    const len = engine.vecmath.len(d);
    const dir: @Vector(2, f32) = if (len < 0.001) .{ 0, 1 } else .{ d[0] / len, d[1] / len };
    const far = give_up + shy_past_px;
    return .{ mid[0] + dir[0] * far, mid[1] + dir[1] * far };
}

test "away: past the give up range from where the mob stands, away from the light" {
    const t = std.testing;
    const a = away_from(150, .{ 100, 100 }, .{ 90, 100 });
    try t.expect(a[0] - 100 > 150 and a[1] == 100);
    const on = away_from(150, .{ 5, 5 }, .{ 5, 5 });
    try t.expect(
        engine.vecmath.near(on, .{ 5, 5 }, 170) and !engine.vecmath.near(on, .{ 5, 5 }, 150),
    );
}
