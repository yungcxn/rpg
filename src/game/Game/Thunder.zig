//! A Billion Volt, the thunder scroll: forked bolts that jump between charged mobs, a called strike

// kb/design.txt magic: a bolt charges what it hits and jumps on to the nearest charged mob; the
// held heavy marks a spot ahead, lightning strikes it a beat after the release, wider in rain
// and wider still in a storm
const std = @import("std");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Shots = @import("Shots.zig");
const Status = @import("Status.zig");
const Zaps = @import("Zaps.zig");
const combat = @import("../fight/combat.zig");

const Thunder = @This();

pub const max = 4;
// px ahead of the feet the strike is called, ticks from the call to the strike
pub const mark_px = 48;
pub const delay = 18;
pub const radius_small = 16;
pub const radius_big = 24;
// px a bolt's jump reaches from the mob it hit
pub const jump_px = 56;
// px over the ground the strike's column starts
pub const column_px = 120;
pub const flash_ticks = 5;
// the screen holds this many ticks as a strike lands (the user: "freeze the screen a bit")
pub const freeze = 8;
pub const freeze_big = 12;
const mark_every = 5;

pub const Strike = struct {
    at: [2]f32 = .{ 0, 0 },
    left: u8 = 0,
    big: bool = false,
    damage: u8 = 0,
    poise: u8 = 0,
};

strikes: [max]Strike = @splat(.{}),
// the last strike's spot and the ticks its flash still lights
flash_at: [2]f32 = .{ 0, 0 },
flash_left: u8 = 0,

/// a forked bolt out of the player's hands the way they face
pub fn fork(game: *Game, kind: Shots.Kind) void {
    const d = Game.facing_vec(game.player.dir);
    const mid = game.player.feet_middle();
    const up = Shots.specs.get(kind).up;
    const at = [2]f32{ mid[0] + d[0] * Hits.bolt_out, mid[1] - up + d[1] * Hits.bolt_out };
    Shots.shoot(game, kind, .player, at, d, game.player.spec().damage);
}

/// from mob `from`, struck by a bolt, it jumps `jumps` times, each to the nearest charged mob
/// in reach not yet struck by it: an arc, the bolt's damage, another charge stack
pub fn jump(game: *Game, from: usize, jumps: u2, damage: u8) void {
    const r = &game.robots;
    var struck: u16 = @as(u16, 1) << @intCast(from);
    var at = from;
    for (0..jumps) |_| {
        const to = nearest_charged(game, at, struck) orelse return;
        struck |= @as(u16, 1) << @intCast(to);
        const a = r.middle(at);
        Zaps.arc(game, a, r.middle(to), false);
        _ = Hits.hit_robot(game, to, damage, combat.bolt_poise, a, .charge_zap);
        charge(game, to, 1);
        at = to;
    }
}

fn nearest_charged(game: *const Game, from: usize, struck: u16) ?usize {
    const r = &game.robots;
    const m = r.middle(from);
    var best: ?usize = null;
    var best_d: f32 = jump_px;
    for (0..r.n) |j| {
        if (struck & (@as(u16, 1) << @intCast(j)) != 0 or !r.alive(j)) continue;
        if (game.statuses.stacks(Status.Carrier.robot(j), .charge) == 0) continue;
        const o = r.middle(j);
        const d = std.math.hypot(o[0] - m[0], o[1] - m[1]);
        if (d > best_d) continue;
        best_d = d;
        best = j;
    }
    return best;
}

/// `stacks` charge stacks on machine i (none on an immune one)
pub fn charge(game: *Game, i: usize, stacks: u3) void {
    if (!game.robots.alive(i)) return;
    const most = Status.max_for(game.robots.kind[i], .charge);
    const c = Status.Carrier.robot(i);
    for (0..stacks) |_| game.statuses.add(c, .charge, Status.rules.get(.charge).ticks, most);
}

/// the spot a strike is called on: ahead of the player's feet the way they face
pub fn mark(game: *const Game) [2]f32 {
    const d = Game.facing_vec(game.player.dir);
    const f = game.player.feet_middle();
    return .{ f[0] + d[0] * mark_px, f[1] + d[1] * mark_px };
}

/// the heavy let go: the strike called on the mark, a beat to come (four at most: a fifth takes
/// the first slot)
pub fn call(game: *Game, big: bool) void {
    const s = game.player.spec();
    const th = &game.thunder;
    var slot: usize = 0;
    for (th.strikes, 0..) |st, k| if (st.left == 0) {
        slot = k;
        break;
    };
    const at = mark(game);
    th.strikes[slot] = .{
        .at = at,
        .left = delay,
        .big = big,
        .damage = s.damage,
        .poise = s.poise,
    };
    game.play_at(.strike_call, at[0]);
}

/// the strike's reach: wider in rain, wider still in a storm
pub fn radius(game: *const Game, big: bool) f32 {
    const w = game.weather();
    const base: f32 = if (big) radius_big else radius_small;
    return base * (1 + 0.5 * w.rain() + 0.5 * w.of(.storm));
}

/// each tick: the called strikes count down and land; the heavy held, the mark crackles and
/// the charge full snaps ready
pub fn step(game: *Game) void {
    const th = &game.thunder;
    th.flash_left -|= 1;
    for (&th.strikes) |*s| {
        if (s.left == 0) continue;
        s.left -= 1;
        if (s.left == 0) land(game, s.*);
    }
    marking(game);
}

// lightning comes down on the spot: the column, a flash, the thunder, everything in reach hit
// and charged (two stacks for the big strike)
fn land(game: *Game, s: Strike) void {
    const r = radius(game, s.big);
    Zaps.arc(game, .{ s.at[0], s.at[1] - column_px }, s.at, true);
    game.thunder.flash_at = s.at;
    game.thunder.flash_left = flash_ticks;
    game.parts.burst(.spark, s.at, 1, 12, 1.8, 2.0);
    game.parts.burst(.zap, s.at, 2, 8, 1.4, 1.6);
    game.parts.burst(.clod, s.at, 1, 5, 1.2, 1.2);
    game.play_at(.lightning_strike, s.at[0]);
    const jolt: u8 = if (s.big) Game.leap_shake_charged else Game.leap_shake;
    game.shake = @max(game.shake, jolt);
    game.impact = Game.impact_ticks;
    const hold: u8 = if (s.big) freeze_big else freeze;
    game.hit_stop = @max(game.hit_stop, hold);
    const standing = Hits.burst_at(game, s.at, r, s.damage, s.poise);
    const stacks: u3 = if (s.big) 2 else 1;
    for (0..game.robots.n) |i| {
        if (standing & (@as(u16, 1) << @intCast(i)) != 0) charge(game, i, stacks);
    }
}

fn marking(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return;
    const at = mark(game);
    if (p.mode_ticks == combat.charge_full) {
        game.parts.burst(.zap, at, 2, 8, 1.2, 1.4);
        game.play_at(.thunder_ready, at[0]);
    } else if (p.mode_ticks % mark_every == 0) {
        game.parts.burst(.zap, at, 1, 2, 0.5, 0.8);
    }
}

/// the spot a ring shows while the heavy is held, its reach by how long (null: not charging)
pub fn marker(game: *const Game) ?struct { at: [2]f32, radius: f32 } {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return null;
    return .{ .at = mark(game), .radius = radius(game, p.mode_ticks >= combat.charge_full) };
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

// the thunder scroll in hand, facing right, grazers at `dx` px right of the feet (and a second
// `gap` px beyond the first when gap > 0), mana full
fn scroll_with(dx: f32, gap: f32) Game {
    var g = Game.init_plain(&world_mod.overworld);
    const two = gap > 0;
    g.robots = .init(g.world.robot_homes[0..2], &.{ .grazer, .grazer });
    g.robots.n = if (two) 2 else 1;
    g.player.dir = .right;
    const f = g.player.feet_middle();
    for (0..g.robots.n) |i| {
        const m = g.robots.middle(i);
        const x = f[0] + dx + @as(f32, @floatFromInt(i)) * gap;
        g.robots.pos[i][0] += x - m[0];
        g.robots.pos[i][1] += f[1] - 8 - m[1];
        g.robots.hp[i] = 100;
        g.robots.state[i] = .recover;
        g.robots.timer[i] = 60_000;
    }
    g.player.weapon = .thunder;
    g.mana = combat.max_mana;
    return g;
}

fn charge_of(g: *const Game, i: usize) u3 {
    return g.statuses.stacks(Status.Carrier.robot(i), .charge);
}

test "thunder: a fork charges what it hits, then jumps on to a charged mob near it" {
    var g = scroll_with(40, 40);
    charge(&g, 1, 1);
    fork(&g, .fork);
    for (0..40) |_| g.step(.empty);
    try t.expect(charge_of(&g, 0) >= 1);
    try t.expect(g.robots.hp[1] < 100);
    var g2 = scroll_with(40, 40);
    fork(&g2, .fork);
    for (0..40) |_| g2.step(.empty);
    try t.expectEqual(@as(u8, 100), g2.robots.hp[1]);
}

test "thunder: the heavy calls a strike on the mark, landing only after its beat" {
    var g = scroll_with(mark_px, 0);
    call(&g, false);
    for (0..delay - 1) |_| step(&g);
    try t.expectEqual(@as(u8, 100), g.robots.hp[0]);
    g.sounds = .empty;
    step(&g);
    try t.expect(g.robots.hp[0] < 100 and g.sounds.contains(.lightning_strike));
    try t.expectEqual(1, charge_of(&g, 0));
    var big = scroll_with(mark_px, 0);
    call(&big, true);
    for (0..delay) |_| step(&big);
    try t.expectEqual(2, charge_of(&big, 0));
}

test "thunder: held past a full charge the heavy is the big strike; let go early, the small" {
    for ([_]bool{ false, true }) |full| {
        var g = scroll_with(mark_px, 0);
        const hold = util.press(.heavy);
        g.step(hold);
        const held: usize = if (full) combat.charge_full + 4 else combat.charge_min + 2;
        for (0..held) |_| g.step(hold);
        var called = false;
        for (0..80) |_| {
            g.step(.empty);
            called = called or g.sounds.contains(.strike_call);
        }
        try t.expect(called);
        try t.expectEqual(@as(u3, if (full) 2 else 1), charge_of(&g, 0));
    }
}

test "thunder: the strike reaches wider in rain, wider still in a storm" {
    var g = scroll_with(mark_px, 0);
    g.weather_forced = .{ .kind = .clear, .strength = 1 };
    const dry = radius(&g, false);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = radius(&g, false);
    g.weather_forced = .{ .kind = .storm, .strength = 1 };
    const storm = radius(&g, false);
    try t.expect(dry < wet and wet < storm);
    try t.expectEqual(@as(f32, radius_small * 2), storm);
}
