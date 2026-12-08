//! the held consumables put to use: flares burning on the ground, the slow heal, the bait

const std = @import("std");
const items = @import("../player/items.zig");
const lighting = @import("../land/lighting.zig");
const robots_mod = @import("../machines/robots.zig");
const health_rules = @import("../player/health.zig");
const Game = @import("../Game.zig");
const Status = @import("Status.zig");
const Reach = @import("Reach.zig");

const Uses = @This();
const Kind = robots_mod.Kind;

pub const max_flares = 4;
// four hours of the clock: most of a night lit, the place marked from afar
pub const flare_ticks = 4 * lighting.ticks_per_hour;
pub const flare_light: items.Light = .{ .radius = 80, .color = 0xff3820 };
pub const toss_px = 28;
const toss_step = 4;
pub const flare_height = 5;
pub const bait_ticks = 20 * Game.ticks_per_second;
// how far the bait's scent carries: past a grazer's own spot range (72), so it draws
pub const scent_px = 112;
const spark_every = 9;
const ember_every = 4;
const scent_every = 6;
const shimmer_every = 3;
// a machine shied off by the light goes for a point this far past its give up range
const shy_past_px = 16;

pub const Spot = struct { at: [2]f32 = .{ 0, 0 }, left: u16 = 0 };
// Slowheal's dose: a half heart a stack, one stack ending every mend tick
pub const mend_halves = Status.rules.get(.mend).max;

flares: [max_flares]Spot = @splat(.{}),
bait: Spot = .{},

// the hands are free to use a thing: standing, walking or running
fn hands_free(m: @import("../player/Player.zig").Mode) bool {
    return switch (m) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph => false,
    };
}

// E with nothing else in reach: the held consumable is used, false when none is held. A
// slow heal while one runs or at full health is refused (the tired sound, nothing taken)
pub fn use_held(game: *Game) bool {
    const it = game.inventory.held() orelse return false;
    const effect = items.info.get(it).effect;
    if (effect == .none or !hands_free(game.player.mode)) return false;
    const u = &game.uses;
    if (effect == .mend and (mending(game) or game.health >= game.tree.max_health)) {
        game.cue(.tired, game.kit().tired, 0);
        return true;
    }
    if (!game.inventory.take(it)) return false;
    const ahead = landing(game);
    switch (effect) {
        .none => unreachable,
        .flare => {
            u.flares[u.dimmest()] = .{ .at = ahead, .left = flare_ticks };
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

// where a flare or the bait lands: a short toss ahead, kept off the hands so the machines it
// draws are not on you; short of the first wall on the way
fn landing(game: *const Game) [2]f32 {
    const from = game.player.feet_middle();
    const dir = Game.facing_vec(game.player.dir);
    var at = Reach.feet_and_reach(game)[1];
    var d: f32 = Game.talk_reach_px + toss_step;
    while (d <= toss_px) : (d += toss_step) {
        const next = [2]f32{ from[0] + dir[0] * d, from[1] + dir[1] * d };
        if (game.solid[Game.tile_index(next)]) break;
        at = next;
    }
    return at;
}

// the slot a new flare takes: a spent one, else the one nearest burning out
fn dimmest(u: *const Uses) usize {
    var best: usize = 0;
    for (u.flares, 0..) |f, k| if (f.left < u.flares[best].left) {
        best = k;
    };
    return best;
}

// one tick: flares and the bait burn down, the slow heal gives its half hearts
pub fn step(game: *Game) void {
    const u = &game.uses;
    const p = &game.parts;
    for (&u.flares) |*f| if (f.left > 0) {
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
    baiting(game);
    if (mending(game) and game.tick % shimmer_every == 0) {
        const f = game.player.feet();
        const at = [2]f32{ f[0] + p.range(0, f[2]), f[1] + f[3] };
        p.emit(.balm, at, p.range(2, 14), .{ 0, 0, p.range(0.1, 0.25) });
    }
}

pub fn mending(game: *const Game) bool {
    return game.statuses.stacks(.player, .mend) > 0;
}

// stacks that ran out this tick: each of Slowheal's gives its half heart
pub fn dropped(game: *Game, d: Status.Drop) void {
    if (d.kind != .mend or d.carrier != .player) return;
    game.health = health_rules.heal(game.health, d.n, game.tree.max_health);
    game.parts.burst(.balm, game.player.feet_middle(), 10, 4, 0.5, 0.5);
}

// the machines the bait's scent reaches (or the collie they follow) are baited, kept so while
// they smell it
fn baiting(game: *Game) void {
    const r = &game.robots;
    const u = &game.uses;
    for (0..r.n) |i| {
        if (!drawn(r.kind[i])) continue;
        const lead = r.herd.leader(r, i);
        const scent = smells(u, r.middle(i)) or (if (lead) |l| smells(u, r.middle(l)) else false);
        const keep = Status.rules.get(.baited).ticks;
        if (scent) game.statuses.add(Status.Carrier.robot(i), .baited, keep, 1);
    }
}

// what pulls a machine this tick
pub const Pull = enum { player, bait, away };

// what a machine senses of the laid things: night, a burning flare lighting it or the
// player, the bait's scent on it (or on the collie it follows)
pub const Senses = struct { night: bool = false, lit: bool = false, scent: bool = false };

// the field machines that shy from a flare at night: the grazers, the crabs and the collie
// (the tripod has lamps of its own, the banger sits at home, the kites and the pigeonhole
// sleep or wait)
pub fn shies_light(k: Kind) bool {
    return switch (k) {
        .grazer, .crab, .collie => true,
        .banger, .tripod, .kite, .pigeonhole => false,
    };
}

// the herd's animals the bait draws: the grazers and their collie
pub fn drawn(k: Kind) bool {
    return switch (k) {
        .grazer, .collie => true,
        .crab, .banger, .tripod, .kite, .pigeonhole => false,
    };
}

// the light first (a scared machine eats no bait), then the scent, else the player
pub fn pull_of(k: Kind, s: Senses) Pull {
    if (s.night and s.lit and shies_light(k)) return .away;
    if (s.scent and drawn(k)) return .bait;
    return .player;
}

fn near(a: [2]f32, b: [2]f32, r: f32) bool {
    const dx = a[0] - b[0];
    const dy = a[1] - b[1];
    return dx * dx + dy * dy < r * r;
}

// the burning flare lighting machine i or the player, if any
fn lighting_flare(u: *const Uses, mid: [2]f32, me: [2]f32) ?[2]f32 {
    for (u.flares) |f| if (f.left > 0) {
        if (near(f.at, mid, flare_light.radius) or near(f.at, me, flare_light.radius)) return f.at;
    };
    return null;
}

fn smells(u: *const Uses, at: [2]f32) bool {
    return u.bait.left > 0 and near(u.bait.at, at, scent_px);
}

// the point machine i goes after this tick instead of the player's feet `me`
pub fn target_of(game: *const Game, i: usize, me: [2]f32) [2]f32 {
    const r = &game.robots;
    const u = &game.uses;
    const mid = r.middle(i);
    const flare = lighting_flare(u, mid, me);
    const s: Senses = .{
        .night = lighting.is_night(game.hour()),
        .lit = flare != null,
        .scent = game.statuses.stacks(Status.Carrier.robot(i), .baited) > 0,
    };
    return switch (pull_of(r.kind[i], s)) {
        .player => me,
        .bait => u.bait.at,
        .away => away_from(r.row(i).senses.give_up, mid, flare.?),
    };
}

// past the give up range, straight away from the light: a chase breaks off, nothing is spotted
fn away_from(give_up: f32, mid: [2]f32, light: [2]f32) [2]f32 {
    const d = [2]f32{ mid[0] - light[0], mid[1] - light[1] };
    const len = @sqrt(d[0] * d[0] + d[1] * d[1]);
    const dir = if (len < 0.001) [2]f32{ 0, 1 } else [2]f32{ d[0] / len, d[1] / len };
    const far = give_up + shy_past_px;
    return .{ mid[0] + dir[0] * far, mid[1] + dir[1] * far };
}

test "pull: every kind and every sense: the light first at night, then the scent" {
    const t = std.testing;
    for (std.enums.values(Kind)) |k| for (0..8) |bits| {
        const s: Senses = .{ .night = bits & 1 != 0, .lit = bits & 2 != 0, .scent = bits & 4 != 0 };
        const p = pull_of(k, s);
        const shy = s.night and s.lit and shies_light(k);
        try t.expectEqual(shy, p == .away);
        try t.expectEqual(!shy and s.scent and drawn(k), p == .bait);
        if (!s.scent and !(s.night and s.lit)) try t.expectEqual(Pull.player, p);
        if (!drawn(k) and !shies_light(k)) try t.expectEqual(Pull.player, p);
    };
}

test "away: past the give up range from where the machine stands, away from the light" {
    const t = std.testing;
    const a = away_from(150, .{ 100, 100 }, .{ 90, 100 });
    try t.expect(a[0] - 100 > 150 and a[1] == 100);
    const on = away_from(150, .{ 5, 5 }, .{ 5, 5 });
    try t.expect(near(on, .{ 5, 5 }, 170) and !near(on, .{ 5, 5 }, 150));
}
