//! the moon round the point of a thrust: one clean outer curve, two horns

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const impact = @import("impact.zig");
const curve = @import("curve.zig");

const float = cyborg_ink.float;
const Color = palette.Color;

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
        const turn = cyborg_ink.polar(.{ 0, 0 }, -moon.tilt, 1);
        const dx = x - moon.at[0];
        const dy = y - moon.at[1];
        const px = dx * turn[0] - dy * turn[1];
        const py = dx * turn[1] + dy * turn[0];
        const tall = if (py < 0) moon.up else moon.down;
        const far = trig.hypot(px, py);
        const rho = trig.hypot(px / moon.ahead, py / tall);
        if (rho < 0.05) return null;
        const angle = std.math.radiansToDegrees(trig.atan2(py / tall, px / moon.ahead));
        const span = moon.to - moon.from;
        const way: f64 = if (span < 0) -1 else 1;
        const along = cyborg_ink.wrap((angle - moon.from) * way + 20, 360) - 20;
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
    return moon.thick * curve.Of(1.15).of(trig.sin(u * std.math.pi));
}

fn aged(comptime n: usize, steps: [n]f64, moon: Moon) f64 {
    const last = float(@max(1, moon.life - 1));
    const at = float(moon.age) / last * float(n - 1);
    const low: usize = @intFromFloat(@min(float(n - 1), at));
    const high = @min(n - 1, low + 1);
    return steps[low] + (steps[high] - steps[low]) * (at - float(low));
}

pub fn draw(layer: anytype, level: usize, moon: Moon, lowest: f64) void {
    if (moon.age >= moon.life) return;
    const far = @max(moon.ahead, moon.up, moon.down) + 1;
    var y = @floor(moon.at[1] - far);
    while (y <= @min(lowest, moon.at[1] + far)) : (y += 1) {
        var x = @floor(moon.at[0] - far);
        while (x <= moon.at[0] + far) : (x += 1) {
            const spot = Spot.of(moon, x, y) orelse continue;
            layer.put(x, y, solid(level, moon, spot) orelse continue);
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

fn solid(level: usize, moon: Moon, spot: Spot) ?Color {
    const ramp = impact.ramps[level];
    const eat = aged(8, .{ 0, 0, 0, 0.06, 0.24, 0.46, 0.66, 0.84 }, moon);
    var wide = eaten(moon, spot, eat);
    if (wide == 0) return null;
    // its inside is torn in teeth that lie along the swing
    const torn = aged(8, .{ 0, 0, 0.1, 0.35, 0.5, 0.6, 0.65, 0.7 }, moon);
    const lane: usize = @intFromFloat(@max(0, spot.deep) / 1.6);
    const tooth = cyborg_ink.noise(lane * 7 + moon.seed, 3) * 7 + spot.run;
    const cell: usize = @intFromFloat(@max(0, tooth) / 7);
    // never through its rim: the horns stay one line
    const rim = @min(wide, 1.6);
    wide = @max(rim, wide * (1 - torn * cyborg_ink.noise(cell + moon.seed, lane + 5)));
    if (spot.deep < nub or spot.deep > wide) return null;
    const white = aged(8, .{ 0.8, 0.5, 0.36, 0.24, 0.16, 0.1, 0, 0 }, moon);
    if (spot.deep < 1 or spot.deep < wide * white) return ramp[0];
    // three horns side by side: two tones, or it is all stripes
    if (level == 2) return ramp[if (moon.age * 2 > moon.life) 2 else 1];
    return if (spot.deep < wide * (white + 0.36)) ramp[1] else ramp[2];
}
