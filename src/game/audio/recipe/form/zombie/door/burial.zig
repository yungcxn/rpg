//! what is round the door: breath out of the hole behind it, small feet in it, air, grass, ground

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "burial.pit", .make = pit },
    .{ .name = "burial.vermin", .make = vermin },
    .{ .name = "burial.drag", .make = drag },
    .{ .name = "burial.swish", .make = swish },
    .{ .name = "burial.boom", .make = boom },
};

const Band = struct { hz: f32, gain: f32, q: f32 };
const earth_throat = [_]Band{
    .{ .hz = 1, .gain = 1.5, .q = 15 },
    .{ .hz = 2.17, .gain = 1.7, .q = 13 },
    .{ .hz = 4.3, .gain = 1.25, .q = 10 },
    .{ .hz = 8.2, .gain = 0.6, .q = 6 },
    .{ .hz = 17, .gain = 0.16, .q = 2 },
};

/// the hole draws breath or lets it go: a throat of earth, slack folds in it
/// numbers: seconds, hz, 0 in 1 out, how torn, grit, how much it groans
fn pit(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.6);
    const hz = ask.number(1, 92);
    const goes_out = ask.number(2, 1) > 0.5;
    const torn = ask.number(3, 0.4);
    const grit = ask.number(4, 0.3);
    const groans = ask.number(5, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var throat: [earth_throat.len]signal.Filter = @splat(.{});
    var gust: stuff.Gust = .{};
    var flap: f32 = 0;
    var parted: f32 = 1;
    var voice: f32 = 0;
    var stray: stuff.Gust = .{};
    var vowel: signal.Filter = .{};
    var nose: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const push = if (goes_out)
            @min(1, now / 0.03) * std.math.pow(f32, 1 - share, 1.25)
        else
            std.math.pow(f32, share, 1.4) * @min(1, (1 - share) * 16);
        const before = flap;
        if (signal.turn(&flap, 25 + 24 * push) < before) parted = dice.between(&rng, 0.1, 1);
        const shuts = 1 - torn * (1 - parted) * @exp(-flap * 4);
        const air = signal.white(&rng) * push * shuts * gust.next(&rng, 9, 0.7);
        const goes = if (goes_out) 1.25 - 0.45 * share else 0.8 + 0.5 * share;
        var heard: f32 = 0;
        for (&throat, earth_throat) |*band, own| {
            heard += band.next(air, hz * own.hz * goes, own.q).band * own.gain;
        }
        // the groan: slack folds of earth, never quite one pitch, gone before the air is
        const groan_hz = (hz * 1.08 + 75) * goes * stray.next(&rng, 8, 0.12);
        const turned = signal.sine(signal.turn(&voice, groan_hz));
        const folds = std.math.tanh(turned * 2.6 + 0.8) - 0.5;
        const pressed = folds * push * @sqrt(push) * shuts * groans;
        const mouth = vowel.next(pressed, hz * (3.1 + 2.6 * push), 4).band * 1.5 +
            nose.next(pressed, hz * 8.6, 5).band * 0.8 + pressed * 0.2;
        sample.* = heard + mouth;
    }
    signal.level(out, 1);
    var now: f32 = 0;
    while (now < long) {
        const swells = stuff.swells(ask, now / long, 8, 2);
        const clod = dice.spread(&rng, 500, 3600);
        const loud = grit * dice.between(&rng, 0.1, 0.9) * swells;
        stuff.grain(out, &rng, now, clod, 1.6, 0.008, loud);
        now += signal.wait(&rng, 90);
    }
    return dice.finished(out, 0.004, 0.05);
}

/// what lives in it runs: hard small feet, a run each, some near, some deep in the wood
/// numbers: seconds, runs a second, hz
fn vermin(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.5);
    const many = ask.number(1, 16);
    const hz = ask.number(2, 2100);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.02);
    var starts: f32 = 0;
    while (starts < long) {
        const own = hz * dice.between(&rng, 0.6, 1.7);
        const near = dice.between(&rng, 0.15, 1);
        const pace = dice.between(&rng, 26, 58);
        var at = starts;
        const steps = stuff.whole(dice.between(&rng, 4, 13));
        for (0..steps) |k| {
            if (at >= long) break;
            const nth: f32 = @floatFromInt(k);
            const swell = @sin(std.math.pi * (nth + 0.7) / @as(f32, @floatFromInt(steps)));
            const foot = own * dice.between(&rng, 0.9, 1.1);
            const loud = near * swell * stuff.swells(ask, at / long, 14, 4);
            stuff.grain(out, &rng, at, foot, 7, 0.007, loud);
            at += dice.between(&rng, 0.6, 1.4) / pace;
        }
        starts += signal.wait(&rng, many);
    }
    return dice.finished(out, 0.0005, 0.02);
}

/// a weight dragged through grass and earth
/// numbers: seconds, how deep 0 to 1, how often it catches
fn drag(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.5);
    const deep = ask.number(1, 0.5);
    const catches = ask.number(2, 3);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var pull: f32 = 0.7;
    var goal: f32 = 0.8;
    var now: f32 = 0;
    while (now < long) {
        if (signal.chance(&rng) < catches / 90.0) goal = dice.between(&rng, 0.3, 1);
        pull += (goal - pull) * 0.12;
        const loud = pull * stuff.swells(ask, now / long, 7, 3);
        const blade = dice.spread(&rng, 1200, 4300);
        const ring = dice.between(&rng, 0.004, 0.011);
        stuff.grain(out, &rng, now, blade, 1.6, ring, 0.42 * loud * (1.15 - deep));
        if (signal.chance(&rng) < 0.3 + 0.5 * deep) {
            const clod = dice.spread(&rng, 180, 800);
            stuff.grain(out, &rng, now, clod, 1.1, 0.012 + 5 / clod, loud * (0.4 + 1.4 * deep));
        }
        now += signal.wait(&rng, 230 + 160 * pull);
    }
    return dice.finished(out, 0.004, 0.03);
}

/// a slab goes through the air: no whistle, a push with a torn rim
/// numbers: seconds, hz at its fastest, second it is fastest as a share, torn 0 to 1
fn swish(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.2);
    const hz = ask.number(1, 900);
    const peak = ask.number(2, 0.7);
    const torn = ask.number(3, 0.3);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var low: signal.Filter = .{};
    var rim: signal.Filter = .{};
    var gust: stuff.Gust = .{};
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const fast = if (share < peak)
            std.math.pow(f32, share / peak, 1.6)
        else
            std.math.pow(f32, (1 - share) / (1 - peak), 1.3);
        const noise = signal.white(&rng) * fast * fast;
        const beats = gust.next(&rng, 32, torn * 1.2);
        const body = low.next(noise, hz * (0.35 + 0.65 * fast), 1.1).band;
        const edge = rim.next(noise, hz * 3.1 * (0.5 + 0.5 * fast), 1.4).band;
        sample.* = (body + edge * (0.3 + 0.5 * torn)) * beats;
    }
    return dice.finished(out, 0.004, 0.02);
}

/// a flat thing falls on air it can not push away: the air goes first, then the ground takes it
/// numbers: size 0 to 1, hz, seconds
fn boom(ask: Ask) Error!Samples {
    const size = ask.number(0, 0.6);
    const hz = ask.number(1, 82);
    const long = ask.number(2, 0.4);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var body: signal.Filter = .{};
    var skirt: signal.Filter = .{};
    var gust: stuff.Gust = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const low = body.next(noise, hz * (1 + 1.1 * @exp(-now * 34)), 2.1).band;
        const deep = low * signal.decay(now, long * 0.9) * 3;
        // what is pressed out all round it runs off over the grass
        const rim = skirt.next(noise, 2300 * @exp(-now * 5) + 420, 0.7).band;
        const runs = rim * signal.decay(now, long * 1.2) * gust.next(&rng, 24, 0.8);
        const sum = deep * (0.6 + 0.6 * size) + runs * (0.5 + 0.5 * size) * @min(1, now * 60 + 0.4);
        sample.* = @min(1, now / 0.002) * sum;
    }
    return dice.finished(out, 0.0004, 0.06);
}
