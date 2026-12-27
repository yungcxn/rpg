//! the black water that takes a man and gives the pirate back: it wells up, shuts, bulges, runs off

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../captain/dice.zig");
const wet_grain = @import("../captain/wet_grain.zig");
const rested = @import("../captain/rested.zig");
const himself_drawn = @import("drawn.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const between = dice.between;
const spread = dice.spread;
const knock = wet_grain.knock;

pub const makers = [_]Maker{
    himself_drawn.named("seep", seep),       himself_drawn.named("plunge", plunge),
    himself_drawn.named("bubble", swelling), himself_drawn.named("glug", glug),
    himself_drawn.named("surface", surface), himself_drawn.named("pour", pour),
    himself_drawn.named("drip", drip),       himself_drawn.named("spew", spew),
};

/// a bubble torn as it is made: it rings half as long as a still one; near the air it rises
pub fn bubble(out: Samples, at: f32, hz: f32, gain: f32, rise: f32) void {
    const radius = 3.26 / hz;
    const damping = 14 + 1.7 * (0.13 / radius + 0.0072 * std.math.pow(f32, radius, -1.5));
    var phase: f32 = 0;
    for (after(out, at), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const left = @exp(-damping * now) * @min(1, now * hz * 1.5);
        if (left < 0.002 and now > 0.01) return;
        const swept = hz * (1 + rise * @min(damping * now, 4));
        sample.* += signal.sine(signal.turn(&phase, swept)) * left * gain;
    }
}

fn after(out: Samples, at: f32) Samples {
    return out[@min(signal.samples_in(@max(at, 0)), out.len)..];
}

const Sheet = struct { rise: f32, long: f32, top: f32, rest: f32, gain: f32 };

// a sheet of water in the air and coming down: its top falls
fn sheet(out: Samples, rng: *Rng, at: f32, is: Sheet) void {
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var gust: wet_grain.Gust = .{};
    for (after(out, at), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > is.rise + is.long) return;
        const loud = if (now < is.rise) now / is.rise else signal.decay(now - is.rise, is.long);
        const hz = is.rest + (is.top - is.rest) * @exp(-now / (is.long * 0.22));
        const low = one.next(signal.white(rng), hz, 0.6).low;
        sample.* += two.next(low, 240, 0.6).high * loud * gust.next(rng, 48, 0.55) * is.gain;
    }
}

fn float(count: usize) f32 {
    return @floatFromInt(count);
}

/// it comes up through turf from below
/// numbers: seconds | how much
fn seep(ask: Ask, rng: *Rng) Error!Samples {
    const long, const much = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long + 0.05);
    var now: f32 = 0;
    while (now < long) {
        const share = now / long;
        const hz = spread(rng, 210, 900 - 300 * share);
        const loud = (0.25 + 0.75 * share) * signal.chance(rng);
        bubble(out, now, hz, loud * @sqrt(300 / hz), 0.05);
        knock(out, rng, now, hz * 1.7, 1.2, 0.012, 0.5 * signal.chance(rng));
        now += signal.wait(rng, 25 + 150 * much * share);
    }
    sheet(out, rng, 0, .{
        .rise = long * 0.8,
        .long = long * 0.5,
        .top = 700,
        .rest = 420,
        .gain = 0.3 * much,
    });
    return out;
}

/// a man falls straight through it: slap, crown, the hole shuts over him, and the ear goes under
/// with him: its top is gone in a tenth of a second
/// numbers: seconds | hz it is shut down to
fn plunge(ask: Ask, rng: *Rng) Error!Samples {
    const long, const dark = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long);
    knock(out, rng, 0, 1500, 0.5, 0.03, 2.2);
    knock(out, rng, 0, 420, 0.6, 0.05, 2.4);
    sheet(out, rng, 0.004, .{ .rise = 0.012, .long = 0.22, .top = 6500, .rest = 900, .gain = 1 });
    for ([_]f32{ 128, 171, 214, 290, 402 }, 0..) |hz, k| {
        const late = 0.05 + 0.014 * float(k) * between(rng, 0.7, 1.4);
        bubble(out, late, hz * between(rng, 0.95, 1.06), 0.85 * 128 / hz, 0.03);
        knock(out, rng, late, hz * 3, 0.7, 0.02, 0.7);
    }
    matter.muffle(out, &.{ .{ 0, 9000 }, .{ 0.05, 7000 }, .{ 0.12, dark } });
    // the air he takes down with him leaves his clothes
    var now: f32 = 0.1;
    while (now < long - 0.05) {
        const left = 1 - now / long;
        bubble(out, now, spread(rng, 230, 760), 0.34 * left * signal.chance(rng), 0.06);
        now += signal.wait(rng, 20 + 130 * left);
    }
    signal.ends(out, 0, long * 0.3);
    return out;
}

/// one bubble as wide as a hand comes up, stands, bursts
/// numbers: ms it swells | hz
fn swelling(ask: Ask, rng: *Rng) Error!Samples {
    const swells = ask.number(0, 33) / 1000;
    const hz = ask.number(1, 300);
    const out = try signal.silence(ask.gpa, swells + 0.16);
    bubble(out, swells * 0.1, hz * 0.62, 0.3, 0.1);
    bubble(out, swells, hz, 1, 0.06);
    knock(out, rng, swells, hz * 1.6, 0.8, 0.04, 0.9);
    knock(out, rng, swells, 2300, 0.7, 0.006, 0.55);
    bubble(out, swells + 0.055, hz * 3.4, 0.16, 0.05);
    bubble(out, swells + 0.083, hz * 2.7, 0.1, 0.05);
    return out;
}

/// a hold fills as it goes down: air fights out past the water, belch on belch, each its own gap,
/// its note climbs as less room is left
/// numbers: how many | seconds | hz first | hz last
fn glug(ask: Ask, rng: *Rng) Error!Samples {
    const many, const long, const first, const last = ask.numbers[0..4].*;
    const out = try signal.silence(ask.gpa, long + 0.12);
    var at: f32 = 0;
    for (0..@intFromFloat(many)) |k| {
        const share = float(k) / @max(many - 1, 1);
        const hz = first * std.math.pow(f32, last / first, share) * between(rng, 0.94, 1.06);
        const loud = between(rng, 0.7, 1) * (1 - 0.45 * share);
        bubble(out, at, hz, 0.7 * loud, 0.03);
        bubble(out, at + between(rng, 0.015, 0.027), hz * 1.48, 0.5 * loud, 0.03);
        bubble(out, at + between(rng, 0.03, 0.058), hz * 2.3, 0.35 * loud, 0.03);
        knock(out, rng, at, hz * 4.5, 0.8, 0.045, 1.7 * loud);
        knock(out, rng, at, hz * 1.3, 0.7, 0.07, 1.6 * loud);
        for (0..5) |_| {
            const small = 0.2 * loud * signal.chance(rng);
            bubble(out, at + 0.09 * signal.chance(rng), spread(rng, hz * 3, hz * 9), small, 0.05);
        }
        at += long / many * between(rng, 0.72, 1.32);
    }
    return out;
}

/// he breaks the surface: the skin of the water bulges, tears, and a coat full of sea comes up
/// numbers: seconds | size 0 to 1
fn surface(ask: Ask, rng: *Rng) Error!Samples {
    const long, const size = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long);
    knock(out, rng, 0, 900, 0.5, 0.05, 2.2);
    knock(out, rng, 0.003, 260, 0.7, 0.11, 3.4 * size);
    sheet(out, rng, 0, .{
        .rise = 0.02,
        .long = long * 0.55,
        .top = 7000,
        .rest = 1300,
        .gain = 1,
    });
    sheet(out, rng, 0.03, .{
        .rise = 0.09,
        .long = long * 0.8,
        .top = 2100,
        .rest = 520,
        .gain = 1.2 * size,
    });
    var low: signal.Filter = .{};
    var gust: wet_grain.Gust = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const falls = @min(1, now / 0.02) * signal.decay(now, long * 0.85);
        sample.* += low.next(signal.white(rng), 165, 0.9).band * falls * 4.2 * size *
            gust.next(rng, 14, 0.4);
    }
    var now: f32 = 0.02;
    while (now < long * 0.8) {
        const left = 1 - now / long;
        const hz = spread(rng, 190, 2400);
        bubble(out, now, hz, 0.5 * left * signal.chance(rng) * @sqrt(300 / hz), 0.03);
        now += signal.wait(rng, 60 + 420 * left);
    }
    return out;
}

/// it runs off brim, plaits and coat into the pool: streams that thin out to drops one can count
/// numbers: seconds | how thick at the start 0 to 1
fn pour(ask: Ask, rng: *Rng) Error!Samples {
    const long, const thick = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long + 0.06);
    sheet(out, rng, 0, .{
        .rise = 0.03,
        .long = long * 0.9,
        .top = 3600,
        .rest = 1500,
        .gain = 0.34 * thick,
    });
    // four streams, each a rope of water that breaks its own way
    for (0..4) |k| {
        const own = spread(rng, 480, 1500);
        const ends = long * (0.45 + 0.17 * float(k));
        var now: f32 = 0;
        while (now < ends) {
            const left = 1 - now / ends;
            const loud = (0.2 + 0.5 * thick * left) * signal.chance(rng);
            bubble(out, now, own * between(rng, 0.75, 1.5), loud, 0.06);
            now += signal.wait(rng, 14 + 190 * thick * left * left);
        }
    }
    return out;
}

/// single drops: a tick on the skin of the water, then the small bubble it pulls under
/// numbers: how many | seconds | hz
fn drip(ask: Ask, rng: *Rng) Error!Samples {
    const many, const long, const hz = ask.numbers[0..3].*;
    const out = try signal.silence(ask.gpa, long + 0.08);
    for (0..@intFromFloat(many)) |k| {
        const share = (float(k) + 0.75 * signal.chance(rng)) / many;
        const at = long * std.math.pow(f32, share, 1.35);
        const own = hz * between(rng, 0.7, 1.45);
        const loud = between(rng, 0.45, 1) * (1 - 0.5 * share);
        knock(out, rng, at, own * 2.4, 0.9, 0.004, 0.8 * loud);
        bubble(out, at + 0.009, own, 0.8 * loud, 0.09);
    }
    return out;
}

/// the pool throws up what it does not want: it draws itself down, heaves, a column stands and
/// falls back
/// numbers: seconds of the draw | seconds after
fn spew(ask: Ask, rng: *Rng) Error!Samples {
    const draws, const long = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, draws + long);
    var pulled: signal.Filter = .{};
    for (out[0..signal.samples_in(draws)], 0..) |*sample, i| {
        const share = signal.seconds_at(i) / draws;
        const air = pulled.next(signal.white(rng), 280 + 900 * share, 1.8).band;
        sample.* += air * share * share * 1.3;
    }
    knock(out, rng, draws, 330, 0.6, 0.09, 5);
    knock(out, rng, draws, 1700, 0.45, 0.035, 2.6);
    sheet(out, rng, draws, .{ .rise = 0.006, .long = 0.3, .top = 8000, .rest = 1700, .gain = 1.3 });
    for ([_]f32{ 236, 187, 149 }, 0..) |hz, k| {
        bubble(out, draws + 0.02 * float(k), hz * between(rng, 0.95, 1.05), 0.8, -0.07);
    }
    sheet(out, rng, draws + 0.13, .{
        .rise = 0.1,
        .long = long * 0.6,
        .top = 3800,
        .rest = 1100,
        .gain = 0.5,
    });
    var now: f32 = draws + 0.09;
    while (now < draws + long * 0.85) {
        const left = 1 - (now - draws) / long;
        const hz = spread(rng, 500, 3300);
        knock(out, rng, now, hz * 1.4, 0.8, 0.006, 0.5 * signal.chance(rng) * left);
        bubble(out, now + 0.004, hz, 0.3 * signal.chance(rng) * left, 0.04);
        now += signal.wait(rng, 160 * left + 12);
    }
    return out;
}

test "each way of the black water sounds, starts and ends at rest" {
    try rested.check(&makers, &.{
        .{ "morph.seep", &.{ 0.19, 0.7 } },
        .{ "morph.plunge", &.{ 0.38, 430 } },
        .{ "morph.bubble", &.{ 33, 285 } },
        .{ "morph.glug", &.{ 3, 0.24, 168, 236 } },
        .{ "morph.surface", &.{ 0.36, 1 } },
        .{ "morph.pour", &.{ 0.9, 1 } },
        .{ "morph.drip", &.{ 5, 0.5, 1250 } },
        .{ "morph.spew", &.{ 0.03, 0.36 } },
    });
}
