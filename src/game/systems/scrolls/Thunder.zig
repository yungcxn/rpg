//! A Billion Volt, the thunder scroll: instant forked lightning, a strike the charge reaches with

// kb/design/combat.txt magic round 3: a fork leaps from the hands to the nearest mob ahead at once
// and on to charged mobs near it; the held heavy pushes the mark out and widens it as the charge
// grows, lightning strikes it a beat after the release, wider in rain and wider still in a storm
const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const Dummy = @import("../../entities/Dummy.zig");
const hits = @import("../fight/hits.zig");
const Status = @import("../fight/Status.zig");
const Zaps = @import("Zaps.zig");
const combat = @import("../../fight/combat.zig");

const echo_salt = 0x200;

const Thunder = @This();

pub const max = 4;
// a fork's reach from the hands and how wide ahead it looks (the cosine of its half angle)
const fork_px = 72;
const fork_cone = 0.55;
// with nobody ahead it crackles into the ground this far out
const fizzle_px = 40;
// the strike: how far ahead and how wide, from a tap to a full hold (`combat.charge_full`, where
// the charged strike is ready)
const reach_least = 24;
const reach_most = 88;
const radius_least = 12;
const radius_most = 32;
pub const delay = 18;
// px a bolt's jump reaches from the mob it hit
const jump_px = 56;
// px over the ground the strike's column starts
const column_px = 120;
const flash_ticks = 5;
// the screen holds this many ticks as a strike lands (the user: "freeze the screen a bit")
pub const freeze = 8;
const freeze_big = 12;
const mark_every = 5;

// a charged strike's echoes: more bolts on the spot, a little apart in place and time (none for
// a tap, two at a full charge); they hurt nothing
const echo_most = 2;
const echo_stray = 6;
const echo_late = [_]u8{ 1, 3 };

pub const Echo = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    left: u8 = 0,

    pub fn live(e: Echo) bool {
        return e.left != 0;
    }
};

pub const Strike = struct {
    at: @Vector(2, f32) = .{ 0, 0 },
    left: u8 = 0,
    // the charge it was called with, 0 to 1: its reach and its width
    charge: f32 = 0,
    // the charged strike's: the bigger jolt, hold, charge and echoes
    big: bool = false,
    damage: u16 = 0,
    poise: u8 = 0,

    pub fn live(s: Strike) bool {
        return s.left != 0;
    }
};

strikes: engine.Pool(Strike, max) = .{},
echoes: engine.Pool(Echo, max * echo_most) = .{},
// the last strike's spot and the ticks its flash still lights
flash_at: @Vector(2, f32) = .{ 0, 0 },
flash_left: u8 = 0,
// the held heavy's charge so far, 0 to 1 (kept through the release for the call)
held: f32 = 0,

/// a fork: lightning leaps from the hands to the nearest mob ahead in reach (or the dummy), then
/// jumps on to charged mobs near it (`jumps` times); with nobody ahead it crackles into the ground
pub fn fork(game: *Game, jumps: u2) void {
    const from = game.player.hands();
    const s = game.player.spec();
    const target = ahead(game) orelse {
        const d = game.player.dir.ahead();
        const f = game.player.feet_middle();
        const ground = @Vector(2, f32){ f[0] + d[0] * fizzle_px, f[1] + d[1] * fizzle_px };
        Zaps.arc(game, from, ground, false);
        game.parts.burst(.zap, ground, 1, 6, 1.0, 1.2);
        game_sound.play_at(game, .fork_crackle, ground[0]);
        return;
    };
    const to = target.middle(game);
    Zaps.arc(game, from, to, false);
    game_sound.play_at(game, .fork_crackle, to[0]);
    switch (target) {
        .mob => |i| {
            _ = hits.hit_mob(game, i, .light, s.damage, s.poise, from, .bolt_hit);
            charge(game, i, 1);
            jump(game, i, jumps, s.damage);
        },
        .dummy => {
            hits.hit_dummy(game, if (to[0] < from[0]) -1 else 1, s.damage, .light);
            game.parts.burst(.zap, to, 1, 4, 1.0, 1.2);
        },
        .object => unreachable,
    }
}

// the nearest living mob in the fork's cone and reach, or the dummy when it stands nearer
fn ahead(game: *const Game) ?hits.Target {
    const way = game.player.dir.ahead();
    const feet = game.player.feet_middle();
    var best: ?hits.Target = null;
    var best_px: f32 = fork_px;
    if (in_cone(feet, way, Dummy.feet(overworld.baked.dummy), best_px)) |px| {
        best = .dummy;
        best_px = px;
    }
    const r = &game.mobs;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const px = in_cone(feet, way, r.feet(i), best_px) orelse continue;
        best = .{ .mob = @intCast(i) };
        best_px = px;
    }
    return best;
}

// px from `from` to `to` when it lies nearer than `reach` inside the fork's cone round `way`
fn in_cone(from: @Vector(2, f32), way: @Vector(2, f32), to: @Vector(2, f32), reach: f32) ?f32 {
    const v = to - from;
    const px = std.math.hypot(v[0], v[1]);
    if (px > reach or px < 1) return null;
    if (@reduce(.Add, v * way) / px < fork_cone) return null;
    return px;
}

/// from mob `from` it jumps `jumps` times, each to the nearest charged mob in reach not yet
/// struck by it: an arc, the fork's damage, another charge stack
pub fn jump(game: *Game, from: usize, jumps: u2, damage: u16) void {
    const r = &game.mobs;
    var struck: Mobs.Set = .empty;
    struck.set(from);
    var at = from;
    for (0..jumps) |_| {
        const to = nearest_charged(game, at, struck) orelse return;
        struck.set(to);
        const a = r.middle(at);
        Zaps.arc(game, a, r.middle(to), false);
        _ = hits.hit_mob(game, to, .graze, damage, thunder.bolt_poise, a, .charge_zap);
        charge(game, to, 1);
        at = to;
    }
}

fn nearest_charged(game: *const Game, from: usize, struck: Mobs.Set) ?usize {
    const Seen = struct { game: *const Game, struck: Mobs.Set };
    const seen: Seen = .{ .game = game, .struck = struck };
    return game.mobs.nearest(game.mobs.middle(from), jump_px, seen, struct {
        fn passed(s: Seen, j: usize) bool {
            if (s.struck.isSet(j)) return true;
            return s.game.statuses.stacks(Status.Carrier.mob(j), .charge) == 0;
        }
    }.passed);
}

/// `stacks` charge stacks on mob i (none on an immune one)
pub fn charge(game: *Game, i: usize, stacks: u3) void {
    if (!game.mobs.alive(i)) return;
    const most = Status.max_for(game.mobs.kind[i], .charge);
    const c = Status.Carrier.mob(i);
    for (0..stacks) |_| game.statuses.add(c, .charge, Status.rules.get(.charge).ticks, most);
}

fn lerp(a: f32, b: f32, f: f32) f32 {
    return a + (b - a) * f;
}

/// the spot a strike of charge `f` lands on: further ahead of the feet the longer the hold
pub fn mark(game: *const Game, f: f32) @Vector(2, f32) {
    const d = game.player.dir.ahead();
    const feet = game.player.feet_middle();
    const px = lerp(reach_least, reach_most, f);
    return .{ feet[0] + d[0] * px, feet[1] + d[1] * px };
}

/// a strike's width: by its charge, wider in rain, wider still in a storm
pub fn radius(game: *const Game, f: f32) f32 {
    const w = game.weather();
    return lerp(radius_least, radius_most, f) * (1 + 0.5 * w.rain() + 0.5 * w.of(.storm));
}

/// the heavy let go: the strike called on the mark the charge reached, a beat to come (four at
/// most: a fifth takes the first slot); `big` the charged one
pub fn call(game: *Game, big: bool) void {
    const s = game.player.spec();
    const th = &game.thunder;
    const f = th.held;
    const at = mark(game, f);
    // all called: the first slot gives way
    const slot = th.strikes.take_free() orelse &th.strikes.items[0];
    slot.* = .{
        .at = at,
        .left = delay,
        .charge = f,
        .big = big,
        .damage = s.damage,
        .poise = s.poise,
    };
    th.held = 0;
    game_sound.play_at(game, .strike_call, at[0]);
}

/// each tick: the called strikes count down and land; the heavy held, its charge grows, the
/// mark crackles and the charge full snaps ready
pub fn step(game: *Game, _: ?[4]f32) void {
    const th = &game.thunder;
    th.flash_left -|= 1;
    // the echoes count first: one a strike queues this tick comes down at the earliest the next
    for (&th.echoes.items) |*e| {
        if (e.left == 0) continue;
        e.left -= 1;
        if (e.left == 0) echo(game, e.at);
    }
    for (&th.strikes.items) |*s| {
        if (s.left == 0) continue;
        s.left -= 1;
        if (s.left == 0) land(game, s.*);
    }
    marking(game);
}

// lightning comes down on the spot: the column, a flash, the thunder, everything in reach hit
// and charged (two stacks from the charged strike)
fn land(game: *Game, s: Strike) void {
    const r = radius(game, s.charge);
    const big = s.big;
    Zaps.arc(game, .{ s.at[0], s.at[1] - column_px }, s.at, true);
    game.thunder.flash_at = s.at;
    game.thunder.flash_left = flash_ticks;
    game.parts.burst(.spark, s.at, 1, 12, 1.8, 2.0);
    game.parts.burst(.zap, s.at, 2, 8, 1.4, 1.6);
    game.parts.burst(.clod, s.at, 1, 5, 1.2, 1.2);
    game_sound.play_at(game, .lightning_strike, s.at[0]);
    const jolt: u8 = if (big) Game.leap_shake_charged else Game.leap_shake;
    game.shake = @max(game.shake, jolt);
    game.impact = hits.impact_ticks;
    const hold: u8 = if (big) freeze_big else freeze;
    game.hit_stop = @max(game.hit_stop, hold);
    echoes_of(game, s);
    const standing = hits.burst_at(game, s.at, r, s.damage, s.poise);
    const stacks: u3 = if (big) 2 else 1;
    for (0..game.mobs.n) |i| {
        if (standing.isSet(i)) charge(game, i, stacks);
    }
}

// the strike's echoes queued: one from half a charge, two for the charged strike, each strayed a
// few px off the spot by a hash and coming a few ticks later
fn echoes_of(game: *Game, s: Strike) void {
    const by_charge: usize = @intFromFloat(@round(s.charge * echo_most));
    const n: usize = if (s.big) echo_most else @min(by_charge, echo_most - 1);
    for (0..n) |placed| {
        const e = game.thunder.echoes.take_free() orelse return;
        const h = engine.Rng.hash(game.tick, echo_salt +% @as(u32, @intCast(placed)));
        const dx = @as(f32, @floatFromInt(h % (2 * echo_stray + 1))) - echo_stray;
        const dy = @as(f32, @floatFromInt((h >> 8) % (echo_stray + 1))) - echo_stray / 2;
        e.* = .{ .at = .{ s.at[0] + dx, s.at[1] + dy }, .left = echo_late[placed] };
    }
}

// an echo bolt comes down: its column, sparks, the flash again; no harm
fn echo(game: *Game, at: @Vector(2, f32)) void {
    Zaps.arc(game, .{ at[0], at[1] - column_px }, at, true);
    game.parts.burst(.zap, at, 2, 5, 1.2, 1.4);
    game.thunder.flash_at = at;
    game.thunder.flash_left = flash_ticks;
}

// the charge a hold of `ticks` (from the heavy's start) has reached, 0 to 1
fn charge_of(ticks: u32) f32 {
    const wind = combat.spec(.thunder, .heavy).windup;
    if (ticks <= wind) return 0;
    const f = @as(f32, @floatFromInt(ticks - wind)) / (combat.charge_full - wind);
    return @min(f, 1);
}

fn marking(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return;
    const th = &game.thunder;
    th.held = charge_of(p.mode_ticks);
    const at = mark(game, th.held);
    if (p.mode_ticks == combat.charge_full) {
        game.parts.burst(.zap, at, 2, 8, 1.2, 1.4);
        game_sound.play_at(game, .thunder_ready, at[0]);
    } else if (p.mode_ticks % mark_every == 0) {
        game.parts.burst(.zap, at, 1, 2, 0.5, 0.8);
    }
}

/// the ring the held heavy shows: where its strike would land and how wide (null: not charging)
pub fn marker(game: *const Game) ?struct { at: @Vector(2, f32), radius: f32 } {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return null;
    const f = game.thunder.held;
    return .{ .at = mark(game, f), .radius = radius(game, f) };
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const thunder = @import("../../fight/weapons/thunder.zig");
const game_sound = @import("../audio/sound.zig");

// the thunder scroll in hand, facing right, grazers at `dx` px right of the feet (and a second
// `gap` px beyond the first when gap > 0), mana full
fn scroll_with(dx: f32, gap: f32) Game {
    var g = Game.init_plain();
    const two = gap > 0;
    test_util.arena(&g, overworld.baked.mob_homes[0..2], &.{ .grazer, .grazer });
    g.mobs.n = if (two) 2 else 1;
    g.player.dir = .right;
    const f = g.player.feet_middle();
    for (0..g.mobs.n) |i| {
        const m = g.mobs.feet(i);
        const x = f[0] + dx + @as(f32, @floatFromInt(i)) * gap;
        g.mobs.pos[i][0] += x - m[0];
        g.mobs.pos[i][1] += f[1] - m[1];
        g.mobs.hp[i] = 1000;
        test_util.still(&g, i);
    }
    g.player.weapon = .thunder;
    g.vitals.mana = @floatFromInt(g.skilltree.vessel);
    return g;
}

fn charge_of_mob(g: *const Game, i: usize) u3 {
    return g.statuses.stacks(Status.Carrier.mob(i), .charge);
}

test "thunder: a fork leaps at once to the mob ahead, charges it, jumps on to a charged one" {
    var g = scroll_with(40, 40);
    charge(&g, 1, 1);
    fork(&g, 1);
    try t.expect(g.mobs.hp[0] < 1000 and charge_of_mob(&g, 0) >= 1);
    try t.expect(g.mobs.hp[1] < 1000);
    var lone = scroll_with(40, 40);
    fork(&lone, 1);
    try t.expectEqual(@as(u16, 1000), lone.mobs.hp[1]);
    var behind = scroll_with(-40, 0);
    fork(&behind, 1);
    try t.expectEqual(@as(u16, 1000), behind.mobs.hp[0]);
}

test "thunder: a fork with only the dummy ahead strikes it" {
    var g = Game.init_plain();
    g.mobs.n = 0;
    g.player.weapon = .thunder;
    test_util.feet_at(&g, Dummy.feet(overworld.baked.dummy) - @Vector(2, f32){ 40, 0 });
    g.player.dir = .right;
    fork(&g, 1);
    try t.expectEqual(@as(u32, 1), g.dummy.hits);
}

test "thunder: the charge pushes the mark out and widens it; the strike lands after its beat" {
    var g = scroll_with(reach_most, 0);
    try t.expect(mark(&g, 0)[0] < mark(&g, 1)[0]);
    try t.expect(radius(&g, 0) < radius(&g, 1));
    g.thunder.held = 1;
    call(&g, true);
    for (0..delay - 1) |_| step(&g, null);
    try t.expectEqual(@as(u16, 1000), g.mobs.hp[0]);
    g.sounds = .empty;
    step(&g, null);
    try t.expect(g.mobs.hp[0] < 1000 and g.sounds.contains(.lightning_strike));
    try t.expectEqual(2, charge_of_mob(&g, 0));
    var tap = scroll_with(reach_most, 0);
    tap.thunder.held = 0;
    call(&tap, false);
    for (0..delay) |_| step(&tap, null);
    try t.expectEqual(@as(u16, 1000), tap.mobs.hp[0]);
}

test "thunder: the held heavy's charge is full, ready and charged on the one tick, charge_full" {
    var g = scroll_with(reach_most, 0);
    const hold = test_util.press(.heavy);
    g.step(hold);
    while (g.player.mode_ticks < combat.charge_full) {
        try t.expect(g.thunder.held < 1 and !g.sounds.contains(.thunder_ready));
        g.step(hold);
    }
    try t.expectEqual(@as(f32, 1), g.thunder.held);
    try t.expect(g.sounds.contains(.thunder_ready));
    g.step(.empty);
    try t.expectEqual(combat.Move.charged, g.player.move);
    var called = g.sounds.contains(.strike_call);
    for (0..80) |_| {
        g.step(.empty);
        called = called or g.sounds.contains(.strike_call);
    }
    try t.expect(called and g.mobs.hp[0] < 1000);
    try t.expectEqual(2, charge_of_mob(&g, 0));
}

test "thunder: the strike reaches wider in rain, wider still in a storm" {
    var g = scroll_with(reach_least, 0);
    g.weather_forced = .{ .kind = .clear, .strength = 1 };
    const dry = radius(&g, 0);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = radius(&g, 0);
    g.weather_forced = .{ .kind = .storm, .strength = 1 };
    const storm = radius(&g, 0);
    try t.expect(dry < wet and wet < storm);
    try t.expectEqual(@as(f32, radius_least * 2), storm);
}

test "thunder: a full charge brings two echo bolts a little apart and later, a tap none" {
    var g = scroll_with(reach_most, 0);
    g.thunder.held = 1;
    call(&g, true);
    for (0..delay) |_| step(&g, null);
    var queued: usize = 0;
    for (g.thunder.echoes.items) |e| if (e.left != 0) {
        queued += 1;
        const spot = mark(&g, 1);
        try t.expect(@abs(e.at[0] - spot[0]) <= echo_stray);
        try t.expect(@abs(e.at[1] - spot[1]) <= echo_stray);
    };
    try t.expectEqual(echo_most, queued);
    const hp = g.mobs.hp[0];
    for (0..echo_late[1]) |_| step(&g, null);
    try t.expectEqual(hp, g.mobs.hp[0]);
    for (g.thunder.echoes.items) |e| try t.expectEqual(@as(u8, 0), e.left);
    var tap = scroll_with(reach_most, 0);
    call(&tap, false);
    for (0..delay) |_| step(&tap, null);
    for (tap.thunder.echoes.items) |e| try t.expectEqual(@as(u8, 0), e.left);
}
