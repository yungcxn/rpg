//! A Billion Volt, the thunder scroll: instant forked lightning, a strike the charge reaches with

// kb/design.txt magic round 3: a fork leaps from the hands to the nearest mob ahead at once and on
// to charged mobs near it; the held heavy pushes the mark out and widens it as the charge grows,
// lightning strikes it a beat after the release, wider in rain and wider still in a storm
const std = @import("std");
const Game = @import("../Game.zig");
const Hits = @import("Hits.zig");
const Status = @import("Status.zig");
const Zaps = @import("Zaps.zig");
const combat = @import("../fight/combat.zig");

const Thunder = @This();

pub const max = 4;
// a fork's reach from the hands and how wide ahead it looks (the cosine of its half angle)
pub const fork_px = 72;
pub const fork_cone = 0.55;
// with nobody ahead it crackles into the ground this far out
pub const fizzle_px = 40;
// the strike: how far ahead and how wide, from a tap to a full hold (`full_hold` ticks)
pub const reach_least = 24;
pub const reach_most = 88;
pub const radius_least = 12;
pub const radius_most = 32;
pub const full_hold = 90;
pub const delay = 18;
// px a bolt's jump reaches from the mob it hit
pub const jump_px = 56;
// px over the ground the strike's column starts
pub const column_px = 120;
pub const flash_ticks = 5;
// the screen holds this many ticks as a strike lands (the user: "freeze the screen a bit")
pub const freeze = 8;
pub const freeze_big = 12;
const mark_every = 5;
const hands_out = 6;
const hands_up = 10;

// a charged strike's echoes: more bolts on the spot, a little apart in place and time (none for
// a tap, two at a full charge); they hurt nothing
pub const echo_most = 2;
pub const echo_stray = 6;
pub const echo_late = [_]u8{ 1, 3 };

pub const Echo = struct { at: [2]f32 = .{ 0, 0 }, left: u8 = 0 };

pub const Strike = struct {
    at: [2]f32 = .{ 0, 0 },
    left: u8 = 0,
    // the charge it was called with, 0 to 1: its reach and its width
    charge: f32 = 0,
    damage: u8 = 0,
    poise: u8 = 0,
};

strikes: [max]Strike = @splat(.{}),
echoes: [max * echo_most]Echo = @splat(.{}),
// the last strike's spot and the ticks its flash still lights
flash_at: [2]f32 = .{ 0, 0 },
flash_left: u8 = 0,
// the held heavy's charge so far, 0 to 1 (kept through the release for the call)
held: f32 = 0,

// FIXME: the hands' point (hands_out, hands_up off the feet along the facing) is declared here
// and again in Fire.zig, which also builds it by hand in twin and throw: one Player.hands()
fn hands(game: *const Game) [2]f32 {
    const d = Game.facing_vec(game.player.dir);
    const f = game.player.feet_middle();
    return .{ f[0] + d[0] * hands_out, f[1] - hands_up + d[1] * hands_out };
}

/// a fork: lightning leaps from the hands to the nearest mob ahead in reach, then jumps on to
/// charged mobs near it (`jumps` times); with nobody ahead it crackles into the ground
pub fn fork(game: *Game, jumps: u2) void {
    const from = hands(game);
    const s = game.player.spec();
    const target = ahead(game) orelse {
        const d = Game.facing_vec(game.player.dir);
        const f = game.player.feet_middle();
        const ground = [2]f32{ f[0] + d[0] * fizzle_px, f[1] + d[1] * fizzle_px };
        Zaps.arc(game, from, ground, false);
        game.parts.burst(.zap, ground, 1, 6, 1.0, 1.2);
        game.play_at(.fork_crackle, ground[0]);
        return;
    };
    const to = game.robots.middle(target);
    Zaps.arc(game, from, to, false);
    game.play_at(.fork_crackle, to[0]);
    _ = Hits.hit_robot(game, target, s.damage, s.poise, from, .bolt_hit);
    charge(game, target, 1);
    jump(game, target, jumps, s.damage);
}

// the nearest living mob in the fork's cone and reach
fn ahead(game: *const Game) ?usize {
    const d = Game.facing_vec(game.player.dir);
    const f = game.player.feet_middle();
    const r = &game.robots;
    var best: ?usize = null;
    var best_d: f32 = fork_px;
    for (0..r.n) |i| {
        if (!r.alive(i)) continue;
        const m = r.feet(i);
        const v = [2]f32{ m[0] - f[0], m[1] - f[1] };
        const dist = std.math.hypot(v[0], v[1]);
        if (dist > best_d or dist < 1) continue;
        if ((v[0] * d[0] + v[1] * d[1]) / dist < fork_cone) continue;
        best_d = dist;
        best = i;
    }
    return best;
}

/// from mob `from` it jumps `jumps` times, each to the nearest charged mob in reach not yet
/// struck by it: an arc, the fork's damage, another charge stack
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

fn lerp(a: f32, b: f32, f: f32) f32 {
    return a + (b - a) * f;
}

/// the spot a strike of charge `f` lands on: further ahead of the feet the longer the hold
pub fn mark(game: *const Game, f: f32) [2]f32 {
    const d = Game.facing_vec(game.player.dir);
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
/// most: a fifth takes the first slot)
pub fn call(game: *Game) void {
    const s = game.player.spec();
    const th = &game.thunder;
    var slot: usize = 0;
    for (th.strikes, 0..) |st, k| if (st.left == 0) {
        slot = k;
        break;
    };
    const f = th.held;
    const at = mark(game, f);
    th.strikes[slot] = .{
        .at = at,
        .left = delay,
        .charge = f,
        .damage = s.damage,
        .poise = s.poise,
    };
    th.held = 0;
    game.play_at(.strike_call, at[0]);
}

/// each tick: the called strikes count down and land; the heavy held, its charge grows, the
/// mark crackles and the charge full snaps ready
pub fn step(game: *Game) void {
    const th = &game.thunder;
    th.flash_left -|= 1;
    // the echoes count first: one a strike queues this tick comes down at the earliest the next
    for (&th.echoes) |*e| {
        if (e.left == 0) continue;
        e.left -= 1;
        if (e.left == 0) echo(game, e.at);
    }
    for (&th.strikes) |*s| {
        if (s.left == 0) continue;
        s.left -= 1;
        if (s.left == 0) land(game, s.*);
    }
    marking(game);
}

// lightning comes down on the spot: the column, a flash, the thunder, everything in reach hit
// and charged (two stacks past half a charge)
fn land(game: *Game, s: Strike) void {
    const r = radius(game, s.charge);
    const big = s.charge >= 0.5;
    Zaps.arc(game, .{ s.at[0], s.at[1] - column_px }, s.at, true);
    game.thunder.flash_at = s.at;
    game.thunder.flash_left = flash_ticks;
    game.parts.burst(.spark, s.at, 1, 12, 1.8, 2.0);
    game.parts.burst(.zap, s.at, 2, 8, 1.4, 1.6);
    game.parts.burst(.clod, s.at, 1, 5, 1.2, 1.2);
    game.play_at(.lightning_strike, s.at[0]);
    const jolt: u8 = if (big) Game.leap_shake_charged else Game.leap_shake;
    game.shake = @max(game.shake, jolt);
    game.impact = Game.impact_ticks;
    const hold: u8 = if (big) freeze_big else freeze;
    game.hit_stop = @max(game.hit_stop, hold);
    echoes_of(game, s);
    const standing = Hits.burst_at(game, s.at, r, s.damage, s.poise);
    const stacks: u3 = if (big) 2 else 1;
    for (0..game.robots.n) |i| {
        if (standing & (@as(u16, 1) << @intCast(i)) != 0) charge(game, i, stacks);
    }
}

// the strike's echoes queued: one at half a charge, two at full, each strayed a few px off the
// spot by a hash and coming a few ticks later
fn echoes_of(game: *Game, s: Strike) void {
    const n: usize = @intFromFloat(@round(s.charge * echo_most));
    var placed: usize = 0;
    for (&game.thunder.echoes) |*e| {
        if (placed == n) return;
        if (e.left != 0) continue;
        const h = std.hash.int(game.tick *% 31 +% @as(u32, @intCast(placed)));
        const dx = @as(f32, @floatFromInt(h % (2 * echo_stray + 1))) - echo_stray;
        const dy = @as(f32, @floatFromInt((h >> 8) % (echo_stray + 1))) - echo_stray / 2;
        e.* = .{ .at = .{ s.at[0] + dx, s.at[1] + dy }, .left = echo_late[placed] };
        placed += 1;
    }
}

// an echo bolt comes down: its column, sparks, the flash again; no harm
fn echo(game: *Game, at: [2]f32) void {
    Zaps.arc(game, .{ at[0], at[1] - column_px }, at, true);
    game.parts.burst(.zap, at, 2, 5, 1.2, 1.4);
    game.thunder.flash_at = at;
    game.thunder.flash_left = flash_ticks;
}

// the charge a hold of `ticks` (from the heavy's start) has reached, 0 to 1
fn charge_of(ticks: u32) f32 {
    const wind = combat.spec(.thunder, .heavy).windup;
    if (ticks <= wind) return 0;
    const f = @as(f32, @floatFromInt(ticks - wind)) / (full_hold - wind);
    return @min(f, 1);
}

fn marking(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return;
    const th = &game.thunder;
    th.held = charge_of(p.mode_ticks);
    const at = mark(game, th.held);
    if (p.mode_ticks == full_hold) {
        game.parts.burst(.zap, at, 2, 8, 1.2, 1.4);
        game.play_at(.thunder_ready, at[0]);
    } else if (p.mode_ticks % mark_every == 0) {
        game.parts.burst(.zap, at, 1, 2, 0.5, 0.8);
    }
}

/// the ring the held heavy shows: where its strike would land and how wide (null: not charging)
pub fn marker(game: *const Game) ?struct { at: [2]f32, radius: f32 } {
    const p = &game.player;
    if (p.fighter() != .thunder or p.mode != .attack or p.move != .charge) return null;
    const f = game.thunder.held;
    return .{ .at = mark(game, f), .radius = radius(game, f) };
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
        const m = g.robots.feet(i);
        const x = f[0] + dx + @as(f32, @floatFromInt(i)) * gap;
        g.robots.pos[i][0] += x - m[0];
        g.robots.pos[i][1] += f[1] - m[1];
        g.robots.hp[i] = 100;
        g.robots.state[i] = .recover;
        g.robots.timer[i] = 60_000;
    }
    g.player.weapon = .thunder;
    g.mana = combat.max_mana;
    return g;
}

fn charge_of_mob(g: *const Game, i: usize) u3 {
    return g.statuses.stacks(Status.Carrier.robot(i), .charge);
}

test "thunder: a fork leaps at once to the mob ahead, charges it, jumps on to a charged one" {
    var g = scroll_with(40, 40);
    charge(&g, 1, 1);
    fork(&g, 1);
    try t.expect(g.robots.hp[0] < 100 and charge_of_mob(&g, 0) >= 1);
    try t.expect(g.robots.hp[1] < 100);
    var lone = scroll_with(40, 40);
    fork(&lone, 1);
    try t.expectEqual(@as(u8, 100), lone.robots.hp[1]);
    var behind = scroll_with(-40, 0);
    fork(&behind, 1);
    try t.expectEqual(@as(u8, 100), behind.robots.hp[0]);
}

test "thunder: the charge pushes the mark out and widens it; the strike lands after its beat" {
    var g = scroll_with(reach_most, 0);
    try t.expect(mark(&g, 0)[0] < mark(&g, 1)[0]);
    try t.expect(radius(&g, 0) < radius(&g, 1));
    g.thunder.held = 1;
    call(&g);
    for (0..delay - 1) |_| step(&g);
    try t.expectEqual(@as(u8, 100), g.robots.hp[0]);
    g.sounds = .empty;
    step(&g);
    try t.expect(g.robots.hp[0] < 100 and g.sounds.contains(.lightning_strike));
    try t.expectEqual(2, charge_of_mob(&g, 0));
    var tap = scroll_with(reach_most, 0);
    tap.thunder.held = 0;
    call(&tap);
    for (0..delay) |_| step(&tap);
    try t.expectEqual(@as(u8, 100), tap.robots.hp[0]);
}

test "thunder: the held heavy's charge grows with the hold and reaches full at full_hold" {
    var g = scroll_with(reach_most, 0);
    const hold = util.press(.heavy);
    g.step(hold);
    for (0..full_hold + 4) |_| g.step(hold);
    try t.expectEqual(@as(f32, 1), g.thunder.held);
    var called = false;
    for (0..80) |_| {
        g.step(.empty);
        called = called or g.sounds.contains(.strike_call);
    }
    try t.expect(called and g.robots.hp[0] < 100);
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
    call(&g);
    for (0..delay) |_| step(&g);
    var queued: usize = 0;
    for (g.thunder.echoes) |e| if (e.left != 0) {
        queued += 1;
        const spot = mark(&g, 1);
        try t.expect(@abs(e.at[0] - spot[0]) <= echo_stray);
        try t.expect(@abs(e.at[1] - spot[1]) <= echo_stray);
    };
    try t.expectEqual(echo_most, queued);
    const hp = g.robots.hp[0];
    for (0..echo_late[1]) |_| step(&g);
    try t.expectEqual(hp, g.robots.hp[0]);
    for (g.thunder.echoes) |e| try t.expectEqual(@as(u8, 0), e.left);
    var tap = scroll_with(reach_most, 0);
    call(&tap);
    for (0..delay) |_| step(&tap);
    for (tap.thunder.echoes) |e| try t.expectEqual(@as(u8, 0), e.left);
}
