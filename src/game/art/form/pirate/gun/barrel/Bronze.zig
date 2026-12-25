//! level 2: a long bronze gun, wide rings, a rim, two leaping dolphins to lift it by

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const number = @import("../../../../base/number.zig");
const trig = @import("engine:trig.zig");
const Px = @import("Px.zig");
const barrel = @import("../barrel.zig");
const Color = palette.Color;

loads: u2,
fresh: bool,
// -1: the dolphins hang under it
over: f64,
// u of the light that runs along it
light: f64,
// the touch hole is alight
sparks: bool,

const Bronze = @This();

const spots = barrel.spots[1];
const belly = 6;
const dolphins = [2]f64{ 4, 11.5 };
const bands = [2][3]Color{ .{ .snow, .snow, .sky }, .{ .sky, .sky, .blue } };

pub fn of(gun: barrel.Gun) Bronze {
    // 0.8 px a frame over 60 px
    const runs = 75;
    return .{
        .loads = gun.loads,
        .fresh = gun.fresh,
        .over = if (gun.hangs) -1 else 1,
        .light = cyborg_ink.float(gun.t % runs) * 0.8 - 6,
        .sparks = gun.t / 4 % 3 == 0 or gun.glow > 0,
    };
}

pub fn room(bronze: Bronze) Px.Room {
    const handles = 10.5;
    return .{
        .behind = -11,
        .ahead = 27,
        .over = if (bronze.over > 0) -handles else -belly,
        .under = if (bronze.over > 0) belly else handles,
    };
}

pub fn at(bronze: Bronze, u: f64, v: f64) ?Px {
    if (u < -7) {
        const knob = (u + 9) * (u + 9) + v * v < 2.3 * 2.3;
        if (!knob or u <= -11) return null;
        return .lit(if (v < -0.3) .sand else .orange);
    }
    if (u > 27) return null;
    if (v * bronze.over < -3) for (dolphins) |tail| {
        const k = (u - tail) / 6.5;
        if (k < 0 or k > 1) continue;
        if (bronze.dolphin(k, v)) |px| return px;
    };
    const half = 4.7 - 0.05 * (u + 7) + @max(0, u - 22) * 0.42;
    for (spots, bands, 0..) |spot, band, i| {
        if (u < spot or u >= spot + 4 or @abs(v) >= half + 0.9) continue;
        if (i >= bronze.loads) return .lit(if (v > 1) .wine else .rust);
        if (bronze.fresh and i + 1 == bronze.loads) return .hot(.snow);
        return .lit(band[Px.lane(v, -1, 1.6)]);
    }
    const ring = (u >= -6 and u < -4) or u > 25.4;
    if (@abs(v) > half + @as(f64, if (ring) 0.8 else 0)) return null;
    if (@abs(u + 2.5) < 1.1 and v < 1.4 - half) return .hot(if (bronze.sparks) .snow else .red);
    if (@abs(u - bronze.light) < 1.4 and v < 2) return .lit(.snow);
    if (v < 2.4 - half or (ring and v < 1)) return .lit(.sand);
    return .lit(if (v < 1.4) .orange else .rust);
}

// a thick head ahead, an arched back, its tail turned up behind; `k` 0 to 1 from tail to head
fn dolphin(bronze: Bronze, k: f64, v: f64) ?Px {
    const tail: f64 = if (k < 0.16) 1.6 else 0;
    const middle = (-5.2 - 3.4 * number.power(0.8, trig.sin(k * std.math.pi)) - tail) *
        bronze.over;
    if (@abs(v - middle) >= 0.8 + k * 0.9) return null;
    if (k > 0.78 and k < 0.9 and v < middle) return .lit(.snow);
    return .lit(if (v < middle + 0.3) .sky else .blue);
}
