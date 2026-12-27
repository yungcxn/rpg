//! what the gun has shot: a fan of grape, a whirling chain, the ball; how each flies and ends

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const fight_form_pirate_gun = @import("../../../fight/form/pirate/gun.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const world_grid = @import("../../../world/grid.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("Zone.zig");
const struck_foe = @import("../../../art/form/pirate/gun/struck_foe.zig");

const Salvo = @This();
const Load = fight_form_pirate_gun.Load;

const shards = 7;
/// one volley: a fan, a chain, a ball
const most = shards + 2;

pub const Shot = struct {
    live: bool = false,
    load: Load = .ball,
    gain: u2 = 0,
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    way: [2]f32 = .{ 1, 0 },
    /// px a tick across its way: the fan opens
    drift: f32 = 0,
    pace: f32 = 0,
    /// px it still flies
    left: f32 = 0,
    age: u32 = 0,
    seed: u32 = 0,
    met: Mobs.Set = .empty,
    // a rock is a wall to it: it ends there and rings none it passes
    struck: Gun.Struck = .{ .rock = true },
};

list: [most]Shot = @splat(.{}),

/// how it flies, whom it meets round itself, how it throws them
const Flight = struct {
    pace: f32,
    far: f32,
    far_braced: f32,
    wide: f32,
    deep: f32,
    px: f32,
    up: f32,
    ticks: u16,
    poise: u8,
};
const flights = std.EnumArray(Load, Flight).init(.{
    .ball = .{
        .pace = 5,
        .far = 100,
        .far_braced = 190,
        .wide = 8,
        .deep = 9,
        .px = 48,
        .up = 18,
        .ticks = 32,
        .poise = 5,
    },
    .chain = .{
        .pace = 3.25,
        .far = 75,
        .far_braced = 142,
        .wide = 13,
        .deep = 15,
        .px = 18,
        .up = 15,
        .ticks = 34,
        .poise = 4,
    },
    .grape = .{
        .pace = 4.5,
        .far = 52,
        .far_braced = 74,
        .wide = 6,
        .deep = 6,
        .px = 10,
        .up = 4,
        .ticks = 20,
        .poise = 1,
    },
});
const chain_up = 5;
// px a tick the fan opens a shard further out, dug in it stays closer
const fans = 0.375;
const fans_braced = 0.25;

/// strip frames a chain flies if nothing stops it
pub fn chain_frames(braced: bool) u16 {
    const flight = comptime flights.get(.chain);
    const free = comptime frames_over(flight.far, flight.pace);
    const dug_in = comptime frames_over(flight.far_braced, flight.pace);
    return if (braced) dug_in else free;
}

fn frames_over(comptime far: f32, comptime pace: f32) u16 {
    return @intFromFloat(@ceil(far / (2 * pace)));
}

pub const Aim = struct { at: [2]f32, up: f32, way: [2]f32, gain: u2, braced: bool, seed: u32 };

pub fn fire(shots: *Salvo, load: Load, aim: Aim) void {
    const flight = flights.getPtrConst(load);
    const far = if (aim.braced) flight.far_braced else flight.far;
    var one: Shot = .{
        .live = true,
        .load = load,
        .gain = aim.gain,
        .at = aim.at,
        .up = if (load == .chain) chain_up else aim.up,
        .way = aim.way,
        .pace = flight.pace,
        .left = far,
        .seed = aim.seed,
    };
    if (load != .grape) return shots.add(one);
    const opens: f32 = if (aim.braced) fans_braced else fans;
    for (0..shards) |nth| {
        const place = @as(f32, @floatFromInt(nth)) - shards / 2;
        const roll = Rng.hash(aim.seed, @intCast(nth));
        one.seed = roll;
        one.drift = place * opens;
        // the outer ones start further back and fall sooner
        const back = @abs(place);
        one.at = .{
            aim.at[0] + aim.way[0] * (2 - 2 * back),
            aim.at[1] + aim.way[1] * (2 - 2 * back),
        };
        one.pace = flight.pace - back / 4;
        one.left = far - back * 4 + @as(f32, @floatFromInt(roll & 7));
        shots.add(one);
    }
}

fn add(shots: *Salvo, one: Shot) void {
    var slot = &shots.list[0];
    for (&shots.list) |*shot| {
        if (!shot.live) {
            slot = shot;
            break;
        }
        if (shot.age > slot.age) slot = shot;
    }
    slot.* = one;
}

pub fn clear(shots: *Salvo) void {
    for (&shots.list) |*shot| shot.live = false;
}

pub fn step(shots: *Salvo, gun: *Gun, context: Context) void {
    for (&shots.list) |*shot| {
        if (!shot.live) continue;
        shot.age += 1;
        shot.at[0] += shot.way[0] * shot.pace - shot.way[1] * shot.drift;
        shot.at[1] += shot.way[1] * shot.pace + shot.way[0] * shot.drift;
        shot.left -= shot.pace;
        const flight = flights.getPtrConst(shot.load);
        meets(shot, gun, context, .round(.{ 0, 0 }, flight.wide, flight.deep));
        if (shot.live and walled(context.scene.solid, shot.at)) gun.breaks(context.scene, shot);
        if (shot.live and shot.left <= 0) gun.falls(context.scene, shot);
        shot.live = shot.live and shot.left > 0;
    }
}

fn walled(solid: *const world_grid.Tiles.Solid, at: [2]f32) bool {
    const x: i32 = @intFromFloat(at[0]);
    const y: i32 = @intFromFloat(at[1]);
    return world_grid.Tiles.first_solid_in(solid, .{ x - 2, y - 2, 4, 3 }) != null;
}

/// where a shot out of `mouth` begins: past a wall he stands at, on his side of it
pub fn open_to(solid: *const world_grid.Tiles.Solid, feet: [2]f32, mouth: [2]f32) [2]f32 {
    const steps = 8;
    const way = [2]f32{ mouth[0] - feet[0], mouth[1] - feet[1] };
    var at = feet;
    for (1..steps) |nth| {
        const share = @as(f32, @floatFromInt(nth)) * (1.0 / @as(f32, steps));
        const next = [2]f32{ feet[0] + way[0] * share, feet[1] + way[1] * share };
        if (walled(solid, next)) return at;
        at = next;
    }
    return if (walled(solid, mouth)) at else mouth;
}

/// each foe in `zone` round it once; a big one stops all but the chain
pub fn meets(shot: *Shot, gun: *Gun, context: Context, zone: Zone) void {
    const mobs = context.scene.mobs;
    const flight = flights.getPtrConst(shot.load);
    const hurts = switch (shot.load) {
        .ball => fight_form_pirate_gun.harm.ball,
        .chain => fight_form_pirate_gun.harm.chain,
        .grape => fight_form_pirate_gun.harm.grape,
    }[shot.gain];
    for (0..mobs.n) |i| {
        if (shot.met.isSet(i) or !mobs.alive(i) or mobs.aloft(i)) continue;
        const feet = fixed.px_float(mobs.feet(i));
        const off = [2]f32{ feet[0] - shot.at[0], feet[1] - shot.at[1] };
        if (!zone.meets(off, Zone.stout(mobs, i))) continue;
        shot.met.set(i);
        const small = foe.light(mobs, i);
        const went_in = gun.hits(context, i, .{
            .harm = hurts,
            .poise = flight.poise,
            .weight = .flown,
            .way = shot.way,
            .px = flight.px,
            .up = flight.up,
            .ticks = flight.ticks,
            .lies = if (shot.load == .grape) null else 12,
            .size = if (shot.load == .grape) struck_foe.grape_size else 1,
            // the chain's iron is the same at each level
            .looks = if (shot.load == .chain) 1 else null,
        }, shot.at);
        if (went_in) gun.din.strikes(context.scene, shot.load, shot.gain, shot.at);
        if (small or shot.load == .chain) continue;
        shot.live = false;
        return;
    }
    Gun.cuts(context.scene, zone.box(shot.at), hurts, &shot.struck);
}
