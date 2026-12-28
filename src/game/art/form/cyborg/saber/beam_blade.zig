//! the saber of light in his fist: dark hilt, white core, one edge colour, a point

const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const impact = @import("impact.zig");
const curve = @import("curve.zig");

const float = cyborg_ink.float;
const Color = palette.Color;

const Cut = struct {
    // px over the reach of the bite, half the root's width
    more: f64,
    root: f64,
    // how full it stays towards the point: 1 a wedge, 4 a bar with a tip
    full: f64,
    // the white, a share of half the blade
    core: f64,
    // px the root's guard stands out
    guard: f64 = 0,
};

const cuts = [3]Cut{
    .{ .more = 3, .root = 1.6, .full = 1.5, .core = 0.45 },
    .{ .more = 3, .root = 2.6, .full = 1.5, .core = 0.55, .guard = 1 },
    .{ .more = 3, .root = 3.2, .full = 1.7, .core = 0.55, .guard = 1.5 },
};

pub const Held = struct {
    level: usize,
    hand: [2]f64,
    angle: f64,
    // the bite's reach times the share of the blade that is seen
    long: f64,
    // 0 to 1, a bite just fell: all of it white, a little broader
    struck: bool = false,
    // the dash: the point runs ahead of the blade
    ahead: f64 = 0,
    // the heavy's charge: longer, and broader by half of that
    grown: f64 = 1,
};

const hilt = 3.5;
const swells = 0.6;

/// px the blade is broad to one side at most
pub fn half_of(level: usize, grown: f64) f64 {
    const cut = cuts[level];
    return @max(cut.root * (1 + grown) / 2 + swells, cut.root + cut.guard);
}

fn tone_at(held: Held, cut: Cut, along: f64, across: f64) ?Color {
    const ramp = impact.ramps[held.level];
    if (along < -2.5) return null;
    if (along < hilt) {
        // the emitter's rim is the one bright thing on it
        if (along > hilt - 1.2 and @abs(across) < cuts[held.level].root + cut.guard) {
            return ramp[1];
        }
        return if (@abs(across) < 0.6 + 0.2 * float(held.level)) .ink else null;
    }
    const long = held.long + cut.more + held.ahead - hilt;
    const u = (along - hilt) / long;
    if (u > 1) return null;
    const swell: f64 = if (held.struck) swells else 0;
    // it leaves the hilt narrow, two px on it has its breadth
    const neck = @min(1, 0.55 + (along - hilt) / 4);
    const gone = if (held.level == 2) curve.Of(1.7).of(u) else curve.Of(1.5).of(u);
    const half = (cut.root + swell) * neck * (1 - gone);
    const side = @abs(across);
    if (side > @max(half, 0.5)) return null;
    if (held.struck) return ramp[0];
    return if (side <= @max(0.4, half * cut.core)) ramp[0] else ramp[1];
}

/// on a layer of its own: its edge comes when that one is laid
pub fn paint(layer: anytype, held: Held) void {
    var cut = cuts[held.level];
    cut.root *= (1 + held.grown) / 2;
    const hand = [2]f64{ @round(held.hand[0]), @round(held.hand[1]) };
    const unit = cyborg_ink.polar(.{ 0, 0 }, held.angle, 1);
    const flip: f64 = if (unit[0] - unit[1] < 0) -1 else 1;
    const side = cut.root + cut.guard + 1;
    const point = held.long + cut.more + held.ahead + 1;
    const ends = [2][2]f64{
        .{ -3 * unit[0], -3 * unit[1] }, .{ point * unit[0], point * unit[1] },
    };
    var dy = @floor(@min(ends[0][1], ends[1][1]) - side);
    while (dy <= @max(ends[0][1], ends[1][1]) + side) : (dy += 1) {
        var dx = @floor(@min(ends[0][0], ends[1][0]) - side);
        while (dx <= @max(ends[0][0], ends[1][0]) + side) : (dx += 1) {
            const across = (dy * unit[0] - dx * unit[1]) * flip;
            const tone = tone_at(held, cut, dx * unit[0] + dy * unit[1], across) orelse continue;
            layer.put(hand[0] + dx, hand[1] + dy, tone);
        }
    }
}
