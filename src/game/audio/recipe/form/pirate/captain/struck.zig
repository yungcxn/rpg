//! what a ball meets and what shakes under it: ground, shell, cast iron, rock, steam

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;

pub const makers = [_]Maker{
    .{ .name = "sky.bury", .make = bury },
    .{ .name = "sky.breaks", .make = breaks },
    .{ .name = "sky.iron", .make = iron },
    .{ .name = "sky.quake", .make = quake },
    .{ .name = "sky.steam", .make = steam },
};

const skipped = 4;

/// iron goes into the ground
/// numbers: hz the ground gives at | ms the push lasts | crack 0 to 1 | seconds the ground shakes
fn bury(ask: Ask) Error!Samples {
    const deep, const shove_ms, const crack, const ring = ask.numbers[0..4].*;
    const shove = shove_ms / 1000;
    const out = try signal.silence(ask.gpa, ring * 1.7 + 0.2);
    var rng = dice.rng_of(ask.seed +% 71, skipped);
    var ground: [5]signal.Mode = @splat(.{});
    var crush: [2]Filter = @splat(.{});
    var snap: Filter = .{};
    var grit: Filter = .{};
    const loose = 1 + 0.08 * signal.white(&rng);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const pushed = @sin(std.math.pi * now / shove);
        const push = if (now < shove) pushed * pushed else 0;
        const grain = @abs(grit.next(signal.white(&rng), 130, 0.7).low) * 9;
        const falls = 330 + 3600 * @exp(-now / (0.018 + shove));
        const coarse = crush[0].next(signal.white(&rng), falls, 0.7).low;
        const earth = crush[1].next(coarse, falls, 0.7).low;
        const crushed = earth * signal.decay(now, ring * 0.9) * (0.45 + grain);
        var shakes: f32 = 0;
        for (
            &ground,
            [_]f32{ 1, 1.63, 2.41, 3.7, 5.3 },
            [_]f32{ 1, 0.9, 0.75, 0.5, 0.35 },
        ) |*mode, ratio, loud| {
            const force = push / (shove * 210) + crushed * 0.11;
            shakes += loud * mode.next(force, deep * ratio * loose, 0.38 * ring / @sqrt(ratio));
        }
        const sharp = snap.next(signal.white(&rng), 1300, 0.7).high * signal.decay(now, 0.009);
        // the picked grain counts a draw for mud, and none of the picked grounds is wet
        _ = rng.next();
        sample.* = std.math.tanh(shakes * 0.8 + crushed * 2.6 + sharp * crack * 1.6);
    }
    return dice.finished(out, 0.0002, 0.05);
}

/// shell, bone or board goes to pieces: hard cracks, thick at the front
/// numbers: count | seconds | low hz | high hz | seconds each rings
fn breaks(ask: Ask) Error!Samples {
    const count, const long, const low, const high, const ring = ask.numbers[0..5].*;
    const out = try signal.silence(ask.gpa, long + ring * 2 + 0.03);
    var rng = dice.rng_of(ask.seed +% 83, skipped);
    for (0..@intFromFloat(count)) |k| {
        const share = (@as(f32, @floatFromInt(k)) + signal.chance(&rng) * 0.9) / count;
        const start = signal.samples_in(if (k == 0) 0 else long * std.math.pow(f32, share, 1.8));
        const hz = dice.spread(&rng, low, high);
        const loud = (1 - 0.75 * share) * dice.spread(&rng, 0.45, 1);
        const crumbles = dice.spread(&rng, 0.002, 0.008);
        var modes: [3]signal.Mode = @splat(.{});
        var dust: Filter = .{};
        for (out[start..], 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            if (now > ring * 1.6 + 0.01) break;
            const push = dust.next(signal.white(&rng), hz * 1.7, 0.6).band *
                signal.decay(now, crumbles);
            var value = push * 1.2;
            for (&modes, [_]f32{ 1, 1.71, 2.83 }, [_]f32{ 1, 0.7, 0.45 }) |*mode, ratio, part| {
                value += part * mode.next(push, hz * ratio, ring / ratio) * 0.5;
            }
            sample.* += value * loud;
        }
    }
    for (out) |*sample| sample.* = std.math.tanh(sample.* * 1.6);
    return dice.finished(out, 0, 0.02);
}

/// a lump of cast iron struck: grey iron rings short and out of tune
/// numbers: hz | seconds it rings | ms of the blow
fn iron(ask: Ask) Error!Samples {
    const hz, const ring, const hard_ms = ask.numbers[0..3].*;
    const hard = hard_ms / 1000;
    const out = try signal.silence(ask.gpa, ring * 1.3 + 0.04);
    var rng = dice.rng_of(ask.seed +% 163, skipped);
    const loose = 1 + 0.03 * signal.white(&rng);
    for (
        [_]f32{ 1, 1.51, 1.93, 2.62, 3.44, 4.57, 5.9 },
        [_]f32{ 1, 0.85, 0.8, 0.6, 0.45, 0.3, 0.2 },
    ) |ratio, part| {
        // a casting is never even: each line is two that beat
        for ([_]f32{ 1, 1.006 + 0.006 * signal.chance(&rng) }) |twin| {
            var mode: signal.Mode = .{};
            const own = hz * ratio * loose * twin * (1 + 0.02 * signal.white(&rng));
            for (out, 0..) |*sample, i| {
                const now = signal.seconds_at(i);
                const push = if (now < hard) @sin(std.math.pi * now / hard) else 0;
                sample.* += part * mode.next(push, own, ring / std.math.pow(f32, ratio, 0.7));
            }
        }
    }
    return dice.finished(out, 0.0001, 0.02);
}

/// the ground itself: plates of rock grind and give
/// numbers: seconds | gives a second | hz | seconds it rises
fn quake(ask: Ask) Error!Samples {
    const long, const gives, const hz, const rise = ask.numbers[0..4].*;
    const out = try signal.silence(ask.gpa, long);
    var rng = dice.rng_of(ask.seed +% 173, skipped);
    var rock: [5]signal.Mode = @splat(.{});
    var stone: Filter = .{};
    var low: Filter = .{};
    var force: f32 = 0;
    var next: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now >= next) {
            next = now + signal.wait(&rng, gives * (1.3 - now / long));
            force = dice.spread(&rng, 0.25, 1);
        }
        force *= 0.9965;
        const scrape = stone.next(signal.white(&rng), 900 + 1500 * force, 0.7).low * force;
        var value: f32 = 0;
        for (
            &rock,
            [_]f32{ 1, 1.47, 2.2, 3.4, 5.2 },
            [_]f32{ 1, 1, 0.8, 0.6, 0.4 },
        ) |*mode, ratio, part| value += part * mode.next(scrape, hz * ratio, 0.07 / ratio + 0.012);
        const bed = low.next(signal.white(&rng), 210, 0.8).low;
        const loud = @min(now / rise, 1) * std.math.pow(f32, 1 - now / long, 1.3);
        sample.* = std.math.tanh((value * 0.35 + scrape * 0.8 + bed * 0.9) * 1.8) * loud;
    }
    return dice.finished(out, 0.001, 0.05);
}

/// a sheet of steam that bursts, bubbles under it, spits as it cools
/// numbers: seconds | hiss hz | boil 0 to 1 | spits a second
fn steam(ask: Ask) Error!Samples {
    const long, const hz, const boil, const often = ask.numbers[0..4].*;
    const out = try signal.silence(ask.gpa, long);
    var rng = dice.rng_of(ask.seed +% 101, skipped);
    var jet: [2]Filter = @splat(.{});
    var boils: Filter = .{};
    var body: Filter = .{};
    var spit: f32 = 0;
    var spit_to: f32 = 0;
    var next: f32 = 0.02;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > next) {
            next = now + signal.wait(&rng, often * (1 - 0.6 * now / long));
            spit_to = dice.spread(&rng, 0.3, 1.2);
        }
        spit_to *= 0.9992;
        spit += (spit_to - spit) * 0.02;
        const pulls = @abs(boils.next(signal.white(&rng), 38, 0.8).low) * 16;
        const band = hz * (0.8 + 0.35 * spit);
        const one = jet[0].next(signal.white(&rng), band, 0.9).band;
        const hiss = jet[1].next(one, 6500, 0.6).low;
        const under = body.next(signal.white(&rng), 480, 0.8).band;
        const loud = @min(now / 0.012, 1) * signal.decay(now, long * 1.5);
        sample.* = (hiss * (0.35 + spit) + under * boil * pulls * 1.1) * loud;
    }
    var now: f32 = 0.03;
    while (now < long * 0.8) : (now += signal.wait(&rng, 34 * boil + 2)) {
        const own = dice.spread(&rng, 260, 1300);
        boils_up(out, &rng, now, own, 0.35 * boil * (1 - now / long));
    }
    return dice.finished(out, 0.001, long * 0.3);
}

// one bubble closes: its note rises as it nears the top and dies
fn boils_up(out: Samples, rng: *Rng, at: f32, hz: f32, loud: f32) void {
    const long = 9 / hz + 0.006;
    const rises = signal.chance(rng) * 0.5;
    var phase: f32 = 0;
    for (out[signal.samples_in(at)..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > long * 1.2) break;
        const value = signal.sine(signal.turn(&phase, hz * (1 + rises * now / long)));
        sample.* += value * loud * signal.decay(now, long) * @min(now * hz * 2, 1);
    }
}

test "what is struck starts and ends at rest" {
    try rested.check(&makers, &.{
        .{ "sky.bury", &.{ 120, 5, 0.5, 0.12, 0 } },
        .{ "sky.breaks", &.{ 12, 0.16, 500, 2600, 0.02 } },
        .{ "sky.iron", &.{ 360, 0.1, 0.6 } },
        .{ "sky.quake", &.{ 0.42, 14, 125, 0.1 } },
        .{ "sky.steam", &.{ 0.4, 1200, 0.4, 8 } },
    });
}
