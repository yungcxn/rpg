//! what flies off a blow of the ram, by stage: grass, bolts, hot shells, splinters, fire

const std = @import("std");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const punch_fist_of_light = @import("fist_of_light.zig");
const flame = @import("flame.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const Blow = struct { stage: usize, age: usize, seed: usize, last: bool, floor: f64 };

/// off the foe at `at`, the blow going right
pub fn off(pen: anytype, at: [2]f64, how: Blow) void {
    switch (how.stage) {
        0 => cyborg_ink.sparks(pen, at, how.age, how.seed, .{
            .n = if (how.last) 5 else 3,
            .aim = 215,
            .fan = 60,
            .speed = 3,
            .colors = &.{ .snow, .peach, .pink, .purple },
        }),
        1 => {
            blades(pen, at[0] + 4, how);
            if (how.last) flame.heel_dust(pen, at[0] + 30, how.floor, how.age, how.seed);
        },
        2 => {
            bolts(pen, at[0], how);
            if (how.last) cyborg_ink.clods(pen, .{ at[0] + 10, how.floor }, how.age, how.seed, .{
                .n = 4,
            });
        },
        3 => {
            embers(pen, at, how);
            if (how.last) cyborg_ink.clods(pen, .{ at[0] + 12, how.floor }, how.age, how.seed, .{
                .n = 6,
                .up = 2.8,
                .lean = 1.4,
                .grass = true,
            });
        },
        4 => splinters(pen, at, how),
        else => {
            fire(pen, at, how);
            if (how.last) cyborg_ink.clods(pen, .{ at[0] + 12, how.floor }, how.age, how.seed, .{
                .n = 9,
                .up = 3.6,
                .out = 2.2,
                .lean = 1.8,
                .grass = true,
                .rest = 9,
            });
        },
    }
}

// torn blades of grass, turning as they sail
fn blades(on: anytype, x: f64, how: Blow) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const life: f64 = if (how.last) 20 else 12;
    const age = float(how.age);
    if (age >= life) return;
    for (0..if (how.last) 13 else 5) |k| {
        const roll = cyborg_ink.noise(k + how.seed, 3);
        const up = 1.7 + 1.9 * cyborg_ink.noise(k * 5 + how.seed, 7);
        const side: f64 = if (k % 2 == 0) -8 else 14;
        const sail = 1 - kept(0.86, how.age);
        const px = x + side + 6 * roll + (0.8 + 4 * roll) * 7 * sail;
        const py = how.floor - cyborg_ink.toss(age, up, 0.2 + 0.05 * roll);
        const turn = float((how.age / 2 + k) % 4) * 45 + 20;
        const a = cyborg_ink.polar(.{ px, py }, turn, 2.4);
        const b = cyborg_ink.polar(.{ px, py }, turn + 180, 2);
        cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &.{if (k % 3 == 0) .sand else .lime});
        pen.put(b[0], b[1], .navy);
    }
}

/// a bolt from a to b, broken at every step
pub fn bolt(pen: anytype, a: [2]f64, b: [2]f64, seed: usize, wide: f64, colors: [2]Color) void {
    const steps = 5;
    const long = @max(1, trig.hypot(b[0] - a[0], b[1] - a[1]));
    const over = [2]f64{ -(b[1] - a[1]) / long, (b[0] - a[0]) / long };
    for ([_]Color{ colors[0], colors[1] }, 0..) |color, coat| {
        var p = a;
        for (1..steps + 1) |i| {
            const swing = if (i == steps) 0 else (cyborg_ink.noise(i, seed) - 0.5) * 2 * wide;
            const q = add(cyborg_ink.mix(a, b, float(i) / steps), scale(over, swing));
            if (coat == 0) cyborg_ink.line(pen, p[0], p[1] + 1, q[0], q[1] + 1, &.{color}) else {
                cyborg_ink.line(pen, p[0], p[1], q[0], q[1], &.{color});
            }
            p = q;
        }
    }
}

// they run off along the grass and leave a scorched fork
fn bolts(pen: anytype, x: f64, how: Blow) void {
    const life: usize = if (how.last) 14 else 6;
    if (how.age >= life) return;
    const run = ease.out(.cubic, @min(1, float(how.age + 1) / 6));
    const gone = @max(0, float(how.age) / float(life) - 0.4) * 1.6;
    for (0..if (how.last) 4 else 2) |k| {
        const out = (if (k % 2 == 0) @as(f64, 1) else -0.6) *
            (if (how.last) 26 + 6 * float(k) else 15);
        const y = how.floor + 3 - 3 * float(k % 3);
        const from = [2]f64{ x + 8 + out * gone, how.floor - 2 };
        const to = [2]f64{ x + 8 + out * run, y };
        if (@abs(to[0] - from[0]) < 3) continue;
        bolt(pen, from, to, how.seed + how.age / 2 + k * 7, 3.5, .{
            .blue,
            if (how.age % 4 < 2) .snow else .sky,
        });
    }
}

fn embers(pen: anytype, at: [2]f64, how: Blow) void {
    const life: usize = if (how.last) 24 else 13;
    if (how.age >= life) return;
    const u = float(how.age) / float(life);
    for (0..if (how.last) 9 else 4) |k| {
        const roll = cyborg_ink.noise(k * 3 + how.seed, 5);
        if (roll + 0.35 < u) continue;
        const out = 26 * (roll - 0.2) * ease.out(.cubic, u);
        const rise = (10 + 22 * cyborg_ink.noise(k + how.seed, 9)) * ease.out(.cubic, u * 0.8);
        const x = at[0] + 6 + out + 1.5 * trig.sin(float(how.age) * 0.5 + float(k) * 2);
        const y = at[1] + 2 - rise;
        const heat: usize = @min(3, @as(usize, @intFromFloat(u * 5)));
        const tones = [_]Color{ .sand, .orange, .red, .wine };
        pen.put(x, y, tones[heat]);
        pen.put(x, y + 1, tones[@min(3, heat + 1)]);
        if (u < 0.5) pen.put(x + 1, y + 1, tones[@min(3, heat + 1)]);
    }
}

/// a spent shell thrown out of the open sleeve: turns, bounces, lies smoking
pub fn shell(pen: anytype, at: [2]f64, floor: f64, age: usize, seed: usize) void {
    if (age > 26) return;
    const now = float(age);
    const roll = cyborg_ink.noise(seed, 4);
    const up = 2.8 + roll;
    const fall = 0.42;
    const high = floor - at[1];
    const land = (up + @sqrt(up * up + 2 * fall * high)) / fall;
    const x = at[0] - (1.1 + roll * 0.7) * @min(now, land * 1.4);
    var y = at[1] - up * now + fall * now * now / 2;
    if (now > land) {
        const hop = now - land;
        y = floor + 1 - cyborg_ink.toss(hop, 1.1, fall);
    }
    const lies = now > land * 1.35;
    const turn = if (lies) 0 else float(age % 8) * 45;
    const a = cyborg_ink.polar(.{ x, @min(y, floor + 1) }, turn, 2.3);
    const b = cyborg_ink.polar(.{ x, @min(y, floor + 1) }, turn + 180, 2.3);
    cyborg_ink.line(pen, a[0], a[1] + 1, b[0], b[1] + 1, &.{.wine});
    const tones: [2]Color = if (age < 9) .{ .snow, .orange } else .{ .sand, .rust };
    cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &tones);
}

// glass thin splinters: out at once, hang turning in the air, then drop
fn splinters(pen: anytype, at: [2]f64, how: Blow) void {
    const life: f64 = if (how.last) 24 else 12;
    const age = float(how.age);
    if (age >= life) return;
    for (0..if (how.last) 9 else 4) |k| {
        const roll = cyborg_ink.noise(k * 3 + how.seed, 5);
        const aim = -160 + 150 * float(k) / float(if (how.last) @as(usize, 8) else 3);
        const far = (if (how.last) @as(f64, 14) else 9) + 12 * roll;
        const p = cyborg_ink.polar(at, aim, far * (1 - kept(0.66, how.age + 1)));
        const drop = @max(0, age - life * 0.45);
        const y = p[1] + 0.22 * drop * drop;
        if (y > how.floor + 1) continue;
        const long: f64 = if (age < life * 0.75) 5 + 3 * roll else 3;
        // edge on every third step: it glints
        const turn = aim + age * (9 + 8 * roll);
        const thin = (how.age / 2 + k) % 3 == 0;
        flame.tongue(pen, cyborg_ink.polar(.{ p[0] + 5, y }, turn + 180, long / 2), turn, .{
            .long = long,
            .wide = if (thin) 1.6 else 3,
            .root = 1,
            .white = if (thin) 1 else 0.35,
            .ramp = &.{ .navy, .purple, .sky, .snow },
        });
    }
}

// lumps of fire that drag their flame, and black smoke behind
fn fire(pen: anytype, at: [2]f64, how: Blow) void {
    const life: f64 = if (how.last) 18 else 10;
    const age = float(how.age);
    const ticks: i32 = @intCast(how.age);
    if (age >= life) return;
    const ramp = punch_fist_of_light.ramps[4];
    for (0..if (how.last) 7 else 3) |k| {
        const roll = cyborg_ink.noise(k * 7 + how.seed, 5);
        const aim = -150 + 125 * float(k) / float(if (how.last) @as(usize, 6) else 2);
        const speed = (if (how.last) @as(f64, 3.4) else 2.4) + 1.4 * roll;
        const p = flown(at, aim, speed, ticks);
        const before = flown(at, aim, speed, ticks - 1);
        if (p[1] > how.floor) continue;
        const back = std.math.radiansToDegrees(trig.atan2(before[1] - p[1], before[0] - p[0]));
        const left = 1 - age / life;
        flame.tongue(pen, p, back, .{
            .long = 4 + 6 * left,
            .wide = 1.6 + 2.4 * left,
            .white = 0.4 * left,
            .ramp = ramp,
        });
    }
}

fn flown(at: [2]f64, aim: f64, speed: f64, age: i32) [2]f64 {
    const now = float(age);
    const p = cyborg_ink.polar(at, aim, speed * 4.5 * (1 - kept(0.8, age + 1)));
    return .{ p[0] + 4, p[1] + 0.13 * now * now };
}

fn add(a: [2]f64, b: [2]f64) [2]f64 {
    return .{ a[0] + b[0], a[1] + b[1] };
}

fn scale(a: [2]f64, by: f64) [2]f64 {
    return .{ a[0] * by, a[1] * by };
}

// what of a speed is left after so many frames, `share` of it kept a frame
fn kept(share: f64, frames: anytype) f64 {
    var left: f64 = 1;
    for (0..@intCast(frames)) |_| left *= share;
    return left;
}
