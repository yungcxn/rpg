//! A Billion Volt, the thunder scroll: instant forked lightning, a strike the charge reaches with

// kb/design/combat.txt magic round 3: a fork leaps from the hands to the nearest mob ahead at once
// and on to charged mobs near it; the held heavy pushes the mark out and widens it as the charge
// grows, lightning strikes it a beat after the release, wider in rain and wider still in a storm
const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
const Dummy = @import("../../entities/Dummy.zig");
const hits = @import("../fight/hits.zig");
const Status = @import("../../entities/Status.zig");
const Zaps = @import("Zaps.zig");
const Player = @import("../../Player.zig");
const world_weather = @import("../../world/weather.zig");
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

    pub fn live(self: Echo) bool {
        return self.left != 0;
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

    pub fn live(self: Strike) bool {
        return self.left != 0;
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
pub fn fork(scene: FightScene, zaps: *Zaps, jumps: u2) void {
    const from = scene.player.hands();
    const spec = scene.player.spec();
    const target = ahead(scene) orelse {
        const way = scene.player.dir.ahead();
        const feet = scene.player.feet_middle();
        const ground = @Vector(2, f32){
            feet[0] + way[0] * fizzle_px,
            feet[1] + way[1] * fizzle_px,
        };
        zaps.arc(scene, from, ground, false);
        scene.parts.burst(.zap, ground, 1, 6, 1.0, 1.2);
        scene.play_at(.fork_crackle, ground[0]);
        return;
    };
    const to = target.middle(scene.mobs);
    zaps.arc(scene, from, to, false);
    scene.play_at(.fork_crackle, to[0]);
    switch (target) {
        .mob => |i| {
            _ = hits.hit_mob(scene, i, .light, spec.damage, spec.poise, from, .bolt_hit);
            charge(scene, i, 1);
            jump(scene, zaps, i, jumps, spec.damage);
        },
        .dummy => {
            hits.hit_dummy(scene, if (to[0] < from[0]) -1 else 1, spec.damage, .light);
            scene.parts.burst(.zap, to, 1, 4, 1.0, 1.2);
        },
        .object => unreachable,
    }
}

// the nearest living mob in the fork's cone and reach, or the dummy when it stands nearer
fn ahead(scene: FightScene) ?hits.Target {
    const way = scene.player.dir.ahead();
    const feet = scene.player.feet_middle();
    var best: ?hits.Target = null;
    var best_px: f32 = fork_px;
    if (in_cone(feet, way, Dummy.feet(overworld.baked.dummy), best_px)) |distance| {
        best = .dummy;
        best_px = distance;
    }
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const distance = in_cone(feet, way, mobs.feet(i), best_px) orelse continue;
        best = .{ .mob = @intCast(i) };
        best_px = distance;
    }
    return best;
}

// px from `from` to `to` when it lies nearer than `reach` inside the fork's cone round `way`
fn in_cone(from: @Vector(2, f32), way: @Vector(2, f32), to: @Vector(2, f32), reach: f32) ?f32 {
    const offset = to - from;
    const distance = std.math.hypot(offset[0], offset[1]);
    if (distance > reach or distance < 1) return null;
    if (@reduce(.Add, offset * way) / distance < fork_cone) return null;
    return distance;
}

/// from mob `from` it jumps `jumps` times, each to the nearest charged mob in reach not yet
/// struck by it: an arc, the fork's damage, another charge stack
pub fn jump(scene: FightScene, zaps: *Zaps, from: usize, jumps: u2, damage: u16) void {
    const mobs = scene.mobs;
    var struck: Mobs.Set = .empty;
    struck.set(from);
    var at = from;
    for (0..jumps) |_| {
        const to = nearest_charged(scene, at, struck) orelse return;
        struck.set(to);
        const origin = mobs.middle(at);
        zaps.arc(scene, origin, mobs.middle(to), false);
        _ = hits.hit_mob(scene, to, .graze, damage, thunder.bolt_poise, origin, .charge_zap);
        charge(scene, to, 1);
        at = to;
    }
}

fn nearest_charged(scene: FightScene, from: usize, struck: Mobs.Set) ?usize {
    const Seen = struct { scene: FightScene, struck: Mobs.Set };
    const seen: Seen = .{ .scene = scene, .struck = struck };
    return scene.mobs.nearest(scene.mobs.middle(from), jump_px, seen, struct {
        fn passed(context: Seen, j: usize) bool {
            if (context.struck.isSet(j)) return true;
            return context.scene.statuses.stacks(Status.Carrier.mob(j), .charge) == 0;
        }
    }.passed);
}

/// `stacks` charge stacks on mob i (none on an immune one)
pub fn charge(scene: FightScene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = Status.max_for(scene.mobs.kind[i], .charge);
    const carrier = Status.Carrier.mob(i);
    for (0..stacks) |_| scene.statuses.add(carrier, .charge, Status.rules.get(.charge).ticks, most);
}

fn lerp(a: f32, b: f32, f: f32) f32 {
    return a + (b - a) * f;
}

/// the spot a strike of charge `f` lands on: further ahead of the feet the longer the hold
pub fn mark(player: *const Player, held: f32) @Vector(2, f32) {
    const way = player.dir.ahead();
    const feet = player.feet_middle();
    const distance = lerp(reach_least, reach_most, held);
    return .{ feet[0] + way[0] * distance, feet[1] + way[1] * distance };
}

/// a strike's width: by its charge, wider in rain, wider still in a storm
pub fn radius(weather: world_weather.State, held: f32) f32 {
    const wet = 1 + 0.5 * weather.rain() + 0.5 * weather.of(.storm);
    return lerp(radius_least, radius_most, held) * wet;
}

/// the heavy let go: the strike called on the mark the charge reached, a beat to come (four at
/// most: a fifth takes the first slot); `big` the charged one
pub fn call(self: *Thunder, scene: FightScene, big: bool) void {
    const spec = scene.player.spec();
    const held = self.held;
    const at = mark(scene.player, held);
    // all called: the first slot gives way
    const slot = self.strikes.take_free() orelse &self.strikes.items[0];
    slot.* = .{
        .at = at,
        .left = delay,
        .charge = held,
        .big = big,
        .damage = spec.damage,
        .poise = spec.poise,
    };
    self.held = 0;
    scene.play_at(.strike_call, at[0]);
}

/// each tick: the called strikes count down and land; the heavy held, its charge grows, the
/// mark crackles and the charge full snaps ready
pub fn step(self: *Thunder, scene: FightScene, zaps: *Zaps) void {
    self.flash_left -|= 1;
    // the echoes count first: one a strike queues this tick comes down at the earliest the next
    for (&self.echoes.items) |*pending| {
        if (pending.left == 0) continue;
        pending.left -= 1;
        if (pending.left == 0) self.echo(scene, zaps, pending.at);
    }
    for (&self.strikes.items) |*strike| {
        if (strike.left == 0) continue;
        strike.left -= 1;
        if (strike.left == 0) self.land(scene, zaps, strike.*);
    }
    self.marking(scene);
}

// lightning comes down on the spot: the column, a flash, the thunder, everything in reach hit
// and charged (two stacks from the charged strike)
fn land(self: *Thunder, scene: FightScene, zaps: *Zaps, strike: Strike) void {
    const burst_radius = radius(scene.weather, strike.charge);
    const big = strike.big;
    zaps.arc(scene, .{ strike.at[0], strike.at[1] - column_px }, strike.at, true);
    self.flash_at = strike.at;
    self.flash_left = flash_ticks;
    scene.parts.burst(.spark, strike.at, 1, 12, 1.8, 2.0);
    scene.parts.burst(.zap, strike.at, 2, 8, 1.4, 1.6);
    scene.parts.burst(.clod, strike.at, 1, 5, 1.2, 1.2);
    scene.play_at(.lightning_strike, strike.at[0]);
    const jolt: u8 = if (big) FxJuice.leap_shake_charged else FxJuice.leap_shake;
    scene.juice.shake = @max(scene.juice.shake, jolt);
    scene.juice.impact = hits.impact_ticks;
    const hold: u8 = if (big) freeze_big else freeze;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, hold);
    self.echoes_of(scene, strike);
    const standing = hits.burst_at(scene, strike.at, burst_radius, strike.damage, strike.poise);
    const stacks: u3 = if (big) 2 else 1;
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) charge(scene, i, stacks);
    }
}

// the strike's echoes queued: one from half a charge, two for the charged strike, each strayed a
// few px off the spot by a hash and coming a few ticks later
fn echoes_of(self: *Thunder, scene: FightScene, strike: Strike) void {
    const by_charge: usize = @intFromFloat(@round(strike.charge * echo_most));
    const count: usize = if (strike.big) echo_most else @min(by_charge, echo_most - 1);
    for (0..count) |placed| {
        const slot = self.echoes.take_free() orelse return;
        const hash = engine.Rng.hash(scene.tick, echo_salt +% @as(u32, @intCast(placed)));
        const dx = @as(f32, @floatFromInt(hash % (2 * echo_stray + 1))) - echo_stray;
        const dy = @as(f32, @floatFromInt((hash >> 8) % (echo_stray + 1))) - echo_stray / 2;
        slot.* = .{ .at = .{ strike.at[0] + dx, strike.at[1] + dy }, .left = echo_late[placed] };
    }
}

// an echo bolt comes down: its column, sparks, the flash again; no harm
fn echo(self: *Thunder, scene: FightScene, zaps: *Zaps, at: @Vector(2, f32)) void {
    zaps.arc(scene, .{ at[0], at[1] - column_px }, at, true);
    scene.parts.burst(.zap, at, 2, 5, 1.2, 1.4);
    self.flash_at = at;
    self.flash_left = flash_ticks;
}

// the charge a hold of `ticks` (from the heavy's start) has reached, 0 to 1
fn charge_of(ticks: u32) f32 {
    const wind = combat.spec(.thunder, .heavy).windup;
    if (ticks <= wind) return 0;
    const share = @as(f32, @floatFromInt(ticks - wind)) / (combat.charge_full - wind);
    return @min(share, 1);
}

fn marking(self: *Thunder, scene: FightScene) void {
    const player = scene.player;
    const charging = player.fighter() == .thunder and player.mode == .attack and
        player.move == .charge;
    if (!charging) return;
    self.held = charge_of(player.mode_ticks);
    const at = mark(scene.player, self.held);
    if (player.mode_ticks == combat.charge_full) {
        scene.parts.burst(.zap, at, 2, 8, 1.2, 1.4);
        scene.play_at(.thunder_ready, at[0]);
    } else if (player.mode_ticks % mark_every == 0) {
        scene.parts.burst(.zap, at, 1, 2, 0.5, 0.8);
    }
}

/// the ring the held heavy shows: where its strike would land and how wide (null: not charging)
pub fn marker(
    self: *const Thunder,
    player: *const Player,
    weather: world_weather.State,
) ?struct { at: @Vector(2, f32), radius: f32 } {
    const charging = player.fighter() == .thunder and player.mode == .attack and
        player.move == .charge;
    if (!charging) return null;
    const held = self.held;
    return .{ .at = mark(player, held), .radius = radius(weather, held) };
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const thunder = @import("../../fight/weapons/thunder.zig");

// the thunder scroll in hand, facing right, grazers at `dx` px right of the feet (and a second
// `gap` px beyond the first when gap > 0), mana full
fn scroll_with(dx: f32, gap: f32) Game {
    var game = Game.init_plain();
    const two = gap > 0;
    test_util.arena(&game, overworld.baked.mob_homes[0..2], &.{ .grazer, .grazer });
    game.mobs.n = if (two) 2 else 1;
    game.player.dir = .right;
    const feet = game.player.feet_middle();
    for (0..game.mobs.n) |i| {
        const mob_feet = game.mobs.feet(i);
        const target_x = feet[0] + dx + @as(f32, @floatFromInt(i)) * gap;
        game.mobs.pos[i][0] += target_x - mob_feet[0];
        game.mobs.pos[i][1] += feet[1] - mob_feet[1];
        game.mobs.hp[i] = 1000;
        test_util.still(&game, i);
    }
    game.player.weapon = .thunder;
    game.vitals.mana = @floatFromInt(game.skilltree.vessel);
    return game;
}

fn charge_of_mob(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(Status.Carrier.mob(i), .charge);
}

test "thunder: a fork leaps at once to the mob ahead, charges it, jumps on to a charged one" {
    var game = scroll_with(40, 40);
    charge(game.make_scene(), 1, 1);
    fork(game.make_scene(), &game.runs.zaps, 1);
    try t.expect(game.mobs.hp[0] < 1000 and charge_of_mob(&game, 0) >= 1);
    try t.expect(game.mobs.hp[1] < 1000);
    var lone = scroll_with(40, 40);
    fork(lone.make_scene(), &lone.runs.zaps, 1);
    try t.expectEqual(@as(u16, 1000), lone.mobs.hp[1]);
    var behind = scroll_with(-40, 0);
    fork(behind.make_scene(), &behind.runs.zaps, 1);
    try t.expectEqual(@as(u16, 1000), behind.mobs.hp[0]);
}

test "thunder: a fork with only the dummy ahead strikes it" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .thunder;
    test_util.feet_at(&game, Dummy.feet(overworld.baked.dummy) - @Vector(2, f32){ 40, 0 });
    game.player.dir = .right;
    fork(game.make_scene(), &game.runs.zaps, 1);
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
}

test "thunder: the charge pushes the mark out and widens it; the strike lands after its beat" {
    var game = scroll_with(reach_most, 0);
    try t.expect(mark(&game.player, 0)[0] < mark(&game.player, 1)[0]);
    try t.expect(radius(game.weather(), 0) < radius(game.weather(), 1));
    game.runs.thunder.held = 1;
    game.runs.thunder.call(game.make_scene(), true);
    for (0..delay - 1) |_| game.runs.thunder.step(game.make_scene(), &game.runs.zaps);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
    game.sounds = .empty;
    game.runs.thunder.step(game.make_scene(), &game.runs.zaps);
    try t.expect(game.mobs.hp[0] < 1000 and game.sounds.contains(.lightning_strike));
    try t.expectEqual(2, charge_of_mob(&game, 0));
    var tap = scroll_with(reach_most, 0);
    tap.runs.thunder.held = 0;
    tap.runs.thunder.call(tap.make_scene(), false);
    for (0..delay) |_| tap.runs.thunder.step(tap.make_scene(), &tap.runs.zaps);
    try t.expectEqual(@as(u16, 1000), tap.mobs.hp[0]);
}

test "thunder: the held heavy's charge is full, ready and charged on the one tick, charge_full" {
    var game = scroll_with(reach_most, 0);
    const hold = test_util.press(.heavy);
    game.step(hold);
    while (game.player.mode_ticks < combat.charge_full) {
        try t.expect(game.runs.thunder.held < 1 and !game.sounds.contains(.thunder_ready));
        game.step(hold);
    }
    try t.expectEqual(@as(f32, 1), game.runs.thunder.held);
    try t.expect(game.sounds.contains(.thunder_ready));
    game.step(.empty);
    try t.expectEqual(combat.Move.charged, game.player.move);
    var called = game.sounds.contains(.strike_call);
    for (0..80) |_| {
        game.step(.empty);
        called = called or game.sounds.contains(.strike_call);
    }
    try t.expect(called and game.mobs.hp[0] < 1000);
    try t.expectEqual(2, charge_of_mob(&game, 0));
}

test "thunder: the strike reaches wider in rain, wider still in a storm" {
    var game = scroll_with(reach_least, 0);
    game.weather_forced = .{ .kind = .clear, .strength = 1 };
    const dry = radius(game.weather(), 0);
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = radius(game.weather(), 0);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    const storm = radius(game.weather(), 0);
    try t.expect(dry < wet and wet < storm);
    try t.expectEqual(@as(f32, radius_least * 2), storm);
}

test "thunder: a full charge brings two echo bolts a little apart and later, a tap none" {
    var game = scroll_with(reach_most, 0);
    game.runs.thunder.held = 1;
    game.runs.thunder.call(game.make_scene(), true);
    for (0..delay) |_| game.runs.thunder.step(game.make_scene(), &game.runs.zaps);
    var queued: usize = 0;
    for (game.runs.thunder.echoes.items) |pending| if (pending.left != 0) {
        queued += 1;
        const spot = mark(&game.player, 1);
        try t.expect(@abs(pending.at[0] - spot[0]) <= echo_stray);
        try t.expect(@abs(pending.at[1] - spot[1]) <= echo_stray);
    };
    try t.expectEqual(echo_most, queued);
    const hp = game.mobs.hp[0];
    for (0..echo_late[1]) |_| game.runs.thunder.step(game.make_scene(), &game.runs.zaps);
    try t.expectEqual(hp, game.mobs.hp[0]);
    for (game.runs.thunder.echoes.items) |pending| try t.expectEqual(@as(u8, 0), pending.left);
    var tap = scroll_with(reach_most, 0);
    tap.runs.thunder.call(tap.make_scene(), false);
    for (0..delay) |_| tap.runs.thunder.step(tap.make_scene(), &tap.runs.zaps);
    for (tap.runs.thunder.echoes.items) |pending| try t.expectEqual(@as(u8, 0), pending.left);
}
