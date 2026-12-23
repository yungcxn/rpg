//! the saber's smear as a moon: one clean outer curve, two horns, three ways to fill and to end it

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");

const float = kit.float;
/// the lower horn lies on the grass before his feet
pub const floor = kit.ground + 5;

/// full: solid bands; fang: blades hang in its rim; eclipse: a black body, a hard rim
pub const Look = enum { full, fang, eclipse };

pub const Moon = struct {
    at: [2]f64,
    // half axes: ahead, over and under the middle
    ahead: f64,
    up: f64,
    down: f64,
    // degrees, in the way of the swing
    from: f64,
    to: f64,
    tilt: f64 = 0,
    thick: f64,
    // the last bite's, the picture people keep
    fat: bool = false,
    // where along the swing it is fattest
    belly: f64 = 0.62,
    age: usize = 0,
    life: usize,
    seed: usize = 1,
};

// no single px on top of the curve
const nub = 0.2;

const Spot = struct {
    // 0 to 1 along the swing, px along it, px in from the outer edge
    along: f64,
    run: f64,
    deep: f64,

    fn of(moon: Moon, x: f64, y: f64) ?Spot {
        const turn = kit.polar(.{ 0, 0 }, -moon.tilt, 1);
        const dx = x - moon.at[0];
        const dy = y - moon.at[1];
        const px = dx * turn[0] - dy * turn[1];
        const py = dx * turn[1] + dy * turn[0];
        const tall = if (py < 0) moon.up else moon.down;
        const far = std.math.hypot(px, py);
        const rho = std.math.hypot(px / moon.ahead, py / tall);
        if (rho < 0.05) return null;
        const angle = std.math.radiansToDegrees(std.math.atan2(py / tall, px / moon.ahead));
        const span = moon.to - moon.from;
        const way: f64 = if (span < 0) -1 else 1;
        const along = @mod((angle - moon.from) * way + 20, 360) - 20;
        const share = along / @abs(span);
        if (share < 0 or share > 1) return null;
        return .{
            .along = share,
            .run = std.math.degreesToRadians(along) * moon.ahead,
            .deep = far / rho - far,
        };
    }
};

// a moon's width: nothing at the horns, full at the belly
fn width(moon: Moon, along: f64) f64 {
    const u = if (along < moon.belly)
        along / moon.belly / 2
    else
        0.5 + (along - moon.belly) / (1 - moon.belly) / 2;
    return moon.thick * std.math.pow(f64, @sin(u * std.math.pi), 1.15);
}

fn aged(comptime n: usize, steps: [n]f64, moon: Moon) f64 {
    const last = float(@max(1, moon.life - 1));
    const at = float(moon.age) / last * float(n - 1);
    const low: usize = @intFromFloat(@min(float(n - 1), at));
    const high = @min(n - 1, low + 1);
    return steps[low] + (steps[high] - steps[low]) * (at - float(low));
}

pub fn draw(layer: Canvas, look: Look, level: usize, moon: Moon) void {
    if (moon.age >= moon.life) return;
    for (0..layer.h) |y| {
        if (float(y) > floor) break;
        for (0..layer.w) |x| {
            const spot = Spot.of(moon, float(x), float(y)) orelse continue;
            const tone = switch (look) {
                .full => solid(level, moon, spot),
                .fang => fanged(level, moon, spot),
                .eclipse => dark(level, moon, spot),
            } orelse continue;
            layer.put(float(x), float(y), tone);
        }
    }
}

// the tail is eaten, what is left ends in a new horn
fn eaten(moon: Moon, spot: Spot, eat: f64) f64 {
    if (spot.along < eat) return 0;
    const wide = width(moon, spot.along);
    if (wide < 0.7) return 0;
    if (eat == 0) return wide;
    const length = @abs(std.math.degreesToRadians(moon.to - moon.from)) * moon.ahead;
    const left = @min(wide, (spot.along - eat) * length * 0.4);
    return if (left < 0.8) 0 else left;
}

fn solid(level: usize, moon: Moon, spot: Spot) ?kit.Color {
    const ramp = cutout.ramps[level];
    const eat = aged(8, .{ 0, 0, 0, 0.06, 0.24, 0.46, 0.66, 0.84 }, moon);
    var wide = eaten(moon, spot, eat);
    if (wide == 0) return null;
    // its inside is torn in teeth that lie along the swing
    const torn = aged(8, .{ 0, 0, 0.1, 0.35, 0.5, 0.6, 0.65, 0.7 }, moon);
    const lane: usize = @intFromFloat(@max(0, spot.deep) / 1.6);
    const tooth = kit.noise(lane * 7 + moon.seed, 3) * 7 + spot.run;
    const cell: usize = @intFromFloat(@max(0, tooth) / 7);
    // never through its rim: the horns stay one line
    const rim = @min(wide, 1.6);
    wide = @max(rim, wide * (1 - torn * kit.noise(cell + moon.seed, lane + 5)));
    if (spot.deep < nub or spot.deep > wide) return null;
    const white = aged(8, .{ 0.8, 0.5, 0.36, 0.24, 0.16, 0.1, 0, 0 }, moon);
    if (spot.deep < 1 or spot.deep < wide * white) return ramp[0];
    // three horns side by side: two tones, or it is all stripes
    if (level == 2) return ramp[if (moon.age * 2 > moon.life) 2 else 1];
    return if (spot.deep < wide * (white + 0.36)) ramp[1] else ramp[2];
}

// to which side of the belly the star stands: ahead of a chop, behind a back chop, not in a thrust
fn star_side(moon: Moon) f64 {
    if (moon.from == -moon.to) return 0;
    return if (moon.to > moon.from) 1 else -1;
}

const Fangs = struct {
    // px along the swing from fang to fang; how far a fang bends back, px a px in
    pitch: f64,
    lean: f64,
    // their length against the moon's width there, a share of the pitch they are broad
    long: f64 = 1,
    broad: f64 = 0.86,
};

// a level up: fewer, longer, more bent
const fangs = [3]Fangs{
    .{ .pitch = 11, .lean = 0, .long = 0.85 },
    .{ .pitch = 18, .lean = 0.6 },
    .{ .pitch = 23, .lean = 0.45, .long = 1.2, .broad = 0.7 },
};

// what the blade was: one clean rim, and a broad fang for every place it passed
fn fanged(level: usize, moon: Moon, spot: Spot) ?kit.Color {
    if (spot.deep < nub) return null;
    const ramp = cutout.ramps[level];
    const eat = aged(8, .{ 0, 0, 0, 0, 0.12, 0.3, 0.5, 0.76 }, moon);
    const wide = eaten(moon, spot, eat);
    if (wide == 0) return null;
    // it grows whole again towards the star, no fang hangs there
    const past = (spot.along - moon.belly) * star_side(moon);
    const whole = std.math.clamp(past * 4, 0, 0.35);
    const rim = @min(wide, @max(2, wide * (0.3 + whole)));
    if (spot.deep <= rim) return ramp[@intFromBool(moon.age * 3 > moon.life * 2)];
    const how = fangs[level];
    const pitch = how.pitch * if (moon.fat) @as(f64, 1) else 0.68;
    // straight out of the rim, then a hook
    const bend = how.lean * spot.deep * spot.deep / moon.thick * 1.4;
    const phase = (spot.run + bend) / pitch;
    const middle = (@floor(phase) + 0.5) * pitch;
    const share = middle / (std.math.degreesToRadians(@abs(moon.to - moon.from)) * moon.ahead);
    if (@abs(share - 0.5) > 0.36 or (share - moon.belly) * star_side(moon) > 0.14) return null;
    // the eaten end is a horn again, not a fang
    if (eat > 0 and share < eat + 0.14) return null;
    // the last ones to be struck are the last to go
    const gone = aged(8, .{ 0, 0, 0, 0.25, 0.6, 0.95, 1.3, 1.6 }, moon);
    const kept = std.math.clamp(1.3 + share * 0.4 - gone, 0, 1);
    const long = (width(moon, share) * how.long - rim) * kept;
    if (long < 2) return null;
    const u = (spot.deep - rim) / long;
    if (u > 1) return null;
    const across = (phase - @floor(phase) - 0.5) * 2;
    if (@abs(across) > how.broad * (1 - std.math.pow(f64, u, 1.5))) return null;
    const white = aged(8, .{ 1, 0.1, 0, -0.2, -0.5, -1, -1, -1 }, moon);
    if (across < white) return ramp[0];
    return ramp[if (moon.age * 2 > moon.life) 2 else 1];
}

fn dark(level: usize, moon: Moon, spot: Spot) ?kit.Color {
    if (spot.deep < nub) return null;
    const ramp = cutout.ramps[level];
    const eat = aged(8, .{ 0, 0, 0, 0, 0.1, 0.26, 0.46, 0.7 }, moon);
    const wide = eaten(moon, spot, eat);
    if (wide == 0 or spot.deep > wide) return null;
    const rim = if (moon.fat) aged(8, .{ 3.6, 3, 2.6, 2.4, 2, 1.8, 1.4, 1 }, moon) else 1.6;
    if (spot.deep < rim) return ramp[@intFromBool(moon.age + 1 >= moon.life)];
    if (spot.deep < rim + 1) return ramp[1];
    const torn = if (moon.fat)
        aged(8, .{ 0, 0, 0, 0.3, 0.6, 0.85, 1, 1 }, moon)
    else
        aged(4, .{ 0, 0, 0.4, 0.9 }, moon);
    const cell: usize = @intFromFloat((spot.run + 60) / 5);
    const lane: usize = @intFromFloat(spot.deep / 2);
    if (kit.noise(cell + moon.seed, lane * 3) * 0.6 + 0.4 * (spot.deep / wide) > 1.05 - torn) {
        return null;
    }
    // the light comes back: a white moon in the black one
    if (level == 1 and moon.fat and wide > 8) {
        const from = rim + (wide - rim) * 0.42;
        const u = (spot.deep - from) / ((wide - rim) * 0.36);
        if (u >= 0 and u <= 1) return ramp[@intFromBool(u > 0.7)];
    }
    return .ink;
}
