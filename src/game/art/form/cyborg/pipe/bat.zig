//! the pipe as a bat: its way through the air, the ball it sends off and the air torn behind it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const pipe_glass = @import("glass.zig");
const pipe_gilding = @import("gilding.zig");
const whip = @import("whip.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// flat round before him, up from pipe_glass.below, down from over his head
pub const Way = enum { flat, rise, chop };

/// the pipe through its half circle, a bright edge and a dark belly, the level's thread in it
pub fn swing(s: anytype, age: usize, way: Way) void {
    if (age > 3) return;
    const chops = way == .chop;
    const rising = way == .rise;
    const round = rising or chops;
    const low: f64 = if (rising) 125 else 172;
    const first: f64 = if (chops) -150 else low;
    const level: f64 = if (chops) 14 else 0;
    const last: f64 = if (rising) -62 else level;
    const reach: f64 = if (round) 18 else 15;
    const veins = pipe_gilding.threads(s.level, 0);
    // facing down or up the flat round turns with him, an upright one is seen from its edge
    const across = s.ahead[1] == 0;
    const turned: f64 = if (across or round) 0 else 90 * s.ahead[1];
    var u: f64 = 0.25 * float(age);
    while (u < 1) : (u += 0.012) {
        const a = std.math.degreesToRadians(first + (last - first) * u + turned);
        const wide = 1 + 6 * u * (1 - 0.2 * float(age));
        var r = reach - wide;
        while (r < reach) : (r += 0.5) {
            const out = trig.cos(a) * r;
            const down = trig.sin(a) * r;
            const seen: [2]f64 = if (round) .{
                s.hand[0] + 0.4 * (reach - r) + 0.25 * down,
                s.hand[1] + down + 0.6 * out * s.ahead[1],
            } else .{ s.hand[0] + out * 1.15, s.hand[1] + down * 0.6 };
            const x, const y = if (across) .{
                s.hand[0] - 3 + out * 1.15,
                s.hand[1] + down * @as(f64, if (round) 1 else 0.45),
            } else seen;
            const into = (reach - r) / wide;
            const vein: usize = @intFromFloat(@max(0, (into - 0.5) * 4));
            const belly: Color = if (u > 0.5) .sky else .blue;
            const under = if (into > 0.5 and vein < veins.len and wide > 3) veins[vein] else belly;
            s.layer.put(x, y, if (into < 0.45 and age < 2) .snow else under);
        }
    }
    s.layer.lay(s.c, .navy, s.ground + pipe_glass.below);
}

/// where steel meets glass
pub fn touch(s: anytype, at: [2]f64, age: usize, heat: f64) void {
    if (age > 2) return;
    const leaves = pipe_gilding.leaves(s.level, heat);
    cyborg_ink.burst(s.layer, at, age, 4, 8, leaves.colors);
    s.layer.lay(s.c, leaves.edge, s.ground + pipe_glass.below);
}

/// torn strips of air behind a batted ball, one more a level
pub fn wake(s: anytype, at: [2]f64, r: f64, far: f64, heat: f64) void {
    if (far < 4) return;
    const ramp = pipe_glass.ramp_of(heat);
    const veins = pipe_gilding.threads(s.level, heat);
    const across = s.ahead[1] == 0;
    const lanes = [4]f64{ -0.62, 0.55, -0.05, 0.25 };
    for (lanes[0 .. 1 + s.level], 0..) |side, k| {
        const tail = @min(34, far) * (1 - 0.18 * float(k));
        const back = r * 0.6;
        const from = at[0] - back;
        const lane = at[1] + side * r;
        const behind = [2][2]f64{
            whip.placed(s.ahead, at, -back - tail, side * r, 0),
            whip.placed(s.ahead, at, -back, side * r, 0),
        };
        const tone = if (k >= 2) veins[@min(k - 2, veins.len - 1)] else ramp[1];
        cyborg_ink.bar(
            s.layer,
            if (across) .{ from - tail, lane } else behind[0],
            if (across) .{ from, lane } else behind[1],
            0.8,
            3,
            &.{ if (k < 2) ramp[0] else tone, tone },
        );
    }
    pipe_glass.tear(s.layer, 0.26, s.t);
    s.layer.lay(s.c, ramp[3], s.ground);
}

pub const Ball = struct {
    at: [2]f64,
    r: f64,
    // wider than high above 1
    flat: f64 = 1,
    roll: f64 = 0,
};

pub fn ball(s: anytype, how: Ball, heat: f64, neck: ?[2]f64) void {
    // its shade shrinks and thins the higher it hangs
    const high = @max(0, s.ground + 1 - how.r - how.at[1]);
    const thin = 0.85 - 0.012 * high;
    cyborg_ink.oval(s.c, how.at[0], s.ground + 1, how.r * thin, 1, .navy, if (high < 4) 1 else 0.5);
    pipe_glass.ball(s, &.{.{
        .at = how.at,
        .rx = how.r * how.flat,
        .ry = how.r / how.flat,
        .roll = how.roll,
    }}, heat, neck);
}
