//! A Billion Volt, the thunder scroll: instant forked lightning, a strike the charge reaches with

// kb/design/combat.txt magic round 3: a fork leaps from the hands to the nearest mob ahead at once
// and on to charged mobs near it; the held heavy pushes the mark out and widens it as the charge
// grows, lightning strikes it a beat after the release, wider in rain and wider still in a storm
const engine_fixed = @import("engine:fixed.zig");
const FxJuice = @import("../../fx/Juice.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const Scene = @import("../Scene.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const fight_hit = @import("../fight/hit.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Zaps = @import("Zaps.zig");
const Player = @import("../../Player.zig");
const world_weather = @import("../../world/weather.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const overworld = @import("../../overworld.zig");
const EngineRng = @import("engine:Rng.zig");
const fight_weapon_thunder = @import("../../fight/weapon/thunder.zig");

const echo_salt = 0x200;

const Context = @import("Context.zig");

const Thunder = @This();

pub const max = 4;
// lengths in subpixels; fork_cone: the cosine of the fork's half angle
const fork_reach = engine_fixed.sub(72);
const fork_cone = 0.55;
// with nobody ahead the fork crackles into the ground this far out
const fizzle = engine_fixed.sub(40);
// the strike, from a tap to a full hold (`fight_combat.charge_full`), in px
pub const reach_least = 24;
pub const reach_most = 88;
pub const radius_least = 12;
const radius_most = 32;
// a hold's charge and a strike's: the share of a full hold, `full` the whole
pub const full: u16 = engine_fixed.one;
pub const delay = 18;
const jump_reach = engine_fixed.sub(56);
// how far over the ground the strike's column starts
const column = engine_fixed.from_px(.{ 0, 120 });
const flash_ticks = 5;
// ticks the screen holds as a strike lands (the user: "freeze the screen a bit")
pub const freeze = 8;
const freeze_charged = 12;
const mark_every = 5;

// echoes: harmless bolts a few px and ticks apart, none for a tap, two at a full charge
pub const echo_most = 2;
pub const echo_stray = engine_fixed.sub(6);
pub const echo_late = [_]u8{ 1, 3 };

pub const Echo = struct {
    at: engine_fixed.Vec = .{ 0, 0 },
    left: u8 = 0,

    pub fn live(self: Echo) bool {
        return self.left != 0;
    }
};

const Strike = struct {
    at: engine_fixed.Vec = .{ 0, 0 },
    left: u8 = 0,
    // 0 to `full`, sets its reach and width
    charge: u16 = 0,
    // the charged strike: the bigger jolt, hold, charge and echoes
    charged: bool = false,
    damage: u16 = 0,
    poise: u8 = 0,

    pub fn live(self: Strike) bool {
        return self.left != 0;
    }
};

strikes: @import("engine:data/Pool.zig").Pool(Strike, max) = .{},
echoes: @import("engine:data/Pool.zig").Pool(Echo, max * echo_most) = .{},
// flash_left: ticks the last strike's flash still lights
flash_at: engine_fixed.Vec = .{ 0, 0 },
flash_left: u8 = 0,
// the held heavy's charge so far, 0 to `full` (kept through the release for the call)
held: u16 = 0,
// also every arc drawn
zaps: Zaps = .{},

pub fn after_mobs(self: *Thunder, context: Context) void {
    self.zaps.step(context.scene);
}

/// to the nearest mob ahead in reach (or the dummy), then on to charged mobs near it; with
/// nobody ahead it crackles into the ground
pub fn fork(scene: Scene, zaps: *Zaps, jumps: u2) void {
    const from = scene.player.hands();
    const spec = scene.player.spec();
    const target = ahead(scene) orelse {
        const way = engine_fixed.from_px(scene.player.dir.way());
        const ground = scene.player.feet_middle() + engine_fixed.scale(way, fizzle);
        zaps.arc(scene, from, ground, false);
        scene.parts.burst(.zap, engine_fixed.to_float(ground), 1, 6, 1.0, 1.2);
        scene.play_at(.fork_crackle, ground[0]);
        return;
    };
    const to = target.middle(scene.mobs);
    zaps.arc(scene, from, to, false);
    scene.play_at(.fork_crackle, to[0]);
    switch (target) {
        .mob => |i| {
            _ = fight_hit.hit_mob(scene, i, .light, spec.damage, spec.poise, from, .bolt_hit);
            charge(scene, i, 1);
            jump(scene, zaps, i, jumps, spec.damage);
        },
        .dummy => {
            fight_hit.hit_dummy(scene, if (to[0] < from[0]) -1 else 1, spec.damage, .light);
            scene.parts.burst(.zap, engine_fixed.to_float(to), 1, 4, 1.0, 1.2);
        },
        .object => unreachable,
    }
}

// or the dummy when it stands nearer
fn ahead(scene: Scene) ?fight_hit.Target {
    const way = engine_fixed.from_px(scene.player.dir.way());
    const feet = scene.player.feet_middle();
    var best: ?fight_hit.Target = null;
    var best_reach = fork_reach;
    const dummy = EntityDummy.feet(overworld.baked.dummy);
    if (in_cone(feet, way, dummy, best_reach)) |distance| {
        best = .dummy;
        best_reach = distance;
    }
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        const distance = in_cone(feet, way, mobs.feet(i), best_reach) orelse continue;
        best = .{ .mob = @intCast(i) };
        best_reach = distance;
    }
    return best;
}

// subpixels from `from` to `to` when inside the cone and `reach`; `way` `one` long
fn in_cone(from: engine_fixed.Vec, way: engine_fixed.Vec, to: engine_fixed.Vec, reach: i32) ?i32 {
    const offset = to - from;
    const distance = engine_fixed.len(offset);
    if (distance > reach or distance < engine_fixed.one) return null;
    const along: f32 = @floatFromInt(engine_fixed.dot(offset, way));
    if (along / @as(f32, @floatFromInt(distance * engine_fixed.one)) < fork_cone) return null;
    return distance;
}

/// each jump to the nearest charged mob in reach not yet struck: an arc, damage, a charge stack
pub fn jump(scene: Scene, zaps: *Zaps, from: usize, jumps: u2, damage: u16) void {
    const mobs = scene.mobs;
    var struck: EntityMobs.Set = .empty;
    struck.set(from);
    var at = from;
    for (0..jumps) |_| {
        const to = nearest_charged(scene, at, struck) orelse return;
        struck.set(to);
        const origin = mobs.middle(at);
        zaps.arc(scene, origin, mobs.middle(to), false);
        _ = fight_hit.hit_mob(
            scene,
            to,
            .graze,
            damage,
            fight_weapon_thunder.bolt_poise,
            origin,
            .charge_zap,
        );
        charge(scene, to, 1);
        at = to;
    }
}

fn nearest_charged(scene: Scene, from: usize, struck: EntityMobs.Set) ?usize {
    const Seen = struct { scene: Scene, struck: EntityMobs.Set };
    const seen: Seen = .{ .scene = scene, .struck = struck };
    return scene.mobs.nearest(scene.mobs.middle(from), jump_reach, seen, struct {
        fn passed(context: Seen, j: usize) bool {
            if (context.struck.isSet(j)) return true;
            return context.scene.statuses.stacks(EntityStatus.Carrier.mob(j), .charge) == 0;
        }
    }.passed);
}

/// none on an immune mob
pub fn charge(scene: Scene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = EntityStatus.max_for(scene.mobs.kind[i], .charge);
    const carrier = EntityStatus.Carrier.mob(i);
    for (0..stacks) |_| scene.statuses.add(
        carrier,
        .charge,
        EntityStatus.rules.get(.charge).ticks,
        most,
    );
}

/// further ahead of the feet the longer the hold
pub fn mark(player: *const Player, held: u16) engine_fixed.Vec {
    const way = engine_fixed.from_px(player.dir.way());
    const distance = lerp_charge(reach_least, reach_most, held);
    return player.feet_middle() + engine_fixed.scale(way, distance);
}

/// in subpixels
pub fn radius(weather: world_weather.State, held: u16) i32 {
    const wet = 1 + 0.5 * weather.rain() + 0.5 * weather.of(.storm);
    const dry = engine_fixed.float_of(lerp_charge(radius_least, radius_most, held));
    return engine_fixed.from_float(dry * wet);
}

// least to most px by the charge, in subpixels
fn lerp_charge(comptime least: i32, comptime most: i32, held: u16) i32 {
    const gained = @divTrunc((most - least) * engine_fixed.one * @as(i32, held), full);
    return least * engine_fixed.one + gained;
}

/// the heavy let go: the strike lands on the mark a beat later
pub fn call(self: *Thunder, scene: Scene, charged: bool) void {
    const spec = scene.player.spec();
    const held = self.held;
    const at = mark(scene.player, held);
    const slot = self.strikes.take();
    slot.* = .{
        .at = at,
        .left = delay,
        .charge = held,
        .charged = charged,
        .damage = spec.damage,
        .poise = spec.poise,
    };
    self.held = 0;
    scene.play_at(.strike_call, at[0]);
}

pub fn step(self: *Thunder, context: Context, _: ?[4]i32) void {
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

// two charge stacks from the charged strike
fn land(self: *Thunder, scene: Scene, zaps: *Zaps, strike: Strike) void {
    const burst_radius = radius(scene.weather, strike.charge);
    const charged = strike.charged;
    const at = engine_fixed.to_float(strike.at);
    zaps.arc(scene, strike.at - column, strike.at, true);
    self.flash_at = strike.at;
    self.flash_left = flash_ticks;
    scene.parts.burst(.spark, at, 1, 12, 1.8, 2.0);
    scene.parts.burst(.zap, at, 2, 8, 1.4, 1.6);
    scene.parts.burst(.clod, at, 1, 5, 1.2, 1.2);
    scene.play_at(.lightning_strike, strike.at[0]);
    const jolt: u8 = if (charged) FxJuice.leap_shake_charged else FxJuice.leap_shake;
    scene.juice.shake = @max(scene.juice.shake, jolt);
    scene.juice.impact = fight_hit.impact_ticks;
    const hold: u8 = if (charged) freeze_charged else freeze;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, hold);
    self.echoes_of(scene, strike);
    const standing = fight_hit.burst_at(
        scene,
        strike.at,
        burst_radius,
        strike.damage,
        strike.poise,
        .clank,
    );
    const stacks: u3 = if (charged) 2 else 1;
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) charge(scene, i, stacks);
    }
}

// one from half a charge, two for the charged strike, strayed by a hash
fn echoes_of(self: *Thunder, scene: Scene, strike: Strike) void {
    const by_charge = (@as(usize, strike.charge) * echo_most + full / 2) / full;
    const count: usize = if (strike.charged) echo_most else @min(by_charge, echo_most - 1);
    for (0..count) |placed| {
        const slot = self.echoes.take_free() orelse return;
        const hash = EngineRng.hash(scene.tick, echo_salt +% @as(u32, @intCast(placed)));
        const stray: u32 = echo_stray;
        const dx = @as(i32, @intCast(hash % (2 * stray + 1))) - echo_stray;
        const dy = @as(i32, @intCast((hash >> 8) % (stray + 1))) - echo_stray / 2;
        slot.* = .{ .at = strike.at + engine_fixed.Vec{ dx, dy }, .left = echo_late[placed] };
    }
}

// no harm
fn echo(self: *Thunder, scene: Scene, zaps: *Zaps, spot: engine_fixed.Vec) void {
    const at = engine_fixed.to_float(spot);
    zaps.arc(scene, spot - column, spot, true);
    scene.parts.burst(.zap, at, 2, 5, 1.2, 1.4);
    self.flash_at = spot;
    self.flash_left = flash_ticks;
}

// 0 to 1, `ticks` from the heavy's start
fn charge_of(ticks: u32) u16 {
    const wind = fight_class.spec(.thunder, .heavy).windup;
    if (ticks <= wind) return 0;
    return @intCast(@min((ticks - wind) * full / (fight_combat.charge_full - wind), full));
}

fn marking(self: *Thunder, scene: Scene) void {
    const player = scene.player;
    const charging = player.fighter() == .thunder and player.mode == .attack and
        player.move == .charge;
    if (!charging) return;
    self.held = charge_of(player.mode_ticks);
    const spot = mark(scene.player, self.held);
    const at = engine_fixed.to_float(spot);
    if (player.mode_ticks == fight_combat.charge_full) {
        scene.parts.burst(.zap, at, 2, 8, 1.2, 1.4);
        scene.play_at(.thunder_ready, spot[0]);
    } else if (player.mode_ticks % mark_every == 0) {
        scene.parts.burst(.zap, at, 1, 2, 0.5, 0.8);
    }
}

/// where its strike would land and how wide; null: not charging
pub fn marker(
    self: *const Thunder,
    player: *const Player,
    weather: world_weather.State,
) ?struct { at: engine_fixed.Vec, radius: i32 } {
    const charging = player.fighter() == .thunder and player.mode == .attack and
        player.move == .charge;
    if (!charging) return null;
    const held = self.held;
    return .{ .at = mark(player, held), .radius = radius(weather, held) };
}
