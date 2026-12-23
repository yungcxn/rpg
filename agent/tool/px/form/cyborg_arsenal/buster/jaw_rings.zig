//! the claws that close on the hung sphere, let slip, and the blades of its burst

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
