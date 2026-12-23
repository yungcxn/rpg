//! the pipe as a bat: its way through the air, the ball it sends off and the air torn behind it

const std = @import("std");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const glass = @import("glass.zig");
const gilding = @import("gilding.zig");

const float = kit.float;
const ground = kit.ground;
const Scene = glass.Scene;

const chop = 8;
const rise = 6;

/// the pipe through its half circle, a bright edge and a dark belly, the level's thread in it
pub fn swing(s: Scene, age: usize) void {
    if (age > 3) return;
    const chops = s.pose.frame == chop;
    const rising = s.pose.frame == rise;
    const round = rising or chops;
    const low: f64 = if (rising) 125 else 172;
    const first: f64 = if (chops) -150 else low;
    const level: f64 = if (chops) 14 else 0;
    const last: f64 = if (rising) -62 else level;
    const reach: f64 = if (round) 18 else 15;
    const veins = gilding.threads(s.level, 0);
    var u: f64 = 0.25 * float(age);
    while (u < 1) : (u += 0.012) {
        const a = std.math.degreesToRadians(first + (last - first) * u);
        const wide = 1 + 6 * u * (1 - 0.2 * float(age));
        var r = reach - wide;
        while (r < reach) : (r += 0.5) {
            const x = s.hand[0] - 3 + @cos(a) * r * 1.15;
            const y = s.hand[1] + @sin(a) * r * @as(f64, if (round) 1 else 0.45);
            const into = (reach - r) / wide;
            const vein: usize = @intFromFloat(@max(0, (into - 0.5) * 4));
            const belly: kit.Color = if (u > 0.5) .sky else .blue;
            const under = if (into > 0.5 and vein < veins.len and wide > 3) veins[vein] else belly;
            s.layer.put(x, y, if (into < 0.45 and age < 2) .snow else under);
        }
    }
    kit.lay(s.c, s.layer, .navy, 63);
}

/// where steel meets glass
pub fn touch(s: Scene, at: [2]f64, age: usize, heat: f64) void {
    if (age > 2) return;
    const leaves = gilding.leaves(s.level, heat);
    kit.burst(s.layer, at, age, 4, 8, leaves.colors);
    kit.lay(s.c, s.layer, leaves.edge, 63);
}

/// torn strips of air behind a batted ball, one more a level
pub fn wake(s: Scene, at: [2]f64, r: f64, far: f64, heat: f64) void {
    if (far < 4) return;
    const ramp = glass.ramp_of(heat);
    const veins = gilding.threads(s.level, heat);
    const lanes = [4]f64{ -0.62, 0.55, -0.05, 0.25 };
    for (lanes[0 .. 1 + s.level], 0..) |side, k| {
        const tail = @min(34, far) * (1 - 0.18 * float(k));
        const tone = if (k >= 2) veins[@min(k - 2, veins.len - 1)] else ramp[1];
        kit.bar(
            s.layer,
            .{ at[0] - r * 0.6 - tail, at[1] + side * r },
            .{ at[0] - r * 0.6, at[1] + side * r },
            0.8,
            3,
            &.{ if (k < 2) ramp[0] else tone, tone },
        );
    }
    kit.tear(s.layer, 0.26, s.t);
    kit.lay(s.c, s.layer, ramp[3], ground);
}

pub const Ball = struct {
    at: [2]f64,
    r: f64,
    // wider than high above 1
    flat: f64 = 1,
    roll: f64 = 0,
};

pub fn ball(s: Scene, how: Ball, heat: f64, neck: ?[2]f64) void {
    // its shade shrinks and thins the higher it hangs
    const high = @max(0, ground + 1 - how.r - how.at[1]);
    const thin = 0.85 - 0.012 * high;
    form_fx.oval(s.c, how.at[0], ground + 1, how.r * thin, 1, .navy, if (high < 4) 1 else 0.5);
    glass.ball(s, &.{.{
        .at = how.at,
        .rx = how.r * how.flat,
        .ry = how.r / how.flat,
        .roll = how.roll,
    }}, heat, neck);
}
