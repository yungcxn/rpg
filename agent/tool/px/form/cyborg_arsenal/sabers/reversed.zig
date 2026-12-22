//! the blade back along the forearm: his dashes stay as a jagged bolt, then all of it strikes

const std = @import("std");
const fit = @import("fit.zig");
const form_fx = @import("../../fx.zig");
const Canvas = @import("../../Canvas.zig");
const Color = fit.Color;
const Key = fit.Key;
const float = fit.float;
const since = fit.since;

const embers = [_]Color{ .snow, .sand, .sand, .rust };

// the corners of his way
const way = [4][2]f64{ .{ 18, 31 }, .{ 150, 27 }, .{ 26, 58 }, .{ 148, 61 } };
const mobs = [2][2]f64{ .{ 70, 49 }, .{ 107, 41 } };

fn pass(comptime n: usize) [3]Key {
    const to = way[n + 1];
    const from = way[n];
    const flip = to[0] < from[0];
    const mid = 0.6;
    return .{
        .{
            .move = "st_reversed",
            .frame = 1,
            .hold = 3,
            .x = from[0] + (to[0] - from[0]) * mid,
            .y = from[1] + (to[1] - from[1]) * mid,
            .flip = flip,
        },
        .{
            .move = "st_reversed",
            .frame = 2,
            .hold = 4,
            .x = to[0],
            .y = to[1],
            .flip = flip,
            .out = .cubic,
        },
        // the skid: he looks back over it before the next
        .{ .move = "st_reversed", .frame = 3, .hold = if (n == 2) 8 else 6, .flip = flip },
    };
}

const keys = [_]Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = "st_reversed", .frame = 0, .hold = 11 },
} ++ pass(0) ++ [_]Key{
    .{ .move = "st_reversed", .frame = 0, .hold = 4, .flip = true },
} ++ pass(1) ++ [_]Key{
    .{ .move = "st_reversed", .frame = 0, .hold = 4 },
} ++ pass(2) ++ [_]Key{
    .{ .move = "st_reversed", .frame = 4, .hold = 11 },
    .{ .move = "st_reversed", .frame = 5, .hold = 20 },
    .{ .move = "idle", .hold = 34 },
};
const ran = [3]usize{ fit.start_of(&keys, 2), fit.start_of(&keys, 6), fit.start_of(&keys, 10) };
const struck_at = fit.start_of(&keys, 14);
const run_for = 7;
const burns = 16;

pub fn draw(cast: fit.Cast, out: []Canvas) !void {
    const poses = fit.plan(way[0], 0, &keys);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const state = fit.lit(t, 9, struck_at + 26);
        const lit = since(t, struck_at);
        if (lit) |age| {
            // the field goes dark round the light
            if (age < 7) form_fx.dim(c);
            const glows = age >= 7 and age < burns;
            if (glows) for (mobs) |m| fit.glow(c, m[0], m[1], 40 - float(age) * 2);
            scorch(c, age);
        }
        for (mobs, 0..) |m, k| {
            var blows: [6]fit.Blow = undefined;
            for (0..3) |n| {
                const there: f64 = if (n == 1) 1 else -1;
                const late = if (n == 1) 1 - k else k;
                const met = n == 1 or (n == 0) == (k == 1);
                blows[n] = .{
                    .at = if (met) ran[n] + 2 + late else fit.never,
                    .push = -there * 3,
                    .hop = 2,
                };
            }
            for (3..6, 0..) |n, tick| blows[n] = .{
                .at = struck_at + tick * 4 + k,
                .push = if (tick == 2) 12 else 1,
                .hop = 4 + float(tick) * 6,
                .quarters = if (tick == 2) 2 else 0,
                .time = if (tick == 2) 16 else 4,
            };
            _ = fit.crab(c, cast, t, .{ .x = m[0], .y = m[1] }, &blows);
        }
        for (ran, 0..) |from, n| if (since(t, from)) |age| if (lit == null) {
            hum(c, n, t, @min(1, float(age + 1) / run_for));
        };
        for (1..4) |back| {
            const old = poses[t -| back * 2];
            const runs = fit.is(old.move, "st_reversed") and (old.frame == 1 or old.frame == 2);
            if (!runs or @abs(old.x - pose.x) < 4) continue;
            const color = ([3]Color{ .sand, .rust, .wine })[back - 1];
            fit.ghost(c, cast, old, color, 0.75 - 0.18 * float(back));
        }
        fit.body(c, cast, pose, if (lit) |age| if (age < 2) .ink else null else null);
        edge(c, cast, pose, state);
        for (ran, 0..) |from, n| {
            cut(c, n, since(t, from) orelse continue);
            if (since(t, from + run_for)) |age| {
                const end = way[n + 1];
                fit.dust(c, end[0], end[1], age, 3, if (n == 1) -9 else 9, n);
            }
        }
        if (lit) |age| if (age < burns) bolt(c, age, t);
        if (lit) |age| for (mobs, 0..) |m, k| fit.bits(c, age, .{
            .at = .{ m[0], m[1] - 8 },
            .n = 12,
            .seed = 70 + k,
            .life = 24,
            .spread = 95,
            .far = 34,
            .fall = 0.2,
            .floor = m[1] + 4,
            .ramp = &embers,
        });
    }
}

// a corner of the bolt: it leaves the straight way by turns
fn joint(n: usize, i: usize) [2]f64 {
    const joints = 7;
    const u = float(i) / joints;
    const a = way[n];
    const b = way[n + 1];
    const side: f64 = if (i % 2 == 0) 1 else -1;
    const off = if (i == 0 or i == joints) 0 else side * (2.5 + 4 * fit.noise(n * 9 + i, 21));
    return .{ a[0] + (b[0] - a[0]) * u + off * 0.8, a[1] + (b[1] - a[1]) * u + off - 6 };
}

// what is left in the air of a dash: thin, now here, now there
fn hum(c: Canvas, n: usize, t: usize, far: f64) void {
    for (0..7) |i| {
        if (float(i) / 7 > far) break;
        const a = joint(n, i);
        const b = joint(n, i + 1);
        const wakes = (t / 2 + i * 3 + n) % 5;
        c.line(a[0], a[1] + 1, b[0], b[1] + 1, &.{if (wakes == 0) .rust else .wine});
        if (wakes < 3) c.line(a[0], a[1], b[0], b[1], &.{if (wakes == 0) .snow else .sand});
        if (wakes == 0) c.line(b[0], b[1], b[0] + 2, b[1] - 3, &.{.sand});
    }
}

fn bolt(c: Canvas, age: usize, t: usize) void {
    const widths = [burns]f64{
        3.4, 3.1, 2.7, 2.2, 3, 2.6, 2.1, 1.6,
        2.8, 2.3, 1.8, 1.4, 1, 0.8, 0.6, 0.5,
    };
    const wide = widths[age];
    const layers = [4]struct { Color, f64 }{
        .{ .ink, 1.4 }, .{ .rust, 0.6 }, .{ .sand, 0 }, .{ .snow, -1.2 },
    };
    for (layers) |layer| {
        const half = wide + layer[1];
        if (half < 0.4 or (age > 10 and layer[0] == .ink)) continue;
        for (0..3) |n| for (0..7) |i| {
            if (age > 11 and fit.noise(n * 7 + i, age) < 0.5) continue;
            const a = joint(n, i);
            const b = joint(n, i + 1);
            stroke(c, a, b, half, layer[0]);
            const seed = n * 7 + i + t / 2;
            if (fit.noise(n * 7 + i, t / 2 + 4) < 0.3) fork(c, b, half * 0.5, layer[0], seed);
        };
    }
    if (age % 4 < 2 and age < 10) for (mobs) |m|
        fit.rays(c, .{ m[0], m[1] - 8 }, age % 4, 9, 13, &.{ .snow, .snow, .sand });
}

fn stroke(c: Canvas, a: [2]f64, b: [2]f64, half: f64, color: Color) void {
    const deg = std.math.radiansToDegrees(std.math.atan2(b[1] - a[1], b[0] - a[0]));
    const len = std.math.hypot(b[0] - a[0], b[1] - a[1]);
    fit.blade(c, a, deg, .{
        .len = len + 0.8,
        .half = &.{ half, half * 0.7, half },
        .ramp = &.{color},
    });
}

fn fork(c: Canvas, from: [2]f64, half: f64, color: Color, seed: usize) void {
    const up: f64 = if (seed % 2 == 0) -1 else 1;
    const mid: [2]f64 = .{ from[0] + 5, from[1] + up * (5 + 5 * fit.noise(seed, 2)) };
    const end: [2]f64 = .{ mid[0] - 3 + 9 * fit.noise(seed, 3), mid[1] + up * 7 };
    stroke(c, from, mid, half, color);
    stroke(c, mid, end, half * 0.5, color);
}

fn scorch(c: Canvas, age: usize) void {
    if (age > 40) return;
    const ramp = [_]Color{ .orange, .rust, .rust, .wine, .wine };
    for (0..3) |n| for (0..7) |i| {
        if (age > 24 and fit.noise(n, i) < float(age - 24) / 16) continue;
        const a = joint(n, i);
        const b = joint(n, i + 1);
        c.line(a[0], a[1] + 7, b[0], b[1] + 7, &.{ramp[@min(4, age / 8)]});
    };
}

// one cut a pass, thin and flat, the whole way long
fn cut(c: Canvas, n: usize, age: usize) void {
    if (age < 2 or age > 8) return;
    const a = way[n];
    const b = way[n + 1];
    const deg = std.math.radiansToDegrees(std.math.atan2(b[1] - a[1], b[0] - a[0]));
    const eat = float(age - 2) / 7;
    const len = std.math.hypot(b[0] - a[0], b[1] - a[1]) * (0.94 - eat);
    const from = fit.tip(.{ a[0], a[1] - 8 }, deg, len * eat / (0.94 - eat) + 8);
    fit.blade(c, from, deg, .{
        .len = len - 8,
        .half = &.{ 0.5, 1.6, 3.2 - float(age) * 0.3, 1.6, 0.5 },
        .ramp = if (age < 5) &.{ .rust, .sand, .snow, .snow } else &.{ .rust, .sand },
        .bow = if (n == 1) 5 else -5,
    });
    if (age < 7) for (mobs, 0..) |m, k| {
        const met = n == 1 or (n == 0) == (k == 1);
        if (met) fit.rays(c, .{ m[0], m[1] - 8 }, age - 2, 6, 6, &embers);
    };
}

// the hook under the forearm, its point behind the elbow
fn edge(c: Canvas, cast: fit.Cast, pose: fit.Pose, state: fit.Lit) void {
    if (state.grown <= 0) return;
    const grip = fit.hand(cast, pose, "fist");
    const back: f64 = if (!fit.is(pose.move, "st_reversed"))
        150
    else
        ([_]f64{ 172, 176, 170, 205, 148, 112 })[pose.frame];
    const deg = if (pose.flip) 180 - back else back;
    const hook: f64 = if (pose.flip) 1 else -1;
    fit.blade(c, fit.tip(grip, deg, -3), deg, .{
        .len = 23 * state.grown,
        .half = &.{ 0.9, 1.9, 1.7, 1.3, 0.5 },
        .bow = 1.1 * hook,
        .ramp = if (state.cold) &.{ .rust, .sand } else &.{ .wine, .sand, .snow },
    });
}
