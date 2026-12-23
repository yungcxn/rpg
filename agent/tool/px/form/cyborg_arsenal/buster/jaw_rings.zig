//! the rings of the hung sphere: thrown hoops, the breaking of one, the blades they end as

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pieces = @import("pieces.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
const ground = form_fx.ground;
const tau = std.math.tau;

pub const Hoop = struct {
    r: f64,
    flat: f64,
    lean: f64,
    spin: f64,
    toothed: bool = false,
    hot: bool = false,
    /// how far its teeth stand out
    bites: f64 = 4.4,
    /// only the half in front of what it lies round
    near: bool = false,
    /// the level's light on its lower edge
    edge: Color = .rust,
};

/// a ring thrown like a quoit: brass, edged dark, the grass seen through it, a glint running round
pub fn hoop(c: Canvas, at: [2]f64, how: Hoop) void {
    const steps: usize = @intFromFloat(how.r * 9);
    if (how.toothed) for (0..6) |k| {
        const a = how.spin + float(k) * tau / 6;
        if (how.near and @sin(a) < 0) continue;
        const root = rim(at, how, a, 0);
        kit.bar(c, root, rim(at, how, a + 0.3, how.bites), 5, 1.6, &.{.ink});
        kit.bar(c, root, rim(at, how, a + 0.26, how.bites - 1.2), 2.6, 0.8, &.{.sand});
    };
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const on = rim(at, how, a, 0);
        if (on[1] > ground + 2 or (how.near and @sin(a) < 0)) continue;
        for (0..3) |j| for (0..3) |i| {
            if (i != 1 and j != 1) continue;
            c.put(on[0] + float(i) - 1, on[1] + float(j) - 1, .ink);
        };
    }
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const on = rim(at, how, a, 0);
        if (on[1] > ground + 2 or (how.near and @sin(a) < 0)) continue;
        const glint = @cos(a - how.spin) > 0.8;
        const under: Color = if (@sin(a) > 0.35) .orange else .sand;
        c.put(on[0], on[1], if (glint or how.hot) .snow else under);
        // its near side is broader
        if (@sin(a) > 0.2) c.put(on[0], on[1] + 1, if (how.hot) .sand else how.edge);
    }
}

pub const Jaw = struct {
    r: f64,
    turn: f64,
    /// 0 to 1 as it opens, and as it comes home; over 1 it is late
    birth: f64,
    ripe: f64,
    ramp: [4]Color,
};

/// four bows of light, each with a claw that points in: lit more the nearer the moment, ashen
/// once it has slipped
pub fn jaw(c: Canvas, at: [2]f64, how: Jaw) void {
    const late = how.ripe > 1;
    const phase = @as(usize, @intFromBool(how.ripe > 0.7)) + @intFromBool(late);
    const line = ([3]Color{ how.ramp[2], .snow, .wine })[phase];
    const under = ([3]Color{ how.ramp[0], how.ramp[1], .ink })[phase];
    const quarter = tau / 4.0;
    for (0..4) |k| {
        const middle = how.turn + float(k) * quarter;
        const half = quarter * 0.4 * how.birth;
        for ([2]f64{ 1, 0 }, [2]Color{ under, line }) |out, tone| {
            var a = -half;
            while (a <= half) : (a += 0.4 / how.r) c.put(
                at[0] + @cos(middle + a) * (how.r + out),
                at[1] + @sin(middle + a) * (how.r + out),
                tone,
            );
        }
        const root = [2]f64{ at[0] + @cos(middle) * how.r, at[1] + @sin(middle) * how.r };
        const long = (3 + 2 * @min(1, how.ripe)) * how.birth;
        const tip = [2]f64{ root[0] - @cos(middle) * long, root[1] - @sin(middle) * long };
        kit.bar(c, root, tip, 5, 1.6, &.{if (late) .ink else how.ramp[0]});
        kit.bar(c, root, tip, 3, 0.8, &.{line});
    }
}

/// a jaw pressed too late: its four claws let go and drop, ashen, no light in them
pub fn slipped(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 16) return;
    for (0..4) |k| {
        const way = tau / 8.0 + float(k) * tau / 4.0;
        const from = [2]f64{ at[0] + @cos(way) * 13, at[1] + @sin(way) * 11 };
        const go = pieces.flung(from, way, 1.1, 0.3, float(age));
        if (go.lies and age > 12) continue;
        const turn = if (go.lies) 0 else way + tau / 4.0 + float(age) * 0.16;
        pieces.shell(c, go.at, turn, 5, .{ .rust, .wine, .ink });
    }
}

fn rim(at: [2]f64, how: Hoop, a: f64, out: f64) [2]f64 {
    const x = @cos(a) * (how.r + out);
    const y = @sin(a) * (how.r * how.flat + out);
    return .{
        at[0] + x * @cos(how.lean) - y * @sin(how.lean),
        at[1] + x * @sin(how.lean) + y * @cos(how.lean),
    };
}

/// a ring that has done its blow: two dark halves, one hops off, one drops
pub fn snapped(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 13) return;
    for (0..2) |half| {
        const side: f64 = if (half == 0) -1 else 1;
        const from = [2]f64{ at[0] - 4, at[1] + side * 8 };
        const go = pieces.flung(from, if (half == 0) -2.3 else 2.8, 2.2, 0.4, float(age));
        const turn = if (go.lies) 0 else side * (0.3 + float(age) * 0.35);
        if (go.lies and age > 10) continue;
        pieces.shell(c, go.at, turn, 6, .{ .orange, .rust, .ink });
    }
}

pub const flies = 9;

pub fn blade_far(age: usize, size: f64) f64 {
    return 5 + ease.out(.cubic, float(age + 1) / flies) * (12 + size * 5);
}

fn blade_bow(age: usize, size: f64) f64 {
    return 6 + size * 1.1 + ease.out(.cubic, float(age + 1) / flies) * 3;
}

/// a blade of light on its way out: a crescent, fat in the middle, its bow ahead, torn from behind
pub fn blade(c: Canvas, from: [2]f64, lean: f64, age: usize, size: f64, ramp: [4]Color) void {
    if (age >= flies) return;
    const far = blade_far(age, size);
    const bow = blade_bow(age, size);
    const a = std.math.degreesToRadians(lean);
    const tones = [3]Color{ ramp[0], ramp[if (age < 6) 1 else 0], if (age < 5) .snow else ramp[2] };
    for (tones, 0..) |tone, pass| {
        var s: f64 = -1;
        while (s <= 1) : (s += 0.02) {
            const seed: usize = @intFromFloat((s + 1) * 6);
            if (age > 4 and noise(seed, 91) < (float(age) - 4) / 5) continue;
            const b = a + s * 1.05;
            const wide = (1 - s * s) * (2.4 + size * 0.5) * (1 - float(age) / (flies + 4));
            const thin = ([3]f64{ wide + 1.4, wide, wide * 0.4 })[pass];
            var d: f64 = 0;
            while (d <= thin) : (d += 0.5) {
                const r = bow - d + (if (pass == 0) @as(f64, 0.7) else 0);
                const x = from[0] + @cos(a) * (far - bow * 0.6) + @cos(b) * r;
                const y = from[1] + @sin(a) * (far - bow * 0.6) + @sin(b) * r;
                if (y <= ground + 1) c.put(x, y, tone);
            }
        }
    }
}
