//! what the buster's drawings are made of: bolts, rings in space, slivers, clods, broken brass

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
const tau = std.math.tau;

pub const violet = [_]Color{ .snow, .peach, .pink, .purple };
pub const earth = [_]Color{ .sand, .rust, .wine };
pub const steam = [_]Color{ .snow, .sky, .blue };

/// -1..1
pub fn jitter(a: usize, b: usize) f64 {
    return noise(a, b) * 2 - 1;
}

/// a jagged bolt: a thin core, its skin beside it, a twig now and then
pub fn bolt(
    pen: anytype,
    a: [2]f64,
    b: [2]f64,
    seed: usize,
    jag: f64,
    colors: []const Color,
) void {
    const far = trig.hypot(b[0] - a[0], b[1] - a[1]);
    if (far < 1) return;
    const n: usize = @max(2, @as(usize, @intFromFloat(far / 4.5)));
    const across = [2]f64{ -(b[1] - a[1]) / far, (b[0] - a[0]) / far };
    var points: [24][2]f64 = undefined;
    const count = @min(n, points.len - 1);
    for (0..count + 1) |i| {
        const u = float(i) / float(count);
        const off = if (i == 0 or i == count) 0 else jitter(i * 7 + 3, seed) * jag;
        const on = cyborg_ink.mix(a, b, u);
        points[i] = .{ on[0] + across[0] * off, on[1] + across[1] * off };
    }
    if (colors.len > 1) for (1..count + 1) |i| {
        const skin = colors[1];
        between(pen, points[i - 1], points[i], &.{ skin, skin });
        if (far > 14 and noise(i, seed + 5) > 0.72) {
            const side = jitter(seed, i);
            const x = points[i][0] + (b[0] - a[0]) / far * 4 + across[0] * side * 6;
            const y = points[i][1] + (b[1] - a[1]) / far * 4 + across[1] * side * 6;
            between(pen, points[i], .{ x, y }, &.{skin});
        }
    };
    for (1..count + 1) |i| between(pen, points[i - 1], points[i], colors[0..1]);
}

fn between(pen: anytype, a: [2]f64, b: [2]f64, colors: []const Color) void {
    cyborg_ink.line(pen, a[0], a[1], b[0], b[1], colors);
}

pub const Ring = struct {
    r: f64,
    turn: f64,
    tilt: f64,
    thick: usize = 1,
    lit: [2]Color = .{ .snow, .sand },
    dark: [2]Color = .{ .rust, .wine },
};

pub const Side = enum { back, front };

/// a ring turning in space, one half of it at a time so the core stays between them
pub fn ring(pen: anytype, at: [2]f64, how: Ring, side: Side) void {
    const steps: usize = @intFromFloat(how.r * 14);
    const turned = [2]f64{ trig.cos(how.turn), trig.sin(how.turn) };
    const tilted = [2]f64{ trig.cos(how.tilt), trig.sin(how.tilt) };
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const cos = trig.cos(a);
        const sin = trig.sin(a);
        const px = cos * turned[0] - sin * turned[1] * tilted[1];
        const py = sin * tilted[0];
        const depth = cos * turned[1] + sin * turned[0] * tilted[1];
        if ((depth >= 0) != (side == .front)) continue;
        for (0..how.thick) |k| {
            const r = how.r - float(k);
            const lit = if (py - px * 0.5 < -0.1 and k == 0) how.lit[0] else how.lit[1];
            const dark = if (k == 0) how.dark[1] else how.dark[0];
            pen.put(at[0] + px * r, at[1] + (py * 0.94 + depth * 0.34) * r, switch (side) {
                .front => lit,
                .back => dark,
            });
        }
    }
}

pub const Fall = struct { at: [2]f64, lies: bool };

const drag = 0.9;
// a flung thing's share of its way left after whole frames, and after 1.8 frames less
const left_after = blk: {
    @setEvalBranchQuota(20_000);
    var out: [64]f64 = undefined;
    for (&out, 0..) |*left, age| left.* = std.math.pow(f64, drag, @floatFromInt(age));
    break :blk out;
};
pub const tail_frames = 1.8;
const tail_share = std.math.pow(f64, drag, -tail_frames);

/// thrown and falling, slowed by the air, still once it lies on `floor`
pub fn flung(from: [2]f64, angle: f64, speed: f64, pull: f64, age: usize, floor: f64) Fall {
    return fallen(from, angle, speed, pull, float(age), left_after[@min(age, 63)], floor);
}

/// where its tail is: where it was `tail_frames` before
pub fn trailed(from: [2]f64, angle: f64, speed: f64, pull: f64, age: usize, floor: f64) Fall {
    const left = left_after[@min(age, 63)] * tail_share;
    return fallen(from, angle, speed, pull, float(age) - tail_frames, left, floor);
}

fn fallen(
    from: [2]f64,
    angle: f64,
    speed: f64,
    pull: f64,
    age: f64,
    left: f64,
    floor: f64,
) Fall {
    const far = speed * (1 - left) / (1 - drag);
    const y = from[1] + trig.sin(angle) * far + pull * age * age / 2;
    return .{ .at = .{ from[0] + trig.cos(angle) * far, @min(y, floor) }, .lies = y >= floor };
}

/// a round cloud lit from above; it lives whole, then holes open in it
pub fn puff(
    pen: anytype,
    at: [2]f64,
    r: f64,
    spent: f64,
    colors: [3]Color,
    floor: f64,
) void {
    if (spent >= 1 or r < 0.6) return;
    var dy = -@ceil(r);
    while (dy <= r) : (dy += 1) {
        var dx = -@ceil(r);
        while (dx <= r) : (dx += 1) {
            const lumps = 0.8 * trig.sin(trig.atan2(dy, dx) * 3 + at[0]);
            const d = trig.hypot(dx, dy);
            if (d > r + lumps * 0.6 or at[1] + dy > floor + 1) continue;
            const gx: usize = @intFromFloat(@abs(@trunc((at[0] + dx) / 2)) + 1);
            const gy: usize = @intFromFloat(@abs(@trunc((at[1] + dy) / 2)) + 1);
            if (spent > 0.55 and noise(gx, gy + 31) < (spent - 0.55) * 2.3) continue;
            const light = (dy + dx * 0.4) / r;
            const mid: Color = if (light < 0.35) colors[1] else colors[2];
            pen.put(at[0] + dx, at[1] + dy, if (light < -0.4) colors[0] else mid);
        }
    }
}

/// a lump of earth turning over, grass still on it
pub fn clod(on: anytype, at: [2]f64, turn: usize, big: bool) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const x = @round(at[0]);
    const y = @round(at[1]);
    const r: f64 = if (big) 2 else 1;
    cyborg_ink.disc(pen, x, y, r, .wine, 1);
    const top = ([4][2]f64{ .{ 0, -1 }, .{ 1, 0 }, .{ 0, 1 }, .{ -1, 0 } })[turn % 4];
    cyborg_ink.disc(pen, x + top[0] * 0.5, y + top[1] * 0.5, r - 0.9, .rust, 1);
    pen.put(x + top[0] * r, y + top[1] * r, .lime);
    if (big) pen.put(x + top[0] * r + top[1], y + top[1] * r + top[0], .lime);
}

/// a sliver along `angle`
pub fn sliver(pen: anytype, at: [2]f64, angle: f64, long: f64, colors: []const Color) void {
    const dx = trig.cos(angle) * long / 2;
    const dy = trig.sin(angle) * long / 2;
    cyborg_ink.line(pen, at[0] - dx, at[1] - dy, at[0] + dx, at[1] + dy, colors);
}

pub const Clods = struct { count: usize, speed: f64, seed: usize, floor: f64 };

pub fn clods(pen: anytype, from: [2]f64, age: usize, how: Clods) void {
    if (age > 40) return;
    for (0..how.count) |k| {
        const angle = -std.math.pi / 2.0 + jitter(k, how.seed) * 1.1;
        const speed = how.speed * (0.5 + noise(how.seed, k));
        const go = flung(from, angle, speed, 0.24, age, how.floor);
        if (go.lies and age > 24 + k % 9) continue;
        clod(pen, go.at, if (go.lies) k else k + age / 3, k % 3 == 0 and !go.lies);
    }
}

/// lightning running over a struck body
pub fn crackle(pen: anytype, at: [2]f64, age: usize, count: usize, colors: []const Color) void {
    const beat = age / 2;
    for (0..count) |k| {
        const a = noise(k, beat) * tau;
        const b = a + 1 + noise(beat, k) * 1.4;
        const from = [2]f64{ at[0] + trig.cos(a) * 11, at[1] + trig.sin(a) * 8 };
        const to = [2]f64{ at[0] + trig.cos(b) * 11, at[1] + trig.sin(b) * 8 };
        bolt(pen, from, to, beat * 5 + k, 2.4, colors);
    }
}

/// a part of a broken ring, bent, three px thick: no light is left in it
pub fn shell(on: anytype, at: [2]f64, turn: f64, r: f64, colors: [3]Color) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const steps = 14;
    const mid = [2]f64{ at[0] - trig.cos(turn) * r, at[1] - trig.sin(turn) * r };
    for (0..steps) |s| {
        const u = float(s) / (steps - 1) - 0.5;
        const a = turn + u * 1.25;
        const cos = trig.cos(a);
        const sin = trig.sin(a);
        const x = mid[0] + cos * r;
        const y = mid[1] + sin * r;
        pen.put(x + cos, y + sin, if (u < 0.1) colors[0] else colors[1]);
        if (@abs(u) < 0.42) pen.put(x, y, colors[1]);
        pen.put(x - cos, y - sin, colors[2]);
    }
}

// the palette's letters in its order, as the sheets are written (tool/art/Grid.zig)
const letters = ".kwnrugolspbiyeW";
const tone_of = blk: {
    var out: [128]Color = @splat(.clear);
    for (letters, 0..) |letter, i| out[letter] = @fromBackingInt(@intCast(i));
    break :blk out;
};

/// a shape written as rows of letters, its middle at `at`
pub fn stamp(pen: anytype, rows: []const []const u8, at: [2]f64) void {
    const left = @round(at[0] - float(rows[0].len) / 2);
    const top = @round(at[1] - float(rows.len) / 2);
    for (rows, 0..) |row, j| for (row, 0..) |letter, i| {
        const tone = tone_of[letter];
        if (tone != .clear) pen.put(left + float(i), top + float(j), tone);
    };
}
