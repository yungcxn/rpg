//! the rings of the hung sphere: the jaw that closes, thrown hoops, broken ones, their blades

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const flotsam = @import("flotsam.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;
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

    fn rim(how: *const Hoop, at: [2]f64, a: f64, out: f64) [2]f64 {
        const x = trig.cos(a) * (how.r + out);
        const y = trig.sin(a) * (how.r * how.flat + out);
        const cos = trig.cos(how.lean);
        const sin = trig.sin(how.lean);
        return .{ at[0] + x * cos - y * sin, at[1] + x * sin + y * cos };
    }
};

/// a ring thrown like a quoit: brass, edged dark, the grass seen through it, a glint running round
pub fn hoop(on: anytype, at: [2]f64, how: Hoop, floor: f64) void {
    const pen = cyborg_ink.in_light(on, if (how.hot) &.{ .snow, .sand } else &.{how.edge});
    const steps: usize = @intFromFloat(how.r * 9);
    if (how.toothed) for (0..6) |k| {
        const a = how.spin + float(k) * tau / 6;
        if (how.near and trig.sin(a) < 0) continue;
        const root = how.rim(at, a, 0);
        cyborg_ink.bar(pen, root, how.rim(at, a + 0.3, how.bites), 5, 1.6, &.{.ink});
        cyborg_ink.bar(pen, root, how.rim(at, a + 0.26, how.bites - 1.2), 2.6, 0.8, &.{.sand});
    };
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const spot = how.rim(at, a, 0);
        if (spot[1] > floor + 2 or (how.near and trig.sin(a) < 0)) continue;
        for (0..3) |j| for (0..3) |i| {
            if (i != 1 and j != 1) continue;
            pen.put(spot[0] + float(i) - 1, spot[1] + float(j) - 1, .ink);
        };
    }
    for (0..steps) |s| {
        const a = float(s) / float(steps) * tau;
        const spot = how.rim(at, a, 0);
        const sin = trig.sin(a);
        if (spot[1] > floor + 2 or (how.near and sin < 0)) continue;
        const glint = trig.cos(a - how.spin) > 0.8;
        const under: Color = if (sin > 0.35) .orange else .sand;
        pen.put(spot[0], spot[1], if (glint or how.hot) .snow else under);
        // its near side is broader
        if (sin > 0.2) pen.put(spot[0], spot[1] + 1, if (how.hot) .sand else how.edge);
    }
}

pub const Jaw = struct {
    r: f64,
    turn: f64,
    /// 0 to 1 as it opens, and as it comes home; over 1 it is late
    birth: f64,
    ripe: f64,
    ramp: [4]Color,
    /// frames since its claws locked on the sphere
    locked: ?usize = null,
};

/// the claws of a jaw so far home are white: now a press counts
pub fn is_white(ripe: f64) bool {
    return ripe > 0.7;
}

/// frames the snap of the lock is seen
const lock_seen = 3;

/// four bows of light, each with a claw that points in: lit more the nearer the moment, ashen
/// once it has slipped
pub fn jaw(pen: anytype, at: [2]f64, how: Jaw) void {
    const late = how.ripe > 1;
    const phase = @as(usize, @intFromBool(is_white(how.ripe))) + @intFromBool(late);
    const line = ([3]Color{ how.ramp[2], .snow, .wine })[phase];
    const under = ([3]Color{ how.ramp[0], how.ramp[1], .ink })[phase];
    const quarter = tau / 4.0;
    for (0..4) |k| {
        const middle = how.turn + float(k) * quarter;
        const half = quarter * 0.4 * how.birth;
        for ([2]f64{ 1, 0 }, [2]Color{ under, line }) |out, tone| {
            var a = -half;
            while (a <= half) : (a += 0.4 / how.r) pen.put(
                at[0] + trig.cos(middle + a) * (how.r + out),
                at[1] + trig.sin(middle + a) * (how.r + out),
                tone,
            );
        }
        const cos = trig.cos(middle);
        const sin = trig.sin(middle);
        const root = [2]f64{ at[0] + cos * how.r, at[1] + sin * how.r };
        const long = (3 + 2 * @min(1, how.ripe)) * how.birth;
        const tip = [2]f64{ root[0] - cos * long, root[1] - sin * long };
        cyborg_ink.bar(pen, root, tip, 5, 1.6, &.{if (late) .ink else how.ramp[0]});
        cyborg_ink.bar(pen, root, tip, 3, 0.8, &.{line});
        const age = how.locked orelse continue;
        if (age >= lock_seen) continue;
        // the blow of the four runs out through their backs
        const near = how.r + 3 + 3 * float(age);
        const far = near + 5 - float(age);
        const color: Color = if (age == 0) .snow else how.ramp[2];
        cyborg_ink.bar(
            pen,
            .{ at[0] + cos * near, at[1] + sin * near },
            .{ at[0] + cos * far, at[1] + sin * far },
            if (age == 0) 2.4 else 1.4,
            0.6,
            &.{color},
        );
    }
}

/// a jaw missed: its four claws let go and drop from where they stood, `wide` px off, ashen
pub fn slipped(pen: anytype, at: [2]f64, wide: f64, age: usize, floor: f64) void {
    if (age > 16) return;
    for (0..4) |k| {
        const way = tau / 8.0 + float(k) * tau / 4.0;
        const from = [2]f64{
            at[0] + trig.cos(way) * wide,
            at[1] + trig.sin(way) * (wide - 2),
        };
        const go = flotsam.flung(from, way, 1.1, 0.3, age, floor);
        if (go.lies and age > 12) continue;
        const turn = if (go.lies) 0 else way + tau / 4.0 + float(age) * 0.16;
        flotsam.shell(pen, go.at, turn, 5, .{ .rust, .wine, .ink });
    }
}

/// a ring that has done its blow: two dark halves, one hops off, one drops
pub fn snapped(pen: anytype, at: [2]f64, age: usize, floor: f64) void {
    if (age > 13) return;
    for (0..2) |half| {
        const side: f64 = if (half == 0) -1 else 1;
        const from = [2]f64{ at[0] - 4, at[1] + side * 8 };
        const angle: f64 = if (half == 0) -2.3 else 2.8;
        const go = flotsam.flung(from, angle, 2.2, 0.4, age, floor);
        const turn = if (go.lies) 0 else side * (0.3 + float(age) * 0.35);
        if (go.lies and age > 10) continue;
        flotsam.shell(pen, go.at, turn, 6, .{ .orange, .rust, .ink });
    }
}

const blade_frames = 9;

pub const Blade = struct { lean: f64, size: f64, age: usize, ramp: [4]Color };

/// a blade of light on its way out: a crescent, fat in the middle, its bow ahead, torn from behind
pub fn blade(pen: anytype, from: [2]f64, how: Blade, floor: f64) void {
    const age = how.age;
    if (age >= blade_frames) return;
    const gone = ease.out(.cubic, float(age + 1) / blade_frames);
    const far = 5 + gone * (12 + how.size * 5);
    const bow = 6 + how.size * 1.1 + gone * 3;
    const a = std.math.degreesToRadians(how.lean);
    const cos = trig.cos(a);
    const sin = trig.sin(a);
    const tones = [3]Color{
        how.ramp[0],
        how.ramp[if (age < 6) 1 else 0],
        if (age < 5) .snow else how.ramp[2],
    };
    for (tones, 0..) |tone, pass| {
        var s: f64 = -1;
        while (s <= 1) : (s += 0.02) {
            const seed: usize = @intFromFloat((s + 1) * 6);
            if (age > 4 and noise(seed, 91) < (float(age) - 4) / 5) continue;
            const b = a + s * 1.05;
            const wide = (1 - s * s) * (2.4 + how.size * 0.5) *
                (1 - float(age) / (blade_frames + 4));
            const thin = ([3]f64{ wide + 1.4, wide, wide * 0.4 })[pass];
            const across = [2]f64{ trig.cos(b), trig.sin(b) };
            var d: f64 = 0;
            while (d <= thin) : (d += 0.5) {
                const r = bow - d + (if (pass == 0) @as(f64, 0.7) else 0);
                const x = from[0] + cos * (far - bow * 0.6) + across[0] * r;
                const y = from[1] + sin * (far - bow * 0.6) + across[1] * r;
                if (y <= floor + 1) pen.put(x, y, tone);
            }
        }
    }
}
