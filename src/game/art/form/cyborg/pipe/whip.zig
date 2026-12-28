//! the glass as a whip: where it lands, the stab that breaks it, the ribbon and the coil

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const ease = @import("engine:ease.zig");
const pipe_glass = @import("glass.zig");
const pipe_gilding = @import("gilding.zig");

const float = cyborg_ink.float;
const since = cyborg_ink.since;

// how much shorter a way down or up the screen looks than one across it
pub const lying = 0.8;

/// from `at` so far ahead, so far aside and over it (px): the way he faces is `ahead`
pub fn placed(ahead: [2]f64, at: [2]f64, far: f64, aside: f64, high: f64) [2]f64 {
    if (ahead[1] == 0) return .{ at[0] + far * ahead[0], at[1] + aside - high };
    return .{ at[0] + aside, at[1] + far * lying * ahead[1] - high };
}

// glass where it lands: petals of it round the foe, drops thrown on
pub fn landed(s: anytype, at: [2]f64, age: usize, seed: usize) void {
    const hit = since(age, 2) orelse return;
    const leaves = pipe_gilding.leaves(s.level, 1);
    cyborg_ink.burst(s.layer, at, hit, seed, 12, leaves.colors);
    s.layer.lay(s.c, leaves.edge, s.ground + pipe_glass.below);
    // a stone only flies where glass bursts
    if (s.level < 3) pipe_gilding.spray(s, at, hit, seed + 5, .{ .n = 5 });
}

pub fn spike(s: anytype, age: usize) void {
    if (age < 4) {
        const end = placed(s.ahead, s.tip, 25, if (s.ahead[1] == 0) 1 else 0, 0);
        const tail = placed(s.ahead, s.tip, -34, 0, 0);
        cyborg_ink.bar(s.layer, s.tip, end, 6, 0.8, &.{ .snow, .sky, .blue });
        cyborg_ink.bar(s.layer, tail, s.tip, 0.8, 5, &.{ .snow, .sky });
        if (age > 1) pipe_glass.tear(s.layer, 0.16, age);
    } else {
        const stub = placed(s.ahead, s.tip, 8 - float(age), 0, 0);
        cyborg_ink.bar(s.layer, s.tip, stub, 5, 2, &.{ .snow, .sky });
    }
    s.layer.lay(s.c, .navy, s.ground + pipe_glass.below);
}

/// the leaves of the break stand before the foe, its coat springs off behind them
pub fn struck_open(s: anytype, at: [2]f64, age: usize, seed: usize) void {
    if (s.level > 1) pipe_gilding.spray(s, at, age, seed, .{
        .n = 5,
        .aim = if (s.level == 3) -58 else -80,
        .fan = 80,
        .speed = 6,
    });
    if (age > 4) return;
    const leaves = pipe_gilding.leaves(s.level, 0);
    cyborg_ink.burst(s.layer, at, age, seed, 11, leaves.colors);
    s.layer.lay(s.c, leaves.edge, s.ground + pipe_glass.below);
}

// a lash runs out hot, sets blue in the air, breaks link by link
pub fn lash_heat(age: usize) f64 {
    if (age < 4) return 1;
    return if (age < 7) 0.4 else 0;
}

// the pipe draws an upright ring before him: up, ahead, down, back
pub fn whirl_aim(phase: f64) f64 {
    return -12 - 27 * trig.cos(phase);
}

/// soft glass in the face: petals, and what the level throws
pub fn hot_burst(s: anytype, at: [2]f64, age: usize, seed: usize, size: f64) void {
    const leaves = pipe_gilding.leaves(s.level, 1);
    cyborg_ink.burst(s.layer, at, age, seed, size, leaves.colors);
    s.layer.lay(s.c, leaves.edge, s.ground + pipe_glass.below);
    pipe_gilding.spray(s, at, age, seed + 11, .{ .n = 7, .aim = -60, .fan = 80, .speed = 6 });
}

pub const Whirl = struct { age: usize, phase: f64, alone: bool };

/// ahead of the pipe's mouth, an upright round: seen from the side it is narrow, facing down or up
/// it stands open
pub fn ribbon_at(s: anytype, phase: f64, u: f64, alone: bool) [2]f64 {
    const tip: [2]f64 = s.tip;
    const turn = phase - u * @as(f64, if (alone) 5.6 else 11);
    const reach: f64 = if (alone) 28 else 34;
    const open = @as(f64, if (alone) 11 else 10) * @min(1, u * 2.2);
    const sways = (7 - 7 * trig.cos(phase)) * u;
    if (s.ahead[1] != 0) {
        const aside = trig.sin(turn) * open;
        return placed(s.ahead, tip, u * reach, aside, trig.cos(turn) * open * 0.7 + sways);
    }
    return .{
        tip[0] + u * reach + trig.sin(turn) * open * 0.45,
        @min(s.ground - 1, tip[1] - trig.cos(turn) * open - sways),
    };
}

// the whirled ribbon hangs on the pipe's mouth, every bit of it follows a little later
pub fn ribbon(s: anytype, whirl: Whirl) void {
    const age = float(whirl.age);
    const phase = whirl.phase;
    const long = ease.out(.cubic, @min(1, (age + 2) / 7));
    const winds: f64 = if (whirl.alone) 5.6 else 11;
    var end: [2]f64 = s.tip;
    for ([2]bool{ false, true }) |front| {
        var u: f64 = 0;
        while (u < long) : (u += 0.004) {
            const turn = phase - u * winds;
            const near = trig.sin(turn) > 0;
            const wide = 0.5 + 0.5 * u + 1.5 * u * u;
            const p = ribbon_at(s, phase, u, whirl.alone);
            end = p;
            if (near != front) continue;
            cyborg_ink.disc(s.layer, p[0], p[1], wide, if (near) .sand else .orange, 1);
            if (near) s.layer.put(p[0], p[1] - wide * 0.4, .snow);
        }
        // it gathers in a heavy drop
        if (front) {
            cyborg_ink.disc(s.layer, end[0], end[1] + 1, 2.9, .orange, 1);
            cyborg_ink.disc(s.layer, end[0] - 0.5, end[1] + 0.4, 1.8, .sand, 1);
            s.layer.put(end[0] - 1, end[1] - 1, .snow);
        }
        s.layer.lay(s.c, .red, s.ground + pipe_glass.below);
    }
    const falls = float(s.t % 6);
    const y = end[1] + 5 + 0.5 * falls * falls;
    if (age > 5 and y < s.ground) {
        s.layer.put(end[0] - 1, y - 1, .orange);
        s.layer.put(end[0] - 1, y, .sand);
        s.layer.put(end[0], y, .orange);
        s.layer.lay(s.c, .red, s.ground + pipe_glass.below);
    }
}

// on its way from over his head to where it lands
pub const Thrown = struct { from: [3][2]f64, part: f64 };
pub const Coil = struct { age: usize, heat: f64, gone: f64, lift: f64, thrown: Thrown };

pub fn coil(s: anytype, root: [2]f64, end: [2]f64, how: Coil) void {
    const ramp = pipe_glass.ramp_of(how.heat);
    const turn = float(@min(how.age, 9)) * 0.9;
    for ([2]bool{ false, true }) |front| {
        var u: f64 = how.gone;
        while (u < 1) : (u += 0.0016) {
            const a = u * 27 - turn;
            const near = trig.cos(a) > 0;
            if (near != front) continue;
            const p = coil_at_part(s, root, end, how, u, a);
            const x = p[0];
            const y = p[1];
            cyborg_ink.disc(s.layer, x, y, if (near) 1.7 else 1.2, ramp[if (near) 1 else 2], 1);
            if (near) s.layer.put(x, y - 0.7, ramp[0]);
        }
        if (!front) s.layer.lay(s.c, ramp[3], s.ground + 2);
    }
    // the threads wind along its near side
    for (pipe_gilding.threads(s.level, how.heat), 0..) |tone, k| {
        var u = how.gone;
        while (u < 1) : (u += 0.0016) {
            const a = u * 27 - turn;
            const wind = u * 150 + float(k) * std.math.pi;
            if (trig.cos(a) <= 0.1 or trig.cos(wind) < -0.2) continue;
            const p = coil_at_part(s, root, end, how, u, a);
            s.layer.put(p[0] + trig.sin(wind) * 0.9, p[1] + trig.sin(wind) * 0.5, tone);
        }
    }
    s.layer.lay(s.c, ramp[3], s.ground + 2);
}

fn coil_at_part(s: anytype, root: [2]f64, end: [2]f64, how: Coil, u: f64, a: f64) [2]f64 {
    const r = @min(12, 2 + 40 * u) * how.thrown.part;
    const from = how.thrown.from;
    const slope = how.lift * @min(1, u * 2.2);
    const on_line = root[1] + (end[1] - root[1]) * u;
    const goal: [2]f64 = if (s.ahead[1] == 0) .{
        root[0] + (end[0] - root[0]) * u + trig.cos(a) * 4,
        s.ground - 11 - slope + trig.sin(a) * r,
    } else .{ root[0] + trig.sin(a) * r, on_line - slope - trig.cos(a) * r * 0.55 };
    return cyborg_ink.mix(cyborg_ink.bend(root, from[1], from[2], u), goal, how.thrown.part);
}
