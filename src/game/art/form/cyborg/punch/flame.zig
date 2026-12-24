//! the tongues of flame, the shards and the dust the punch is drawn with

const std = @import("std");
const ease = @import("engine:ease.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const punch_fist_of_light = @import("fist_of_light.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// a tap has no light of its own: the pale air of his metal
pub const pale = [_]Color{ .purple, .pink, .peach, .snow };

/// the air a stage moves, dark to light: brass keeps its white for the rim
pub fn air(stage: usize) []const Color {
    if (stage == 1) return &.{ .rust, .rust, .sand, .snow };
    return punch_fist_of_light.ramps[stage - 1];
}

pub const Tongue = struct {
    long: f64,
    wide: f64,
    ramp: []const Color,
    white: f64 = 0.45,
    // the part of it, from its root on, that is gone
    eaten: f64 = 0,
    // degrees it curls by its tip
    curl: f64 = 0,
    // 0.35 blunt at its root, 1 a shard as pointed there as at its tip
    root: f64 = blunt,
    // a piece of a crescent: hollow on one side, white along the other
    torn: bool = false,
};

/// a ramp's colour at a depth from the edge that shines
pub fn tone_at(ramp: []const Color, deep: f64, white: f64, light: f64) Color {
    // violet only reads as a broad band: it takes its room from the white
    const violet = ramp[1] == .purple;
    if (deep < (if (violet) white * 0.55 else white)) return ramp[3];
    return ramp[if (deep < (if (violet) light * 0.72 else light)) 2 else 1];
}

/// a flame or a shard: fat near its root, a point at both ends
pub fn tongue(pen: anytype, at: [2]f64, aim: f64, how: Tongue) void {
    const fattest = fattest_of(how.root);
    var p = at;
    var d: f64 = 0;
    while (d <= how.long) : (d += 0.5) {
        const u = d / how.long;
        const angle = aim + how.curl * u;
        p = cyborg_ink.polar(p, angle, 0.5);
        if (u < how.eaten) continue;
        const v = (u - how.eaten) / @max(0.05, 1 - how.eaten);
        const half = how.wide * 0.44 * swell(how.root, v) * (1 - v) / fattest;
        if (half < 0.3) continue;
        var e = if (how.torn) -half * 0.7 else -half;
        while (e <= half) : (e += 0.5) {
            const lane = if (how.torn) (half - e) / (1.7 * half) else @abs(e) / half;
            const q = cyborg_ink.polar(p, angle + 90, e);
            pen.put(q[0], q[1], tone_at(how.ramp, lane, how.white, 0.74));
        }
    }
}

/// flat lumps of dust kicked back off a heel, low over the grass
pub fn heel_dust(on: anytype, x: f64, floor: f64, age: usize, seed: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    for (0..4) |k| {
        const roll = cyborg_ink.noise(k + seed, 6);
        const life = 9 + 6 * roll;
        const u = float(age) / life;
        if (u >= 1) continue;
        const run = ease.out(.cubic, u);
        const px = x - (3 + 4 * float(k)) * run;
        const py = floor - (1 + 5 * roll) * run;
        const half = @round((1.4 + 1.8 * roll) * (1 - u * u));
        var d = -half;
        while (d <= half) : (d += 1) {
            pen.put(px + d, py, if (d < 0) .peach else .sand);
            if (@abs(d) < half) pen.put(px + d, py - 1, .peach);
            if (d > -half) pen.put(px + d, py + 1, .rust);
        }
    }
}

/// skid marks and dust behind the feet that brake
pub fn skid(on: anytype, x0: f64, x1: f64, floor: f64, age: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    if (age > 26) return;
    var x = x0;
    while (x < x1) : (x += 1) {
        const worn = float(age) / 26 + (x1 - x) / (x1 - x0 + 1) * 0.3;
        if (cyborg_ink.noise(@intFromFloat(x), 3) < worn * 0.9) continue;
        const color: Color = if (age < 10) .wine else .rust;
        pen.put(x, floor + 1, color);
        if (x - 5 * @floor(x / 5) < 3) pen.put(x, floor + 3, color);
    }
    heel_dust(pen, x0 + 3, floor, age, 3);
    heel_dust(pen, (x0 + x1) / 2, floor, age, 8);
}

pub fn part(t: usize, from: usize, long: usize) f64 {
    if (t < from) return 0;
    return @min(1, float(t - from + 1) / float(@max(1, long)));
}

// v to the power of a tongue's root, the three roots there are: tables, no pow a px
fn swell(root: f64, v: f64) f64 {
    if (root == 1) return v;
    std.debug.assert(root == blunt or root == barb);
    const table = if (root == blunt) &swell_blunt else &swell_barb;
    // finer where it is steep: the table runs over the square root
    const at = @sqrt(@max(0, v)) * (swell_steps - 1);
    const low: usize = @intFromFloat(@min(at, swell_steps - 2));
    return table[low] + (table[low + 1] - table[low]) * (at - float(low));
}

fn fattest_of(root: f64) f64 {
    if (root == 1) return comptime peak(1);
    return if (root == blunt) comptime peak(blunt) else comptime peak(barb);
}

fn peak(comptime root: f64) f64 {
    return std.math.pow(f64, root / (root + 1), root) / (root + 1);
}

const blunt = 0.35;
const barb = 0.2;
const swell_steps = 512;
const swell_blunt = swell_table(blunt);
const swell_barb = swell_table(barb);

fn swell_table(comptime root: f64) [swell_steps]f64 {
    @setEvalBranchQuota(1_000_000);
    var out: [swell_steps]f64 = undefined;
    for (&out, 0..) |*value, i| {
        const u = float(i) / (swell_steps - 1);
        value.* = std.math.pow(f64, u * u, root);
    }
    return out;
}
