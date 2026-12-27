//! his dash heard: his shadow shuts over him, his air passes the ear, a coat full of sea comes up

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../captain/dice.zig");
const rested = @import("../captain/rested.zig");
const himself_drawn = @import("drawn.zig");
const himself_grit = @import("grit.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Curve = Throat.Curve;
const between = dice.between;

pub const makers = [_]Maker{
    .{ .name = "dash.plunge", .make = plunge },
    .{ .name = "dash.drowned", .make = drowned },
    .{ .name = "dash.surface", .make = surface },
};

// the way a sea breaks up: never even, gusts on gusts
const Churn = struct {
    slow: signal.Filter = .{},
    fast: signal.Filter = .{},

    fn next(churn: *Churn, rng: *Rng, depth: f32) f32 {
        const noise = signal.white(rng);
        const swell = churn.slow.next(noise, 13, 0.6).low * 22;
        const spit = churn.fast.next(noise, 95, 0.6).low * 8;
        return @max(0.08, 1 + depth * (swell + spit));
    }
};

const Boil = struct {
    each_second: Curve,
    hz: [2]f32,
    vol: Curve,
    gain: f32,
};

// a crowd of bubbles, sizes between two hz, great ones rare
fn boil(out: Samples, rng: *Rng, is: Boil) void {
    const long = signal.seconds_at(out.len);
    var now: f32 = 0;
    while (now < long) {
        const hz = dice.spread(rng, is.hz[0], is.hz[1]);
        const loud = is.gain * Throat.at(is.vol, now) * signal.chance(rng) *
            @sqrt(is.hz[0] / hz);
        if (loud > 0.001) himself_grit.bubble(out, now, hz, loud, 0.02, 2.2);
        now += signal.wait(rng, @max(Throat.at(is.each_second, now), 2));
    }
}

/// the ground is not there: he is gone to the hat, it shuts over him
/// numbers: hz of the hole | seconds
fn plunge(ask: Ask) Error!Samples {
    const hole, const long = ask.numbers[0..2].*;
    var rng = himself_drawn.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    himself_grit.puff(out, &rng, .{
        .hz = .{ 1500, 420 },
        .q = 0.55,
        .front = 0.0012,
        .long = 0.045,
        .gain = 1.9,
    });
    const shuts: f32 = 0.05;
    var pulled: signal.Filter = .{};
    var shut: signal.Filter = .{};
    var churn: Churn = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(1, now / shuts);
        const draws = if (now < shuts) share else signal.decay(now - shuts, 0.03);
        const air = pulled.next(signal.white(&rng), 1100 - 640 * share, 1.2).band;
        const walls = shut.next(signal.white(&rng), hole * 1.9, 0.7).band;
        sample.* += air * draws * churn.next(&rng, 0.5) * 0.9 +
            walls * share * signal.decay(now - shuts, 0.24) * 1.7;
    }
    for ([_]f32{ 1, 1.27, 1.7, 2.2, 3.1, 4.3 }, 0..) |ratio, k| {
        const at = shuts + 0.014 * @as(f32, @floatFromInt(k)) * between(&rng, 0.6, 1.4);
        const own = hole * ratio * between(&rng, 0.94, 1.06);
        himself_grit.bubble(out, at, own, 0.8 / ratio, 0.02, 2.6);
    }
    boil(out[signal.samples_in(shuts)..], &rng, .{
        .each_second = &.{ .{ 0, 420 }, .{ long, 60 } },
        .hz = .{ 260, 1500 },
        .vol = &.{ .{ 0, 1 }, .{ long * 0.8, 0 } },
        .gain = 0.4,
    });
    return himself_drawn.rested(out, 0.0003, 0.04);
}

/// down there while the hat goes on: water shut over the ear, his air going up past it, and over
/// it, thin, the brim
/// numbers: seconds | hz where the water shuts the ear
fn drowned(ask: Ask) Error!Samples {
    const long, const shut = ask.numbers[0..2].*;
    var rng = himself_drawn.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    const way: Curve = &.{ .{ 0, 0 }, .{ long * 0.25, 0.9 }, .{ long * 0.75, 1 }, .{ long, 0.35 } };
    var rush: signal.Filter = .{};
    var churn: Churn = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const water = rush.next(signal.white(&rng), shut * 0.62, 0.8).band;
        sample.* = 1.6 * water * Throat.at(way, now) * churn.next(&rng, 0.4);
    }
    const thickens: Curve = &.{ .{ 0, 70 }, .{ long, 110 } };
    boil(out, &rng, .{ .each_second = thickens, .hz = .{ 210, 900 }, .vol = way, .gain = 1.1 });
    var ear: signal.Filter = .{};
    for (out) |*sample| sample.* = ear.next(sample.*, shut * 2.2, 0.8).low;
    var cuts: signal.Filter = .{};
    var thins: signal.Filter = .{};
    var edge: Churn = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const cut = cuts.next(signal.white(&rng), 2500, 1.1).band;
        const brim = thins.next(cut, 1500, 0.7).high;
        sample.* += 0.3 * brim * Throat.at(way, now) * edge.next(&rng, 0.75);
    }
    return himself_drawn.rested(out, 0.01, 0.03);
}

/// the ear is out of the water at once, a coat full of sea runs off him and patters into what
/// shuts below
/// numbers: seconds | how heavy it pours 0 to 1
fn surface(ask: Ask) Error!Samples {
    const long, const pours = ask.numbers[0..2].*;
    var rng = himself_drawn.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var crown: [2]signal.Filter = @splat(.{});
    var coat: signal.Filter = .{};
    var churn: [2]Churn = @splat(.{});
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const noise = signal.white(&rng);
        const opens = 480 + 6200 * @min(1, now / 0.045) * @exp(-now / 0.13);
        const burst = @min(1, now / 0.012) * signal.decay(@max(0, now - 0.03), 0.2);
        const white = crown[1].next(crown[0].next(noise, opens, 0.7).low, 240, 0.6).high;
        const off = @min(1, now / 0.07) * std.math.pow(f32, 1 - share, 1.6);
        const strands = coat.next(noise, 2100 - 900 * share, 0.6).band;
        sample.* = 1.5 * white * burst * churn[0].next(&rng, 0.4) +
            0.55 * pours * strands * off * churn[1].next(&rng, 0.9);
    }
    // he pushes the water up before him: it breaks where the hat was
    for ([_]f32{ 1, 1.44, 2.1 }, 0..) |ratio, k| {
        const at = 0.008 + 0.012 * @as(f32, @floatFromInt(k));
        const own = 175 * ratio * between(&rng, 0.94, 1.06);
        himself_grit.bubble(out, at, own, 0.6 / ratio, 0.05, 3);
    }
    boil(out, &rng, .{
        .each_second = &.{ .{ 0, 500 }, .{ long * 0.5, 170 }, .{ long, 26 } },
        .hz = .{ 420, 2900 },
        .vol = &.{ .{ 0, 0.7 }, .{ long * 0.3, 1 }, .{ long, 0.4 } },
        .gain = 0.5,
    });
    return himself_drawn.rested(out, 0.0008, 0.06);
}

test "he goes under, runs below and comes up, each at rest at its ends" {
    try rested.check(&makers, &.{
        .{ "dash.plunge", &.{ 150, 0.3 } },
        .{ "dash.drowned", &.{ 0.3, 420 } },
        .{ "dash.surface", &.{ 0.42, 0.8 } },
    });
}
