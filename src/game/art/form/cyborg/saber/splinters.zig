//! the splinters of light the cleave drives out of a foe: lone spears, crowns of them

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const float = cyborg_ink.float;
const Color = palette.Color;

/// what they are drawn in, by level: core, body, rim; and the line round them
pub const ramps = [3][3]Color{
    .{ .snow, .sky, .blue }, .{ .snow, .pink, .red }, .{ .snow, .lime, .lime },
};
pub const edges = [3]Color{ .navy, .wine, .navy };

pub fn band(deep: f64, one: f64, two: f64) usize {
    return @as(usize, @intFromBool(deep >= one)) + @intFromBool(deep >= two);
}

/// a sliver from its tail on, none of it under `floor`
pub fn splinter(
    layer: anytype,
    ramp: [3]Color,
    tail: [2]f64,
    deg: f64,
    long: f64,
    wide: f64,
    floor: f64,
) void {
    const ahead = cyborg_ink.polar(.{ 0, 0 }, deg, 1);
    const beside = cyborg_ink.polar(.{ 0, 0 }, deg + 90, 1);
    var d: f64 = 0;
    while (d <= long) : (d += 0.4) {
        const u = d / long;
        const half = wide / 2 * (if (u < 0.35) u / 0.35 else (1 - u) / 0.65);
        const mid = [2]f64{ tail[0] + ahead[0] * d, tail[1] + ahead[1] * d };
        var e = -half;
        while (e <= half) : (e += 0.4) {
            const p = [2]f64{ mid[0] + beside[0] * e, mid[1] + beside[1] * e };
            if (p[1] > floor) continue;
            const tone = band(e, half * 0.2, half * 0.75);
            layer.put(p[0], p[1], ramp[tone]);
        }
        if (mid[1] <= floor) layer.put(mid[0], mid[1], ramp[0]);
    }
}

const small_crown = [_][2]f64{ .{ -4, 20 }, .{ -38, 12 }, .{ -68, 16 }, .{ 12, 9 } };
const great_crown = [_][2]f64{
    .{ -8, 27 },   .{ -31, 17 },  .{ -54, 34 },  .{ -80, 21 },
    .{ -104, 29 }, .{ -133, 16 }, .{ -164, 24 }, .{ 10, 14 },
};

/// a crown out of a foe's middle: its spikes by degrees and px
pub fn spikes_of(great: bool) []const [2]f64 {
    return if (great) &great_crown else &small_crown;
}

const burst_life = 7;

/// it grows out of the foe in four frames, then it shivers there
pub fn crown(layer: anytype, root: [2]f64, level: usize, great: bool, age: usize, floor: f64) void {
    const grown = ([5]f64{ 0.3, 0.62, 0.9, 1.12, 1 })[@min(4, age)];
    for (spikes_of(great), 0..) |spike, k| {
        const shiver: f64 = if ((age + k) % 2 == 0) 1 else 0;
        const wide: f64 = if (great) 6 else 5;
        const long = (spike[1] + 5) * grown + shiver;
        splinter(layer, ramps[level], root, spike[0], long, wide, floor);
    }
}

/// its spikes fly apart
pub fn burst(layer: anytype, root: [2]f64, level: usize, great: bool, age: usize, floor: f64) void {
    if (age >= burst_life) return;
    const now = float(age + 1);
    for (spikes_of(great)) |spike| {
        const tail = cyborg_ink.polar(root, spike[0], 4 + now * 6);
        const long = spike[1] * (1 - now * 0.09);
        splinter(layer, ramps[level], tail, spike[0], long, @max(1.5, 6 - now * 0.7), floor);
    }
}

const points = 12;
const nova_life = 7;

/// a heavy's last bite: white, a frame later hollow, then its long points fly on and thin out;
/// `aim` where the longest lie, `peak` px they reach; `spare`: only every other point flies on
pub fn nova(
    layer: anytype,
    at: [2]f64,
    level: usize,
    age: usize,
    peak: f64,
    aim: f64,
    floor: f64,
    spare: bool,
) void {
    if (age >= nova_life) return;
    const now = float(age);
    const ramp = ramps[level];
    const seed: usize = @intFromFloat(@abs(at[0]));
    var long: [points]f64 = undefined;
    var aims: [points]f64 = undefined;
    for (&long, &aims, 0..) |*far, *deg, k| {
        deg.* = aim + (float(k) + 0.5 * cyborg_ink.noise(k + seed, 4)) * 360 / points;
        const ahead = trig.cos(std.math.degreesToRadians(deg.* - aim));
        const odd: f64 = if (k % 2 == 0) 1 else 0.68;
        far.* = peak * odd * (0.78 + 0.3 * ahead + 0.16 * cyborg_ink.noise(k * 3 + seed, 7));
    }
    if (age > 1) {
        for (long, aims, 0..) |far, deg, k| {
            if (k % 2 == 1 and (spare or age > 3)) continue;
            const tail = cyborg_ink.polar(at, deg, far * (0.42 + 0.17 * now));
            splinter(layer, ramp, tail, deg, far * (0.78 - 0.1 * now), 6 - 0.8 * now, floor);
        }
        return;
    }
    const core = peak * 0.44;
    var star: Star = .{ .corner = .{ @floor(at[0]) - box / 2, @floor(at[1]) - box / 2 } };
    for (long, aims) |far, deg| {
        star.wedge(at, cyborg_ink.polar(at, deg, far * (1 + 0.1 * now)), core * 0.95);
    }
    star.lay(layer, if (age == 0) .snow else ramp[1]);
    if (age == 1) {
        for (long, aims) |far, deg| {
            const root = cyborg_ink.polar(at, deg, core * 0.3);
            star.wedge(root, cyborg_ink.polar(at, deg, far), core * 0.45);
        }
        star.lay(layer, ramp[0]);
    }
}

const box = 128;

// points of one tone about one middle: each is ink.bar's, whose dots lie four to a px, and near the
// middle they cover one another, so all are gathered first and a px is put once
const Star = struct {
    corner: @Vector(2, f64),
    // a row is stale until a px falls into it
    inked: [box]u128 = undefined,
    rows: [box / 64]u64 = .{ 0, 0 },

    // `wide` px at `a`, one at `b`
    fn wedge(star: *Star, a: [2]f64, b: [2]f64, wide: f64) void {
        const off = [2]f64{ b[0] - a[0], b[1] - a[1] };
        const long = @max(1, trig.hypot(off[0], off[1]));
        const side: f64 = if (off[0] < 0 or (off[0] == 0 and off[1] > 0)) -1 else 1;
        const beside: @Vector(2, f64) = .{ -off[1] / long * side, off[0] / long * side };
        for ([_][2]f64{ a, b }) |end| {
            const in = @as(@Vector(2, f64), end) - star.corner;
            const least = @min(@reduce(.Min, in), box - @reduce(.Max, in));
            std.debug.assert(least > wide / 2 + 1);
        }
        var d: f64 = 0;
        while (d <= long) : (d += 0.5) {
            const share = d / long;
            const mid: @Vector(2, f64) = .{ a[0] + off[0] * share, a[1] + off[1] * share };
            const now = @max(1, wide + (1 - wide) * share);
            var e: f64 = 0;
            while (e < now) : (e += 0.5) {
                const at = mid + beside * @as(@Vector(2, f64), @splat(e - (now - 1) / 2));
                const near = @round(at - star.corner);
                const y: u7 = @intFromFloat(near[1]);
                const bit = @as(u128, 1) << @intFromFloat(near[0]);
                const row = @as(u64, 1) << @truncate(y);
                const fresh = star.rows[y / 64] & row == 0;
                star.inked[y] = if (fresh) bit else star.inked[y] | bit;
                star.rows[y / 64] |= row;
            }
        }
    }

    // and it is empty again
    fn lay(star: *Star, layer: anytype, color: Color) void {
        for (&star.rows, 0..) |*rows, half| while (rows.* != 0) : (rows.* &= rows.* - 1) {
            const y = half * 64 + @ctz(rows.*);
            var left = star.inked[y];
            while (left != 0) : (left &= left - 1) {
                layer.put(star.corner[0] + float(@ctz(left)), star.corner[1] + float(y), color);
            }
        };
    }
};
