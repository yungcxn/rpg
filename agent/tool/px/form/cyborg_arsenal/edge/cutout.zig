//! the impact shapes: straight spikes out of one point, a foe in two tones, its plates

const std = @import("std");
const cyborg_drawn = @import("cyborg_drawn");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const HitReel = @import("HitReel.zig");

const float = kit.float;

pub const ramps = cyborg_drawn.impact.ramps;

pub const Spikes = struct {
    n: usize = 8,
    long: f64,
    // the longest two lie along this
    aim: f64,
    wide: f64 = 3,
    // hollow up to here, a share of each spike
    from: f64 = 0,
    seed: usize = 0,
    // on the grass: 0.5
    flat: f64 = 1,
    short: f64 = 0.42,
    // px below the foot line it may reach: what stands up ends on the grass, edge and all
    sinks: f64 = -1,
};

fn drawn(s: Spikes) cyborg_drawn.impact.Spikes {
    return .{
        .n = s.n,
        .long = s.long,
        .aim = s.aim,
        .wide = s.wide,
        .from = s.from,
        .seed = s.seed,
        .flat = s.flat,
        .short = s.short,
        .floor = kit.ground + s.sinks,
    };
}

pub fn spikes(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color) void {
    cyborg_drawn.impact.spikes(c, at, drawn(s), color);
}

/// ink round the spikes, then the spikes
pub fn stamp(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color, edge: kit.Color) void {
    cyborg_drawn.impact.stamp(c, at, drawn(s), color, edge);
}

/// the foe printed: its lines in one tone, its body in the other
pub fn print(c: Canvas, layer: Canvas, body: kit.Color, lines: kit.Color) void {
    for (layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const line = index == @backingInt(kit.Color.ink) or index == @backingInt(kit.Color.snow);
        c.set(i % layer.w, i / layer.w, if (line) lines else body);
    }
}

pub const plates = cyborg_drawn.impact.plates;

pub fn plate(c: Canvas, x: f64, y: f64, turn: usize, big: bool, tone: kit.Color) void {
    cyborg_drawn.impact.plate(c, x, y, turn, big, tone);
}

pub const Scatter = struct {
    n: usize,
    aim: f64,
    fan: f64 = 50,
    speed: f64 = 3,
    rest: f64 = 14,
};

/// bits of the shell off a blow: they fly, hop once, lie and shrink
pub fn scatter(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Scatter) void {
    cyborg_drawn.impact.scatter(c, at, age, seed, .{
        .n = how.n,
        .aim = how.aim,
        .fan = how.fan,
        .speed = how.speed,
        .rest = how.rest,
        .ground = kit.ground,
    });
}

pub fn age_of(bite: HitReel.Bite, t: usize) ?usize {
    return kit.since(t, bite.at);
}

/// what lies there goes to pieces: chunks drop out of it from the top, frame by frame
pub fn crumble(layer: Canvas, gone: usize) void {
    const part = float(gone + 1) / 7;
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const high = std.math.clamp((kit.ground - float(y)) / 12, 0, 1);
        const cell = form_fx.noise(x / 3 + 11, (y + x / 3) / 3);
        if (cell * 0.75 + 0.25 * (1 - high) < part) layer.px[y * layer.w + x] = 0;
    };
}

pub const crumbles = 6;
