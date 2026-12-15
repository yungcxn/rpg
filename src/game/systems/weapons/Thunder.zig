//! A Billion Volt, the thunder scroll: instant forked lightning, a strike the charge reaches with

// kb/design/combat.txt magic round 3: a fork leaps from the hands to the nearest mob ahead at once
// and on to charged mobs near it; the held heavy pushes the mark out and widens it as the charge
// grows, lightning strikes it a beat after the release, wider in rain and wider still in a storm
const std = @import("std");
const engine_ease = @import("engine:ease.zig");
const FxJuice = @import("../../fx/Juice.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const Scene = @import("../Scene.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const fight_hits = @import("../fight/hits.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const Zaps = @import("Zaps.zig");
const Player = @import("../../Player.zig");
const world_weather = @import("../../world/weather.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const overworld = @import("../../overworld.zig");
const EngineRng = @import("engine:Rng.zig");
const fight_weapons_thunder = @import("../../fight/weapons/thunder.zig");

const echo_salt = 0x200;

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Thunder = @This();

pub const max = 4;
// a fork's reach from the hands and how wide ahead it looks (the cosine of its half angle)
const fork_px = 72;
const fork_cone = 0.55;
// with nobody ahead it crackles into the ground this far out
const fizzle_px = 40;
// the strike: how far ahead and how wide, from a tap to a full hold
// (`fight_combat.charge_full`, where the charged strike is ready)
pub const reach_least = 24;
pub const reach_most = 88;
pub const radius_least = 12;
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
pub const echo_most = 2;
pub const echo_stray = 6;
pub const echo_late = [_]u8{ 1, 3 };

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

strikes: @import("engine:data/Pool.zig").Pool(Strike, max) = .{},
echoes: @import("engine:data/Pool.zig").Pool(Echo, max * echo_most) = .{},
// the last strike's spot and the ticks its flash still lights
flash_at: @Vector(2, f32) = .{ 0, 0 },
flash_left: u8 = 0,
// the held heavy's charge so far, 0 to 1 (kept through the release for the call)
held: f32 = 0,
// the charged mobs' zaps and every arc drawn
zaps: Zaps = .{},

pub fn blade(_: *Thunder, _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *Thunder, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Thunder, _: Context, _: Blow) void {}
pub fn landed(_: *Thunder, _: Context, _: [4]f32) void {}
pub fn reset(_: *Thunder, _: Context) void {}

/// after the mobs moved: the charged ones zap
pub fn after_mobs(self: *Thunder, context: Context) void {
    self.zaps.step(context.scene);
}

/// a fork: lightning leaps from the hands to the nearest mob ahead in reach (or the dummy), then
/// jumps on to charged mobs near it (`jumps` times); with nobody ahead it crackles into the ground
pub fn fork(scene: Scene, zaps: *Zaps, jumps: u2) void {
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
            _ = fight_hits.hit_mob(scene, i, .light, spec.damage, spec.poise, from, .bolt_hit);
            charge(scene, i, 1);
            jump(scene, zaps, i, jumps, spec.damage);
        },
        .dummy => {
            fight_hits.hit_dummy(scene, if (to[0] < from[0]) -1 else 1, spec.damage, .light);
            scene.parts.burst(.zap, to, 1, 4, 1.0, 1.2);
        },
        .object => unreachable,
    }
}

// the nearest living mob in the fork's cone and reach, or the dummy when it stands nearer
fn ahead(scene: Scene) ?fight_hits.Target {
    const way = scene.player.dir.ahead();
    const feet = scene.player.feet_middle();
    var best: ?fight_hits.Target = null;
    var best_px: f32 = fork_px;
    if (in_cone(feet, way, EntitiesDummy.feet(overworld.baked.dummy), best_px)) |distance| {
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
pub fn jump(scene: Scene, zaps: *Zaps, from: usize, jumps: u2, damage: u16) void {
    const mobs = scene.mobs;
    var struck: EntitiesMobs.Set = .empty;
    struck.set(from);
    var at = from;
    for (0..jumps) |_| {
        const to = nearest_charged(scene, at, struck) orelse return;
        struck.set(to);
        const origin = mobs.middle(at);
        zaps.arc(scene, origin, mobs.middle(to), false);
        _ = fight_hits.hit_mob(
            scene,
            to,
            .graze,
            damage,
            fight_weapons_thunder.bolt_poise,
            origin,
            .charge_zap,
        );
        charge(scene, to, 1);
        at = to;
    }
}

fn nearest_charged(scene: Scene, from: usize, struck: EntitiesMobs.Set) ?usize {
    const Seen = struct { scene: Scene, struck: EntitiesMobs.Set };
    const seen: Seen = .{ .scene = scene, .struck = struck };
    return scene.mobs.nearest(scene.mobs.middle(from), jump_px, seen, struct {
        fn passed(context: Seen, j: usize) bool {
            if (context.struck.isSet(j)) return true;
            return context.scene.statuses.stacks(EntitiesStatus.Carrier.mob(j), .charge) == 0;
        }
    }.passed);
}

/// `stacks` charge stacks on mob i (none on an immune one)
pub fn charge(scene: Scene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = EntitiesStatus.max_for(scene.mobs.kind[i], .charge);
    const carrier = EntitiesStatus.Carrier.mob(i);
    for (0..stacks) |_| scene.statuses.add(
        carrier,
        .charge,
        EntitiesStatus.rules.get(.charge).ticks,
        most,
    );
}

/// the spot a strike of charge `f` lands on: further ahead of the feet the longer the hold
pub fn mark(player: *const Player, held: f32) @Vector(2, f32) {
    const way = player.dir.ahead();
    const feet = player.feet_middle();
    const distance = engine_ease.lerp(reach_least, reach_most, held);
    return .{ feet[0] + way[0] * distance, feet[1] + way[1] * distance };
}

/// a strike's width: by its charge, wider in rain, wider still in a storm
pub fn radius(weather: world_weather.State, held: f32) f32 {
    const wet = 1 + 0.5 * weather.rain() + 0.5 * weather.of(.storm);
    return engine_ease.lerp(radius_least, radius_most, held) * wet;
}

/// the heavy let go: the strike called on the mark the charge reached, a beat to come (four at
/// most: a fifth takes the first slot); `big` the charged one
pub fn call(self: *Thunder, scene: Scene, big: bool) void {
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
pub fn step(self: *Thunder, context: Context, _: ?[4]f32) void {
    const scene = context.scene;
    const zaps = &self.zaps;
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
fn land(self: *Thunder, scene: Scene, zaps: *Zaps, strike: Strike) void {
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
    scene.juice.impact = fight_hits.impact_ticks;
    const hold: u8 = if (big) freeze_big else freeze;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, hold);
    self.echoes_of(scene, strike);
    const standing = fight_hits.burst_at(
        scene,
        strike.at,
        burst_radius,
        strike.damage,
        strike.poise,
    );
    const stacks: u3 = if (big) 2 else 1;
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) charge(scene, i, stacks);
    }
}

// the strike's echoes queued: one from half a charge, two for the charged strike, each strayed a
// few px off the spot by a hash and coming a few ticks later
fn echoes_of(self: *Thunder, scene: Scene, strike: Strike) void {
    const by_charge: usize = @intFromFloat(@round(strike.charge * echo_most));
    const count: usize = if (strike.big) echo_most else @min(by_charge, echo_most - 1);
    for (0..count) |placed| {
        const slot = self.echoes.take_free() orelse return;
        const hash = EngineRng.hash(scene.tick, echo_salt +% @as(u32, @intCast(placed)));
        const dx = @as(f32, @floatFromInt(hash % (2 * echo_stray + 1))) - echo_stray;
        const dy = @as(f32, @floatFromInt((hash >> 8) % (echo_stray + 1))) - echo_stray / 2;
        slot.* = .{ .at = .{ strike.at[0] + dx, strike.at[1] + dy }, .left = echo_late[placed] };
    }
}

// an echo bolt comes down: its column, sparks, the flash again; no harm
fn echo(self: *Thunder, scene: Scene, zaps: *Zaps, at: @Vector(2, f32)) void {
    zaps.arc(scene, .{ at[0], at[1] - column_px }, at, true);
    scene.parts.burst(.zap, at, 2, 5, 1.2, 1.4);
    self.flash_at = at;
    self.flash_left = flash_ticks;
}

// the charge a hold of `ticks` (from the heavy's start) has reached, 0 to 1
fn charge_of(ticks: u32) f32 {
    const wind = fight_classes.spec(.thunder, .heavy).windup;
    if (ticks <= wind) return 0;
    const share = @as(f32, @floatFromInt(ticks - wind)) / (fight_combat.charge_full - wind);
    return @min(share, 1);
}

fn marking(self: *Thunder, scene: Scene) void {
    const player = scene.player;
    const charging = player.fighter() == .thunder and player.mode == .attack and
        player.move == .charge;
    if (!charging) return;
    self.held = charge_of(player.mode_ticks);
    const at = mark(scene.player, self.held);
    if (player.mode_ticks == fight_combat.charge_full) {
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
