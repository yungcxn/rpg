//! the saber of light in his fist: dark hilt, white core, one edge colour, a point

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");

const float = kit.float;
const floor = kit.ground - 1;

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

fn tone_at(held: Held, cut: Cut, along: f64, across: f64) ?kit.Color {
    const ramp = cutout.ramps[held.level];
    if (along < -2.5) return null;
    if (along < hilt) {
        // the emitter's rim is the one bright thing on it
        if (along > hilt - 1.2 and @abs(across) < cut.root + cut.guard) return ramp[1];
        return if (@abs(across) < 0.6 + 0.2 * float(held.level)) .ink else null;
    }
    const long = held.long + cut.more + held.ahead - hilt;
    const u = (along - hilt) / long;
    if (u > 1) return null;
    const swell: f64 = if (held.struck) 0.6 else 0;
    // it leaves the hilt narrow, two px on it has its breadth
    const neck = @min(1, 0.55 + (along - hilt) / 4);
    const half = (cut.root + swell) * neck * (1 - std.math.pow(f64, u, cut.full));
    const side = @abs(across);
    if (side > @max(half, 0.5)) return null;
    if (held.struck) return ramp[0];
    return if (side <= @max(0.4, half * cut.core)) ramp[0] else ramp[1];
}

pub fn draw(c: Canvas, layer: Canvas, held: Held) void {
    var cut = cuts[held.level];
    cut.root *= (1 + held.grown) / 2;
    const hand = [2]f64{ @round(held.hand[0]), @round(held.hand[1]) };
    const unit = kit.polar(.{ 0, 0 }, held.angle, 1);
    const flip: f64 = if (unit[0] - unit[1] < 0) -1 else 1;
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const dx = float(x) - hand[0];
        const dy = float(y) - hand[1];
        const across = (dy * unit[0] - dx * unit[1]) * flip;
        const tone = tone_at(held, cut, dx * unit[0] + dy * unit[1], across) orelse continue;
        layer.put(float(x), float(y), tone);
    };
    kit.lay(c, layer, cutout.ramps[held.level][3], floor);
}
