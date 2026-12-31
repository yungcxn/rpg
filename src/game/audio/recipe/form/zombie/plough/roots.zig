//! what the roots held: the ground torn open root by root, clods, wheat that shoots and rattles

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "roots.rips", .make = rips },
    .{ .name = "roots.swells", .make = swells },
    .{ .name = "roots.shoots", .make = shoots },
    .{ .name = "roots.dry", .make = dry },
    .{ .name = "roots.clumps", .make = clumps },
};

const stalk_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.012 },
    .{ .hz = 2.7, .gain = 0.9, .ring = 0.008 },
    .{ .hz = 5.1, .gain = 0.6, .ring = 0.005 },
};
const ear_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.01 },
    .{ .hz = 2.2, .gain = 0.7, .ring = 0.006 },
};

/// the skin of the ground tears along a seam, root by root; thick ones hold, sing, and part
/// numbers: seconds, roots a second, how thick 0 to 1, earth 0 to 1
fn rips(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.3);
    const each = ask.number(1, 90);
    const thick = ask.number(2, 0.4);
    const earth = ask.number(3, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.09);
    var now: f32 = 0;
    while (now < long) {
        const share = now / long;
        const loud = stuff.swells(ask, share, 18, 3) * dice.between(&rng, 0.3, 1);
        const big = std.math.pow(f32, signal.chance(&rng), 2.4) * thick;
        // a root is a string: it is drawn up in pitch until it is gone
        const holds = 0.007 + 0.05 * big;
        const own = dice.spread(&rng, 320, 900) * (1.3 - 0.7 * big);
        var phase: f32 = 0;
        for (out[signal.samples_in(now)..], 0..) |*sample, i| {
            const at = signal.seconds_at(i) / holds;
            if (at >= 1) break;
            const wave = signal.turn(&phase, own * (1 + 1.1 * at * at));
            const drawn = loud * (0.2 + 0.8 * big) * 0.5 * (2 * wave - 1) * at;
            sample.* += drawn * @min(1, (1 - at) * 9) * (0.6 + 0.4 * signal.white(&rng));
        }
        const snap_hz = dice.spread(&rng, 1300, 4600);
        stuff.grain(
            out,
            &rng,
            now + holds,
            snap_hz,
            0.9,
            0.005 + 0.012 * big,
            loud * (2 + 5 * big),
        );
        const earth_hz = dice.spread(&rng, 170, 520);
        stuff.grain(out, &rng, now + holds, earth_hz, 1, 0.03, loud * earth * 4);
        now += signal.wait(&rng, each);
    }
    return dice.finished(out, 0.0006, 0.04);
}

/// the ground rises over something that wants out: it groans, clods roll off it
/// numbers: seconds, hz at first, at last, how full 0 to 1
fn swells(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const from = ask.number(1, 60);
    const to = ask.number(2, 90);
    const full = ask.number(3, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    // three seams of earth, each sticks for as long as it likes: no beat to be heard in it
    var phases: [3]f32 = .{ 0, 0.4, 0.7 };
    var uneven: [3]f32 = @splat(1);
    var gust: stuff.Gust = .{};
    for (out, 0..) |*sample, i| {
        const share = @min(1, signal.seconds_at(i) / long);
        const loud = (0.35 + 0.65 * share) * @min(1, share * 8) * @min(1, (1 - share) * 12);
        const hz = from * std.math.pow(f32, to / from, share) * gust.next(&rng, 9, 0.12);
        // earth on earth: it sticks and lets go a hundred times
        var slips: f32 = 0;
        for (&phases, &uneven, 0..) |*phase, *late, k| {
            const nth: f32 = @floatFromInt(k);
            const before = phase.*;
            const at = signal.turn(phase, hz * (0.55 + 0.4 * nth) / late.*);
            if (at < before) late.* = dice.spread(&rng, 0.35, 2.6);
            slips += std.math.pow(f32, 1 - at, 3) * signal.white(&rng) * @min(1, late.*);
        }
        const near = one.next(slips, 300 + 160 * share, 2.4).band * 2;
        const high = two.next(slips, 760 + 500 * share, 2.2).band * (0.5 + full);
        sample.* = loud * (near + high);
    }
    signal.level(out, 1);
    var now: f32 = 0.01;
    while (now < long) {
        const share = now / long;
        const hz = dice.spread(&rng, 350, 2600);
        const loud = full * 1.6 * (0.2 + 0.8 * share) * dice.between(&rng, 0.2, 1);
        stuff.grain(out, &rng, now, hz, 1.3, 0.012, loud);
        now += signal.wait(&rng, 20 + 150 * full * share);
    }
    return dice.finished(out, 0.003, 0.03);
}

/// a stalk snaps up out of the earth and stands, whipping: a tick, a thin dry whirr
fn stalk(out: Samples, rng: *Rng, at: f32, loud: f32, size: f32) void {
    const hz = dice.spread(rng, 700, 2600) * (1.25 - 0.4 * size);
    stuff.strike(out, rng, at, .{
        .hz = hz,
        .modes = &stalk_modes,
        .gain = loud,
        .dull = 0.0004,
    });
    const start = signal.samples_in(@max(0, at));
    if (start >= out.len) return;
    var thin: signal.Filter = .{};
    const long = dice.between(rng, 0.05, 0.14);
    const beats = dice.between(rng, 26, 48);
    for (out[start..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        if (share >= 1) break;
        const beat = 0.5 + 0.5 * signal.sine(now * beats * (1 - 0.4 * share));
        const whips = std.math.pow(f32, beat, 3);
        const air = thin.next(signal.white(rng), hz * 2.2, 3).band;
        sample.* += air * whips * (1 - share) * loud * 1.5;
    }
}

/// all the wheat at once, away from him as a wave; then it stands and rattles in no wind
/// numbers: seconds of the wave, stalks, how hard 0 to 1, size, silence, seconds it rattles
fn shoots(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const many = stuff.whole(ask.number(1, 90));
    const hard = ask.number(2, 0.6);
    const size = ask.number(3, 0.5);
    const silent = ask.number(4, 0.25);
    const rattles = ask.number(5, 0.7);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + silent + rattles + 0.15);
    for (0..many) |k| {
        const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(many));
        const at = long * share + dice.between(&rng, 0, 0.02) * share;
        stalk(out, &rng, at, (1 - 0.6 * share) * dice.between(&rng, 0.3, 1), size);
    }
    // the earth it threw off
    var now: f32 = 0;
    while (now < long) {
        const share = now / long;
        const hz = dice.spread(&rng, 260, 1500);
        const loud = hard * (1 - 0.7 * share) * dice.between(&rng, 0.4, 1) * 3.4;
        stuff.grain(out, &rng, now, hz, 1, 0.022, loud);
        now += signal.wait(&rng, 90 + 160 * hard);
    }
    signal.level(out, 1);
    var phase: f32 = 0;
    var burst: signal.Filter = .{};
    for (out[0..signal.samples_in(long)], 0..) |*sample, i| {
        const at = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const wave = signal.sine(signal.turn(&phase, 60 + 95 * @exp(-at * 26)));
        const low = 0.75 * std.math.tanh(1.8 * wave) * signal.decay(at, 0.3);
        const earth = burst.next(noise, 850, 0.5).band * signal.decay(at, 0.09) * 2.4;
        sample.* += hard * @min(1, at * 500) * (low + earth);
    }
    signal.add(out, try rustle(ask.gpa, &rng, rattles, 90, 0.6), long + silent, 0.3);
    return dice.finished(out, 0.0004, 0.08);
}

/// ears on ears: each touch is heard, how they lean on each other goes through them as a wave
fn rustle(
    gpa: std.mem.Allocator,
    rng: *Rng,
    long: f32,
    each: f32,
    waves: f32,
) Error!Samples {
    const out = try signal.silence(gpa, long);
    const rounds = @max(1, @round(long * waves * 2));
    var now: f32 = 0;
    while (now < long - 0.01) {
        const share = now / long;
        const leans = @abs(@sin(std.math.pi * share * rounds));
        const wave = 0.12 + 0.88 * std.math.pow(f32, leans, 1.8);
        const hz = dice.spread(rng, 2100, 7800);
        stuff.grain(out, rng, now, hz, 2.6, 0.005, wave * dice.between(rng, 0.2, 1));
        if (signal.chance(rng) < 0.12) stuff.strike(out, rng, now, .{
            .hz = hz * 0.4,
            .modes = &ear_modes,
            .gain = wave * 0.4,
            .dull = 0.0003,
        });
        now += signal.wait(rng, each * 2 * wave + 8);
    }
    signal.level(out, 1);
    return out;
}

/// it stands there and rattles. numbers: seconds, touches a second, waves a second
fn dry(ask: Ask) Error!Samples {
    var rng = stuff.for_arms(ask);
    const long = stuff.lasts(ask, 0, 0.5);
    const out = try rustle(ask.gpa, &rng, long, ask.number(1, 90), ask.number(2, 1));
    return dice.finished(out, 0.01, 0.05);
}

/// a clod as big as a man falls over. numbers: how big 0 to 1, crumbs, seconds
fn clumps(ask: Ask) Error!Samples {
    const big = ask.number(0, 0.5);
    const crumbs = stuff.whole(ask.number(1, 14));
    const long = ask.number(2, 0.25);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.12);
    var body: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = body.next(signal.white(&rng), 330 - 150 * big, 0.8).band;
        const earth = noise * signal.decay(now, 0.15 + 0.1 * big) * 2.6;
        const wave = signal.sine(signal.turn(&phase, 72 + 60 * @exp(-now * 30)));
        const low = wave * signal.decay(now, 0.16 + 0.1 * big) * big * 0.8;
        sample.* = @min(1, now * 400) * (earth + low);
    }
    for (0..crumbs) |k| {
        const nth: f32 = @floatFromInt(k);
        const count: f32 = @floatFromInt(crumbs);
        const at = long * std.math.pow(f32, nth / count, 1.4) + dice.between(&rng, 0, 0.02);
        const hz = dice.spread(&rng, 500, 2900);
        const loud = dice.between(&rng, 0.3, 1.4) * (1 - 0.6 * nth / count);
        stuff.grain(out, &rng, at, hz, 1.4, 0.012, loud);
    }
    return dice.finished(out, 0.001, 0.05);
}
