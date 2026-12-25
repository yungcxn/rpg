//! level 3: black iron with hot seams that breathe, a sea beast's skull of pale steel for a mouth

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const trig = @import("engine:trig.zig");
const Px = @import("Px.zig");
const barrel = @import("../barrel.zig");
const Color = palette.Color;

loads: u2,
fresh: bool,
jaws: f64,
upper: [2]f64,
lower: [2]f64,
// the seams' heat without their wave, and where that wave is
heat: f64,
wave: f64,
eyes_burn: bool,

const Croc = @This();

/// u of the jaws' joint
pub const hinge = 21;
const spots = barrel.spots[2];
const bands = [3][3]Color{
    .{ .snow, .snow, .sky }, .{ .sky, .sky, .blue }, .{ .sand, .red, .red },
};
const tooth = 3.4;

pub fn of(gun: barrel.Gun) Croc {
    const upper = std.math.degreesToRadians(-24 * gun.jaws);
    const lower = std.math.degreesToRadians(30 * gun.jaws);
    const now = cyborg_ink.float(gun.t);
    return .{
        .loads = gun.loads,
        .fresh = gun.fresh,
        .jaws = gun.jaws,
        .upper = .{ trig.cos(upper), trig.sin(upper) },
        .lower = .{ trig.cos(lower), trig.sin(lower) },
        .heat = (0.5 + 0.5 * trig.sin(now * 0.13)) * 0.5 + gun.glow * 0.8 +
            0.1 * cyborg_ink.float(gun.loads),
        .wave = now * 0.2,
        .eyes_burn = gun.glow > 0 or gun.loads > 0,
    };
}

pub fn room(beast: Croc) Px.Room {
    // the lower jaw falls as they open
    return .{
        .behind = -15,
        .ahead = 36.5,
        .over = -13.2,
        .under = 6.5 + 4.5 * beast.jaws,
    };
}

pub fn at(beast: Croc, u: f64, v: f64) ?Px {
    if (u > -15 and u < -7) if (tail(u, v)) |px| return px;
    if (u > hinge - 7) if (beast.skull(u - hinge, v)) |px| return px;
    if (u < -7 or u > hinge + 1) return null;
    const half = 4.5 + 0.04 * (u + 7) - @as(f64, if (u < -5.5) 1.4 else 0);
    for (spots, bands, 0..) |spot, band, i| {
        if (u < spot or u >= spot + 3.6 or @abs(v) >= half + 1) continue;
        if (i >= beast.loads) {
            if (v < 1.4 - half) return .lit(.blue);
            return .lit(if (u > spot + 1 and u < spot + 2.6) .ink else .navy);
        }
        if (beast.fresh and i + 1 == beast.loads) return .hot(.snow);
        return .lit(band[Px.lane(v, -1.5, 2)]);
    }
    if (@abs(v) > half) return null;
    const along: i32 = @intFromFloat(@trunc(u));
    const seam = seams.at(u);
    if (@abs(v - seam) < 0.7) return .hot(beast.seam_at(u));
    const vein = @abs(v + 2.6 - seam * 0.4) < 0.6 and @mod(along, 7) < 3;
    if (@abs(v - seam) < 1.5 or vein) return .hot(.red);
    if (v < 1 - half and @mod(along, 5) < 2) return .lit(.sky);
    return .lit(if (v < 1.9 - half) .blue else .navy);
}

// how far off its middle the hot seam runs, read between 32 points a px
const seams = struct {
    const steps = 32;
    const table: [(hinge + 9) * steps + 1]f32 = blk: {
        @setEvalBranchQuota(100_000);
        var out: [(hinge + 9) * steps + 1]f32 = undefined;
        for (&out, 0..) |*off, i| {
            const u = @as(f64, @floatFromInt(i)) / steps - 7;
            off.* = @floatCast(1.7 * @sin(u * 0.75 + 1) + 0.6);
        }
        break :blk out;
    };

    fn at(u: f64) f64 {
        const place = (u + 7) * steps;
        const step: usize = @intFromFloat(place);
        const share = place - cyborg_ink.float(step);
        return table[step] + (table[step + 1] - table[step]) * share;
    }
};

fn seam_at(beast: Croc, u: f64) Color {
    const heat = trig.sin(u * 0.35 - beast.wave) * 0.5 + beast.heat;
    if (heat > 0.8) return if (heat > 1.25) .snow else .sand;
    return if (heat > 0.35) .orange else .red;
}

// curled up behind, a barb at the end
fn tail(u: f64, v: f64) ?Px {
    const middle = -0.06 * (u + 7) * (u + 7);
    const half = if (u > -12.5) 1.2 else 2.4 - (-12.5 - u);
    if (@abs(v - middle) >= half) return null;
    return .lit(if (v < middle) .blue else .navy);
}

// `a` px along from the joint
fn skull(beast: Croc, a: f64, v: f64) ?Px {
    if (beast.upper_jaw(
        a * beast.upper[0] + v * beast.upper[1],
        -a * beast.upper[1] + v * beast.upper[0],
    )) |px| return px;
    const under = v - 1.6;
    if (lower_jaw(
        a * beast.lower[0] + under * beast.lower[1],
        -a * beast.lower[1] + under * beast.lower[0],
    )) |px| return px;
    // the fire in its throat
    if (a < 0 or a >= 9 or beast.jaws <= 0.15) return null;
    if (@abs(v - 0.6) >= a * 0.5 * beast.jaws + 0.6) return null;
    if (a < 3) return .hot(.snow);
    return .hot(if (a < 6) .sand else .orange);
}

fn upper_jaw(beast: Croc, x: f64, y: f64) ?Px {
    if (x > -9 and x < 3) {
        // the horns, swept back
        const middle = -8.2 - 0.05 * (3 - x) * (3 - x) + 0.5 * @max(0, -x - 5);
        if (@abs(y - middle) < 0.5 + (x + 9) * 0.13) return .lit(if (y < middle) .snow else .sky);
    }
    if (x <= -2 or x >= 15) return null;
    const snout = if (x < 10) @max(0, x - 4) * 0.42 else 2.5 - (x - 10) * 0.35;
    const top = -8.4 + snout + 1.8 * @max(0, x - 13);
    if (y >= top and y < 0) {
        if (x >= 3 and x < 6.4 and y > -5.6 and y < -3.2) {
            if (beast.eyes_burn) return .hot(.snow);
            return .hot(if (x > 4.4) .sand else .red);
        }
        if (x >= 2 and x < 7.4 and y > -6.6 and y < -2.4) return .lit(.ink);
        const nostril = y < top + 2.2 and y > top + 0.7;
        if (x > 11.4 and x < 13 and nostril) return .lit(.ink);
        if (y < top + 2.6) return .lit(.snow);
        return .lit(if (y < -1.4) .sky else .blue);
    }
    const bites = x > 2 and y >= 0 and y < 2.7 and cyborg_ink.wrap(x, tooth) < 2.1 - y * 0.7;
    return if (bites) .lit(.snow) else null;
}

fn lower_jaw(x: f64, y: f64) ?Px {
    if (x <= -3 or x >= 13) return null;
    const low = 4.6 - @max(0, x) * 0.16;
    if (y >= 0 and y < low) {
        if (y < 1.5) return .lit(.sky);
        return .lit(if (y < low - 1.2) .blue else .navy);
    }
    const bites = x > 3 and y > -2.4 and y < 0 and
        cyborg_ink.wrap(x + 1.7, tooth) < 1.9 + y * 0.7;
    return if (bites) .lit(.snow) else null;
}
