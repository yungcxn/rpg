//! a living man's breath: it leaves him and does not stop where it should, it is torn in again

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "breath.sigh", .make = sigh },
    .{ .name = "breath.gasp", .make = gasp },
};

// metres of a man's throat
const throat = 0.17;

// what a mouth lets through: hz as it starts, as it ends, how loud
const Mouth = struct { from: [4]f32, to: [4]f32, louds: [4]f32 };
const closes: Mouth = .{
    .from = .{ 760, 1240, 2550, 3500 },
    .to = .{ 380, 860, 2250, 3200 },
    .louds = .{ 1.2, 0.9, 0.5, 0.22 },
};
const opens: Mouth = .{
    .from = .{ 360, 820, 2250, 3150 },
    .to = .{ 860, 1620, 2700, 3700 },
    .louds = .{ 1.1, 1.1, 0.7, 0.3 },
};

fn along(a: f32, b: f32, share: f32) f32 {
    return a + (b - a) * std.math.clamp(share, 0, 1);
}

/// let out: the open mouth closes to nothing, a little voice at its start only
/// numbers: seconds, metres of throat, voice 0 to 1, catches in it
fn sigh(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.6);
    const size = throat / ask.number(1, throat);
    const voice = ask.number(2, 0.3);
    const catches = ask.number(3, 2);
    var rng = stuff.for_his_change(ask);
    const out = try signal.silence(ask.gpa, long);
    var mouth: [4]signal.Filter = @splat(.{});
    var gust: signal.Filter = .{};
    var dull: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const k = now / long;
        const push = @min(1, now / 0.05) * std.math.pow(f32, 1 - k, 0.8);
        const held = 1 - 0.55 * std.math.pow(f32, @max(0, signal.sine(k * catches)), 6);
        const wanders = @max(0.3, 1 + 7 * gust.next(signal.white(&rng), 11, 0.8).low);
        const before = phase;
        const own = (118 - 34 * k) * (1 + 0.05 * wanders);
        const pulse: f32 = if (signal.turn(&phase, own) < before) 9 else 0;
        const spoken = pulse * voice * @exp(-k * 7);
        const air = (signal.white(&rng) * 0.55 * wanders + spoken) * push * held;
        var heard: f32 = 0;
        for (&mouth, closes.from, closes.to, closes.louds) |*band, a, b, loud| {
            heard += band.next(air, along(a, b, k * 1.15) * size, 4).band * loud;
        }
        sample.* = dull.next(heard, along(5200, 1500, k), 0.7).low;
    }
    return dice.finished(out, 0.004, 0.08);
}

/// the first air after a long time: it climbs, the throat rasps on it, it hits its end
/// numbers: seconds, metres of throat, how much voice is dragged along 0 to 1
fn gasp(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const size = throat / ask.number(1, throat);
    const voice = ask.number(2, 0.4);
    var rng = stuff.for_his_change(ask);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var mouth: [4]signal.Filter = @splat(.{});
    var gust: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const k = @min(1, now / long);
        const push = std.math.pow(f32, k, 0.9) * std.math.clamp((long - now) / 0.02 + 1, 0, 1);
        const wanders = @max(0.25, 1 + 9 * gust.next(signal.white(&rng), 23, 0.8).low);
        const before = phase;
        const slips = signal.turn(&phase, 92 + 150 * k * k) < before;
        const pulse: f32 = if (slips) 9 * dice.between(&rng, 0.2, 1) else 0;
        const spoken = pulse * voice * (0.3 + 0.7 * k);
        const air = (signal.white(&rng) * 0.6 * wanders + spoken) * push;
        var heard: f32 = 0;
        for (&mouth, opens.from, opens.to, opens.louds) |*band, a, b, loud| {
            heard += band.next(air, along(a, b, k) * size, 4.5).band * loud;
        }
        sample.* = heard;
    }
    return dice.finished(out, 0.003, 0.012);
}
