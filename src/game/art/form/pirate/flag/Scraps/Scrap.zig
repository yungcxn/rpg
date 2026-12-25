//! one thing off the flag on its way: thrown, blown, called home, lying a while, gone

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const Scrap = @This();

pub const Kind = enum(u8) {
    thread,
    rag,
    // a glowing flake with a tail
    cinder,
    // a burning piece of the hem
    hem,
    // a lick of cold fire
    tongue,
    // torn grass, whole tufts of it
    blade,
    leaf,
    // a flake of the burnt skull
    ash,
    // earth, turf and embers: small lumps that fall, bounce once and lie
    clod,
    turf,
    ember,
};

pub const Path = enum(u8) {
    free,
    // carried along by a strong wind
    blown,
    // a dead man's rag, low and faster to its end
    home,
    // the skull's ash, one high arc
    ash,
};

/// where it is drawn: on the ground under all, behind who it comes from, before all
pub const Layer = enum(u8) { ground, behind, before };

/// where the cloth waits for what flies home: a place on it, the line his feet stand on
pub const Home = struct { place: [2]f64, ground: f64 };

pub const no_wind: [2]f64 = .{ 0, 0 };

/// a throw of small lumps from one place
pub const Throw = struct {
    count: u8,
    power: f64,
    // degrees on the field, 0 to the right, 90 towards us; how wide it spreads round that
    aim: f64 = 0,
    fan: f64 = 360,
    lift: f64,
    life: f64 = 22,
    rest: u8,
};

const lies_frames = 16;
const lump_gravity = 0.22;

kind: Kind,
path: Path = .free,
layer: Layer,
// strip frames; under 0 it waits
age: i16 = 0,
life: i16,
// frames it lies already
lain: u8 = 0,
rest: u8 = lies_frames,
// 0 to 96: its cut, its size, which way it curls
variant: u8 = 0,
phase: f32 = 0,
// the place on the field under it
at: [2]f32,
up: f32,
speed: [2]f32 = .{ 0, 0 },
rise: f32 = 0,
// off a free path: where it set out (its height last), the wind's way with it, its own wave
from: [3]f32 = .{ 0, 0, 0 },
drift: [2]f32 = .{ 0, 0 },
aside: [2]f32 = .{ 0, 0 },
wave: f32 = 0,

/// the lump `index` of a throw; its rolls are taken in this order
pub fn thrown(rolls: *number.Rolls, kind: Kind, at: [2]f64, how: Throw, index: usize) Scrap {
    const round = @as(f64, @floatFromInt(index)) / @as(f64, @floatFromInt(how.count)) - 0.5;
    const aim = std.math.degreesToRadians(how.aim + round * how.fan + rolls.between(-9, 9));
    const speed = how.power * rolls.between(0.45, 1.15);
    return .{
        .kind = kind,
        .layer = .before,
        .at = narrow(at),
        .up = @floatCast(@max(0, 1 + rolls.between(-2, 2))),
        .speed = narrow(.{ trig.cos(aim) * speed, trig.sin(aim) * speed * 0.55 }),
        .rise = @floatCast(how.lift * rolls.between(0.5, 1.6)),
        .life = @intFromFloat(number.half_even(how.life * rolls.between(0.6, 1.2))),
        .rest = how.rest,
        .phase = @floatCast(rolls.unit() * 6),
    };
}

pub fn narrow(place: [2]f64) [2]f32 {
    return .{ @floatCast(place[0]), @floatCast(place[1]) };
}

pub fn over(scrap: *const Scrap) bool {
    return scrap.age >= scrap.life;
}

/// 0 to 1 through its life
pub fn share(scrap: *const Scrap) f64 {
    return @as(f64, @floatFromInt(scrap.age)) / @as(f64, @floatFromInt(scrap.life));
}

pub fn now(scrap: *const Scrap) Layer {
    return if (scrap.lain > 0) .ground else scrap.layer;
}

pub fn step(scrap: *Scrap, home: Home, wind: [2]f64) void {
    scrap.age += 1;
    if (scrap.age < 0) return;
    switch (scrap.path) {
        .free => scrap.fall(wind),
        .blown => scrap.follow(scrap.blown_to()),
        .home => {
            if (scrap.age <= 1) scrap.speed[0] = if (home.place[0] > scrap.at[0]) 1 else -1;
            scrap.follow(scrap.home_to(home, number.power(1.7, scrap.share()), 3.1, 9));
        },
        .ash => {
            const quarter = @sqrt(@sqrt(scrap.share()));
            scrap.follow(scrap.home_to(home, scrap.share() * quarter, std.math.pi, 40));
        },
    }
}

fn fall(scrap: *Scrap, wind: [2]f64) void {
    switch (scrap.kind) {
        .clod, .turf, .ember => return scrap.tumble(),
        .thread, .rag => if (scrap.up <= 0 and scrap.age > 2) return scrap.lie(),
        .cinder, .hem, .tongue, .blade, .leaf, .ash => {},
    }
    const swings: f64 = switch (scrap.kind) {
        .thread, .rag, .cinder, .tongue => 0.5,
        .hem, .blade, .leaf, .ash, .clod, .turf, .ember => 0,
    };
    const turn = @as(f64, @floatFromInt(scrap.age)) * 0.21 + scrap.phase;
    scrap.at[0] += @floatCast(scrap.speed[0] + trig.cos(turn) * swings + wind[0]);
    scrap.at[1] += @floatCast(scrap.speed[1] + wind[1]);
    scrap.up = @max(0, scrap.up + scrap.rise);
    for (&scrap.speed) |*speed| speed.* *= 0.93;
    scrap.rise = switch (scrap.kind) {
        .thread => @max(-0.34, scrap.rise - 0.03),
        .rag => @max(-0.55, scrap.rise - 0.05),
        .hem => @max(-0.3, scrap.rise - 0.03),
        .tongue => scrap.rise * 0.96 + 0.035,
        .cinder => if (scrap.share() < 0.6) scrap.rise * 0.95 + 0.03 else scrap.rise - 0.04,
        .blade, .leaf, .ash, .clod, .turf, .ember => scrap.rise,
    };
}

fn lie(scrap: *Scrap) void {
    scrap.lain += 1;
    scrap.speed = .{ 0, 0 };
    scrap.life = @min(scrap.life, scrap.age - scrap.lain + scrap.rest);
}

fn tumble(scrap: *Scrap) void {
    if (scrap.lain > 0) return;
    for (&scrap.at, scrap.speed) |*at, speed| at.* += speed;
    scrap.up += scrap.rise;
    scrap.rise -= lump_gravity;
    if (scrap.up > 0) return;
    scrap.up = 0;
    if (scrap.rise < -1.2) {
        scrap.rise *= -0.35;
        for (&scrap.speed) |*speed| speed.* *= 0.6;
    } else {
        scrap.lain = 1;
        scrap.life = scrap.age + scrap.rest;
    }
}

fn follow(scrap: *Scrap, to: [3]f64) void {
    if (scrap.age > 1) {
        scrap.speed[0] = @floatCast(to[0] - scrap.at[0]);
        scrap.rise = @floatCast(to[2] - scrap.up - to[1] + scrap.at[1]);
    }
    scrap.at = narrow(to[0..2].*);
    scrap.up = @floatCast(@max(0, to[2]));
}

fn blown_to(scrap: *const Scrap) [3]f64 {
    const age: f64 = @floatFromInt(scrap.age);
    const gone = 1 - number.power(1.8, 1 - scrap.share());
    const out = @min(1, age / 6);
    return .{
        scrap.from[0] + scrap.drift[0] * gone + scrap.aside[0] * out,
        scrap.from[1] + scrap.drift[1] * gone + scrap.aside[1] * out,
        @max(1, scrap.from[2] + 2 * age / 5 + 2.5 * trig.sin(age * 0.6 + scrap.wave)),
    };
}

// `gone` of the way done, over it a hump of `high` that ends at `turn`
fn home_to(scrap: *const Scrap, home: Home, gone: f64, turn: f64, high: f64) [3]f64 {
    const hump = trig.sin(scrap.share() * turn);
    return .{
        number.mix(scrap.from[0], home.place[0], gone),
        number.mix(scrap.from[1], home.ground, gone),
        number.mix(scrap.from[2], home.ground - home.place[1], gone) + (high + scrap.wave) * hump,
    };
}
