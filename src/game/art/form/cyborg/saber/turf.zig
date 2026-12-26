//! what the saber and his feet do to the grass: low dust, a seam, teeth of light out of it

const std = @import("std");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const impact = @import("impact.zig");
const splinters = @import("splinters.zig");

const float = cyborg_ink.float;

pub const dust_life = 15;

/// it runs out along the ground both ways and sinks; whole rows of one colour
pub fn dust(pen: anytype, at: [2]f64, age: usize, seed: usize, size: f64) void {
    if (age >= dust_life) return;
    const u = float(age) / dust_life;
    const left = (1 - u) * (1 - u) * (1 - u);
    for (0..4) |k| {
        const way: f64 = if (k % 2 == 1) -1 else 1;
        const step = float(k / 2);
        const far = (5 + step * 7 + 3 * cyborg_ink.noise(k, seed)) * size * (1 - left);
        const puffed = if (u < 0.4) 0.75 + u else 1.15 * (1 - (u - 0.4) / 0.7);
        const r = size * (3.6 - step) * puffed;
        if (r < 0.8) continue;
        const middle = [2]f64{
            at[0] + way * far, at[1] - r * 0.4 - u * 3 * cyborg_ink.noise(k + seed, 6),
        };
        var dy = @round(-r);
        while (dy <= r * 0.6) : (dy += 1) {
            if (middle[1] + dy > at[1] + 1) break;
            const half = 1.5 * @sqrt(@max(0, r * r - dy * dy));
            // it tears from below
            const torn = u > 0.55 and dy > 0;
            const tone = splinters.band(dy, -r * 0.35, r * 0.2);
            var dx = -half;
            while (dx <= half and !torn) : (dx += 1) {
                pen.put(middle[0] + dx, middle[1] + dy, cyborg_ink.dust[tone]);
            }
        }
    }
}

pub const seam_life = 24;

/// burnt along the way of a cut: `long` px from `at`, it cools and closes from both ends
pub fn seam(
    lit: anytype,
    glow: anytype,
    at: [2]f64,
    way: [2]f64,
    long: f64,
    level: usize,
    age: usize,
) void {
    if (age >= seam_life) return;
    const u = float(age) / seam_life;
    const shut = @max(0, u - 0.4) * long * 0.8;
    const across = [2]f64{ way[1], way[0] };
    var along = shut;
    while (along <= long - shut) : (along += 1) {
        const x = at[0] + way[0] * along;
        const y = at[1] + way[1] * along;
        if (u < 0.25) glow.put(x, y, impact.ramps[level][1]) else lit.put(x, y, .rust);
        const inner = along > shut + 1 and along < long - shut - 1;
        if (inner) lit.put(x + across[0], y + across[1], .wine);
    }
}

const round_steps = 320;

/// a flat ring runs out over the ground and tears
pub fn round(pen: anytype, middle: [2]f64, level: usize, age: usize, seed: usize) void {
    const wide = 14 + 11 * float(age);
    const tone = impact.ramps[level][if (age < 2) 0 else 1];
    const gaps: usize = if (age < 2) 0 else 2 + age;
    for (0..round_steps) |step| {
        if ((step * gaps * 2 / round_steps) % 2 == 1) continue;
        const at = float(step) * (std.math.tau / @as(f64, round_steps)) + float(seed);
        pen.put(middle[0] + trig.cos(at) * wide, middle[1] + trig.sin(at) * wide * 0.36, tone);
    }
}

const tooth_tall = [7]f64{ 0.6, 1, 1, 0.9, 0.7, 0.45, 0.2 };
pub const teeth = 5;

/// the blow runs on through the ground: they stand up one after another
pub fn tooth(layer: anytype, foot: [2]f64, nth: usize, level: usize, age: usize, lean: f64) void {
    const born = nth / 2 + 1;
    if (age < born or age - born >= tooth_tall.len) return;
    const tall = (9 + 5 * float(nth % 2)) * tooth_tall[age - born];
    splinters.splinter(layer, splinters.ramps[level], foot, -90 + lean, tall, 4, foot[1]);
}

const falls_long = [5]f64{ 6, 13, 22, 13, 5 };

/// the air he falls through: thin lines beside him, `high` the row over his head
pub fn wake(pen: anytype, x: f64, high: f64, age: usize, level: usize) void {
    if (age >= falls_long.len) return;
    const loose = float(age -| 2) * 7;
    for ([_]f64{ -11, -14, 10, 13 }, 0..) |aside, k| {
        const from = high - float(k % 2) * 6 - loose;
        const long = falls_long[age] * (if (k % 2 == 0) @as(f64, 0.7) else 1);
        const tone = impact.ramps[level][if (k % 3 == 0) 1 else 0];
        cyborg_ink.bar(pen, .{ x + aside, from }, .{ x + aside, from - long }, 1, 1, &.{tone});
    }
}

/// broken off short in a foot, upright, in the blade's dark tones: no second sword
pub fn stump(layer: anytype, foot: [2]f64, level: usize, tall: f64, strain: f64) void {
    for ([4]f64{ 4, 0, 2, 5 }, [4]usize{ 1, 1, 2, 2 }, 0..) |gone, tone, k| {
        var high: f64 = 0;
        while (high < tall - gone) : (high += 1) {
            const lean = @round(strain * high / tall);
            layer.put(foot[0] - 2 + float(k) + lean, foot[1] - high, impact.ramps[level][tone]);
        }
    }
}

const breaks_life = 7;

/// it flies apart as the foot comes free
pub fn breaks(layer: anytype, foot: [2]f64, level: usize, age: usize) void {
    if (age >= breaks_life) return;
    const now = float(age);
    for ([_]f64{ 208, 246, 284, 325 }, 0..) |deg, k| {
        const tail = cyborg_ink.polar(.{ foot[0], foot[1] - 5 }, deg, 3 + now * 4.5);
        const long = 7 - now * 0.7;
        const wide = 3 - float(k % 2);
        const ramp = splinters.ramps[level];
        splinters.splinter(layer, ramp, tail, deg + now * 14, long, wide, foot[1]);
    }
}
