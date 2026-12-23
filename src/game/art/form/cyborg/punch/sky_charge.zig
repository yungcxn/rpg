//! the fist in the sky while it loads: the flames on it, what its light draws in

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const punch_fist_of_light = @import("fist_of_light.zig");
const flame = @import("flame.zig");
const punch_grit = @import("grit.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

// small flames off the wrist and over the knuckles: it burns, it is no ball
pub fn flames(pen: anytype, at: [2]f64, stage: usize, t: usize) void {
    const ramp = punch_fist_of_light.ramps[stage - 1];
    const half = punch_fist_of_light.radius(stage);
    const step = t / 2;
    for (0..stage) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const roll = cyborg_ink.noise(k + 11 * step, 3);
        const root = [2]f64{ at[0] + side * (half - 2), at[1] + half - 1 - float(k / 2) };
        flame.tongue(pen, root, -90 + side * (62 - 14 * roll), .{
            .long = 3 + float(stage) * (0.3 + 0.7 * roll),
            .wide = 2 + 0.3 * float(stage),
            .ramp = ramp,
            .white = 0,
            .curl = -side * 50,
        });
    }
}

pub fn drawn_in(pen: anytype, at: [2]f64, x: f64, floor: f64, stage: usize, t: usize) void {
    const ramp = punch_fist_of_light.ramps[stage - 1];
    switch (stage) {
        // grass and dust off the floor
        1 => for (0..5) |k| {
            const life = 14;
            const age = (t + k * 5) % life;
            const u = float(age) / float(life);
            const from = [2]f64{ x - 14 + 30 * cyborg_ink.noise(k, (t + k * 5) / life), floor };
            const side: f64 = if (from[0] < at[0]) -9 else 9;
            const p = cyborg_ink.bend(from, .{ at[0] + side, at[1] + 16 }, at, u * u);
            const turn = float((age / 2 + k) % 4) * 45;
            const a = cyborg_ink.polar(p, turn, 1.2);
            const b = cyborg_ink.polar(p, turn + 180, 1.2);
            cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &.{if (k % 2 == 0) .lime else .sand});
        },
        // bolts out of the air and down his sleeve
        2 => for (0..2) |k| {
            const step = t / 2 + k * 3;
            if (step % 3 == 2) continue;
            const aim = 360 * cyborg_ink.noise(step / 3 + k, 21);
            const far = cyborg_ink.polar(at, aim, 17);
            const near = cyborg_ink.polar(at, aim, if (step % 3 == 0) 10 else 5);
            punch_grit.bolt(pen, far, near, step, 3.5, .{ .blue, .snow });
        },
        // sparks rise along him, hot air is sucked in
        3 => {
            for (0..8) |k| {
                const run = float(t) * (1 + cyborg_ink.noise(k, 21)) + 30 * cyborg_ink.noise(k, 22);
                const climb = run - 30 * @floor(run / 30);
                const px = x - 10 + 20 * cyborg_ink.noise(k, 23) +
                    1.5 * trig.sin(float(t) * 0.4 + float(k));
                const heat: usize = @intFromFloat(climb / 10);
                const tones = [_]Color{ .sand, .orange, .red };
                pen.put(px, floor - climb, tones[heat]);
                pen.put(px, floor - climb + 1, tones[heat]);
            }
            wind(pen, t, at[0], at[1], 5, 20, 2, &.{ ramp[2], ramp[3] }, 11);
        },
        // splinters circle the fist, the wind is drawn in from afar
        4 => {
            wind(pen, t, at[0], at[1], 8, 34, 3, &.{ ramp[2], ramp[1], ramp[2] }, 11);
            for (0..3) |k| {
                const turn = float(t) * 14 + 120 * float(k);
                const a = std.math.degreesToRadians(turn);
                const p = [2]f64{ at[0] + 12 * trig.cos(a), at[1] + 1 + 4.5 * trig.sin(a) };
                flame.tongue(pen, p, turn + 90, .{
                    .long = 6,
                    .wide = 3,
                    .root = 1,
                    .white = 0.3,
                    .ramp = ramp,
                });
            }
        },
        // lumps of fire torn off the floor fly in to the fist, slow and then fast
        else => {
            for (0..5) |k| {
                const life = 15;
                const shifted = t + k * 3;
                const u = float(shifted % life) / life;
                const side: f64 = if ((k + shifted / life) % 2 == 0) -1 else 1;
                const out = 13 + 13 * cyborg_ink.noise(k, shifted / life);
                const from = [2]f64{ x + side * out, floor };
                const bent = [2]f64{ at[0] + side * 24, at[1] + 10 };
                const p = cyborg_ink.bend(from, bent, at, u * u);
                const q = cyborg_ink.bend(from, bent, at, @min(1, u * u + 0.08));
                if (trig.hypot(at[0] - p[0], at[1] - p[1]) < 8) continue;
                const back = std.math.radiansToDegrees(trig.atan2(p[1] - q[1], p[0] - q[0]));
                flame.tongue(pen, p, back, .{
                    .long = 4 + 5 * u,
                    .wide = 3.4 - 1.2 * u,
                    .white = 0.45,
                    .ramp = ramp,
                });
            }
            wind(pen, t, at[0], at[1], 7, 44, 3, &.{ .snow, ramp[2], ramp[1] }, 17);
        },
    }
}

fn wind(
    pen: anytype,
    t: usize,
    x: f64,
    y: f64,
    comptime n: u32,
    r0: f64,
    comptime tones: u32,
    colors: *const [tones]Color,
    seed: usize,
) void {
    const now: u32 = @truncate(t);
    for (0..n) |k| {
        const p: u32 = @intCast(k);
        const life: u32 = 7;
        const shifted = now + p * life / n;
        const age = shifted % life;
        const round = shifted / life;
        const a = cyborg_ink.noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - cyborg_ink.float(age) / cyborg_ink.float(life)) + 3;
        const len = 3 + r * 0.12;
        const ax = x + trig.cos(a) * r;
        const ay = y + trig.sin(a) * r * 0.75;
        const bx = x + trig.cos(a) * (r + len);
        const by = y + trig.sin(a) * (r + len) * 0.75;
        const pick = (p + round) % tones;
        cyborg_ink.line(pen, ax, ay, bx, by, colors[pick .. pick + 1]);
    }
}
