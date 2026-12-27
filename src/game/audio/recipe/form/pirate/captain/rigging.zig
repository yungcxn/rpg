//! what hangs on his ship and what she lies in: canvas that fills and flaps, chain, the sea

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");
const ship_maker = @import("ship_maker.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const spread = dice.spread;
const skipped = 5;

/// `canvas <0> <ms until it claps> <size>`, held it flaps now and then,
/// `chain <ms> <links a second>`,
/// `water <ms> <hz> <bubbles a second> <1 it falls off her at once, else it swells and goes>`
pub const makers = [_]Maker{
    ship_maker.named("canvas", canvas),
    ship_maker.named("chain", chain),
    ship_maker.named("water", water),
};

fn flap(into: Samples, rng: *Rng, at: f32, size: f32, loud: f32) void {
    const start = signal.samples_in(at);
    if (start >= into.len) return;
    var cloth: [2]signal.Filter = @splat(.{});
    var belly: signal.Filter = .{};
    var crease: signal.Filter = .{};
    const long = 0.07 + 0.13 * size;
    const end = @min(start + signal.samples_in(long * 1.6), into.len);
    for (into[start..end], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const white = signal.white(rng);
        const cut = 420 + 3600 * @exp(-now / (0.012 + 0.012 * size));
        const heavy = cloth[1].next(cloth[0].next(white, cut, 0.7).low, cut * 1.3, 0.7).low;
        const air = belly.next(white, 125 / @sqrt(size), 1.4).low;
        // the cloth ripples on after the clap
        const ripple = 0.65 + 0.35 * @sin(std.math.tau * (17 * now + 60 * now * now) / size);
        const front = @min(now / (0.0012 + 0.003 * size), 1);
        const dry = crease.next(white, 2600, 0.8).band * signal.decay(now, 0.02);
        sample.* += loud * front * (heavy * ripple * signal.decay(now, long) +
            1.3 * air * signal.decay(now, long * 1.2) + 0.9 * dry);
    }
}

fn canvas(ask: Ask, seed: u32) Error!Samples {
    var rng = dice.rng_of(seed, skipped);
    if (ask.seconds > 0) {
        const held = try signal.silence(ask.gpa, ask.seconds);
        var now: f32 = 0.3;
        while (now < ask.seconds) : (now += 0.15 + signal.wait(&rng, 0.9)) {
            flap(held, &rng, now, spread(&rng, 0.4, 1.3), spread(&rng, 0.2, 1));
        }
        return held;
    }
    const claps_at = ask.number(1, 1) / 1000;
    const size = ask.number(2, 1);
    const out = try signal.silence(ask.gpa, claps_at + 0.05 + 0.3 + 0.3 * size);
    flap(out, &rng, claps_at, size, 1);
    for (out) |*sample| sample.* = std.math.tanh(sample.* * 1.6);
    signal.level(out, 0.95);
    signal.ends(out, 0.0004, 0.05);
    return out;
}

// a cable of iron runs through its hole
fn chain(ask: Ask, seed: u32) Error!Samples {
    const seconds = ship_maker.seconds_of(ask);
    const links = ask.number(1, 70);
    const small = try matter.pieces(ask.gpa, seed, seconds, &.{
        .{ 0, links * 0.5 }, .{ seconds * 0.4, links }, .{ seconds, links * 0.7 },
    }, 900, 3400, 0.05, &.{ .{ 0, 0.6 }, .{ seconds * 0.3, 1 }, .{ seconds, 0.4 } });
    const falls: Throat.Curve = &.{.{ 0, links * 0.45 }};
    const loud: Throat.Curve = &.{ .{ 0, 0.8 }, .{ seconds, 0.6 } };
    const large = try matter.pieces(ask.gpa, seed +% 1, seconds, falls, 260, 640, 0.045, loud);
    return matter.sum(ask.gpa, &.{ .{ small, 0, 0.7 }, .{ large, 0, 0.8 } });
}

fn water(ask: Ask, seed: u32) Error!Samples {
    const seconds = ship_maker.seconds_of(ask);
    const hz = ask.number(1, 700);
    const bubbles = ask.number(2, 10);
    const at_once = ask.number(3, 0) == 1;
    var rng = dice.rng_of(seed, skipped);
    const swells: Throat.Curve = &.{ .{ 0, 0.05 }, .{ seconds * 0.45, 1 }, .{ seconds, 0 } };
    const sheds: Throat.Curve = &.{ .{ 0, 1 }, .{ seconds * 0.3, 0.6 }, .{ seconds, 0 } };
    const still: Throat.Curve = &.{.{ 0, 0.6 }};
    const once = if (at_once) sheds else swells;
    const loud = if (ask.seconds > 0) still else once;
    const sheet = try matter.rush(ask.gpa, seed, seconds, &.{
        .{ 0, hz * 1.5 }, .{ seconds * 0.5, hz }, .{ seconds, hz * 0.7 },
    }, 0.6, loud);
    var lap: f32 = 0;
    var aim: f32 = 0;
    for (sheet, 0..) |*sample, i| {
        if (i % 2600 == 0) aim = signal.chance(&rng);
        lap += (aim - lap) * 0.0007;
        sample.* *= 0.25 + 0.9 * lap;
    }
    var now: f32 = signal.wait(&rng, bubbles);
    while (now < seconds - 0.05) : (now += signal.wait(&rng, bubbles)) {
        const own = 0.4 * Throat.at(loud, now) * signal.chance(&rng);
        bubble(sheet[signal.samples_in(now)..], &rng, own);
    }
    signal.level(sheet, 0.95);
    return sheet;
}

// its size is its hz, it rises as it dies
fn bubble(into: Samples, rng: *Rng, loud: f32) void {
    const hz = 260 * std.math.pow(f32, 2, 2.1 * signal.chance(rng));
    const long = 0.012 + 9 / hz;
    const up = 1.5 + 3 * signal.chance(rng);
    var phase: f32 = 0;
    for (into[0..@min(into.len, signal.samples_in(long))], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const front = @min(now / 0.0015, 1);
        const wave = signal.sine(signal.turn(&phase, hz * (1 + up * now / long * 0.4)));
        sample.* += loud * front * signal.decay(now, long) * wave * (1 - now / long);
    }
}

test "her canvas claps, her chain runs, the sea falls off her, each at rest at its ends" {
    try rested.check(&makers, &.{
        .{ "ship.canvas", &.{ 0, 1, 1.5, 1 } },
        .{ "ship.chain", &.{ 200, 70 } },
        .{ "ship.water", &.{ 280, 700, 10 } },
        .{ "ship.water", &.{ 270, 850, 25, 1 } },
    });
    try ship_maker.check_held(&makers, &.{
        .{ "ship.canvas", &.{ 0, 0, 1 } },
        .{ "ship.water", &.{ 0, 950, 9 } },
    });
}
