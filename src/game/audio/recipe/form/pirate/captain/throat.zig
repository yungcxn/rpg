//! the bulls of the deep: a long nose that claps, a wet snort, the roar behind the slam

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Gorge = @import("engine:audio/made/Gorge.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const wet_grain = @import("wet_grain.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;
const rate: f32 = signal.rate;

pub const makers = [_]Maker{
    .{ .name = "deep.claps", .make = claps },
    .{ .name = "deep.snort", .make = snort },
    .{ .name = "deep.bellow", .make = bellow },
};

/// an elephant seal bull: no tone at all, each breath slams the walls of his long nose together
/// numbers: claps | claps a second | hz of the nose | how much air tears between them
fn claps(ask: Ask) Error!Samples {
    const most, const each, const nose, const torn = ask.numbers[0..4].*;
    const count: usize = @intFromFloat(most);
    var rng = dice.by_take(ask);
    const long = most / each * 1.12 + 0.2;
    const push = try signal.silence(ask.gpa, long);
    var throat: Filter = .{};
    var at: f32 = 0;
    for (0..count) |k| {
        const share = @as(f32, @floatFromInt(k)) / (most - 1);
        const loud = (0.55 + 0.45 * @sin(std.math.pi * (0.25 + 0.6 * share))) *
            dice.between(&rng, 0.75, 1);
        const gap = dice.between(&rng, 0.8, 1.2) / each * (0.86 + 0.34 * share);
        const start = signal.samples_in(at);
        const opens = @min(gap * 0.7, 0.05);
        for (push[start..@min(start + signal.samples_in(gap), push.len)], 0..) |*force, i| {
            const now = signal.seconds_at(i);
            const air = throat.next(signal.white(&rng), 700, 0.6).low;
            // shut hard, a second softer slap behind it, then air tears itself a way out again
            const hit = signal.decay(now, 0.009) + 0.45 * signal.decay(now - 0.011, 0.007);
            const parts = @max(0, now - gap + opens) / opens;
            force.* += loud * (hit * (0.8 + 0.7 * signal.white(&rng)) +
                torn * air * (0.55 * parts * parts + 0.35 * signal.decay(now, 0.06)));
        }
        at += gap;
    }
    const partials = [_]wet_grain.Partial{
        .{ .hz = nose, .gain = 0.3, .ring = 0.055 },
        .{ .hz = nose * 2.05, .gain = 0.6, .ring = 0.036 },
        .{ .hz = nose * 3.4, .gain = 1, .ring = 0.026 },
        .{ .hz = nose * 5.2, .gain = 1.8, .ring = 0.018 },
        .{ .hz = nose * 7.9, .gain = 2.4, .ring = 0.012 },
        .{ .hz = nose * 12.5, .gain = 3, .ring = 0.008 },
        .{ .hz = nose * 19, .gain = 3, .ring = 0.005 },
    };
    const swings = [_][2]f32{ .{ 0, 1.12 }, .{ long * 0.3, 1 }, .{ long, 0.82 } };
    const out = try wet_grain.rung(ask.gpa, push, &partials, &swings);
    signal.level(out, 1);
    for (out, push) |*sample, force| sample.* += 0.04 * force;
    _ = signal.bent(out, 1.8);
    return dice.finished(try drowned(ask.gpa, out), 0.0006, 0.05);
}

// how long the hall answers, how much of it is heard, over which hz it is dull
const answers: f32 = 0.3;
const wet: f32 = 0.12;
const dull: f32 = 2600;
const walls = [_]f32{ 1031, 1327, 1723, 2203, 2789, 3511 };

// a drowned hall behind it: late, dense and dull
fn drowned(gpa: std.mem.Allocator, dry: []const f32) !Samples {
    const out = try signal.silence(gpa, signal.seconds_at(dry.len) + answers);
    const lines = try gpa.create([walls.len]signal.Delay(4096));
    lines.* = @splat(.{});
    var soft: [walls.len]f32 = @splat(0);
    const share = 1 - @exp(-std.math.tau * dull / rate);
    var rumble: f32 = 0;
    for (out, 0..) |*sample, i| {
        const in = if (i < dry.len) dry[i] else 0;
        var got: [walls.len]f32 = undefined;
        var total: f32 = 0;
        for (&got, lines, walls, &soft) |*one, *line, length, *state| {
            state.* += (line.read(length - 1) - state.*) * share;
            one.* = state.* * @exp(-6.9078 * length / (answers * 1.6 * rate));
            total += one.*;
        }
        const each = total * 2 / @as(f32, walls.len);
        for (got, lines) |one, *line| line.write(in + one - each);
        rumble += (total - rumble) * 0.012;
        sample.* = in * (1 - wet * 0.5) + (total - rumble) * wet;
    }
    signal.ends(out, 0, answers * 0.4);
    return out;
}

/// air through a wet nose, in or out, the flaps rattle in it
/// numbers: seconds | hz | wet | 1: inwards
fn snort(ask: Ask) Error!Samples {
    const long, const hz, const wetness = ask.numbers[0..3].*;
    const inwards = ask.number(3, 0) > 0.5;
    var rng = dice.by_take(ask);
    const push = try signal.silence(ask.gpa, long);
    var gust: wet_grain.Gust = .{};
    var flaps: f32 = 0;
    var flap_long: f32 = 1;
    for (push, 0..) |*force, i| {
        const share = signal.seconds_at(i) / long;
        const runs = if (inwards) share else 1 - share;
        flaps += 27 * (0.7 + 0.8 * runs) / rate / flap_long;
        if (flaps >= 1) {
            flaps -= 1;
            flap_long = dice.between(&rng, 0.6, 1.5);
        }
        const rattles = 1 - wetness * 0.85 * flaps;
        force.* = signal.white(&rng) * std.math.pow(f32, runs, 1.2) * @min(1, share * 14) *
            rattles * gust.next(&rng, 50, 0.4);
    }
    const partials = [_]wet_grain.Partial{
        .{ .hz = hz, .gain = 1, .ring = 0.022 },
        .{ .hz = hz * 2.3, .gain = 0.9, .ring = 0.014 },
        .{ .hz = hz * 4.4, .gain = 0.7, .ring = 0.008 },
        .{ .hz = hz * 7.5, .gain = 0.35, .ring = 0.005 },
    };
    const out = try wet_grain.rung(ask.gpa, push, &partials, &.{ .{ 0, 1.1 }, .{ long, 0.85 } });
    return dice.finished(out, 0.004, 0.03);
}

/// the great bull of the pack roars: mouth wide, two folds torn apart
/// numbers: hz | seconds | metres of throat
fn bellow(ask: Ask) Error!Samples {
    const hz, const long, const metres = ask.numbers[0..3].*;
    const voice: Gorge = .{
        .seconds = long,
        .length = metres,
        .seed = ask.seed +% ask.take *% 29,
        .hz = &.{
            .{ 0, hz * 0.75 },           .{ long * 0.2, hz * 1.3 },
            .{ long * 0.55, hz * 1.15 }, .{ long, hz * 0.65 },
        },
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ long * 0.6, 0.9 }, .{ long, 0 } },
        .lungs = &.{ .{ 0, 1.8 }, .{ long * 0.25, 3 }, .{ long, 1.2 } },
        .even = &.{ .{ 0, 0.7 }, .{ long * 0.3, 0.48 }, .{ long, 0.42 } },
        .open = &.{ .{ 0, 0.15 }, .{ long * 0.25, 1 }, .{ long * 0.7, 0.8 }, .{ long, 0.15 } },
        .hump = &.{ .{ 0, 0.7 }, .{ long * 0.3, 0.3 }, .{ long, 0.55 } },
        .breath = &.{.{ 0, 0.2 }},
        .wild = &.{ .{ 0, 0.1 }, .{ long, 0.28 } },
        .slap_hz = &.{ .{ 0, 34 }, .{ long, 24 } },
        .slap = &.{ .{ 0, 0.3 }, .{ long, 0.7 } },
        .chest = 0.2,
        .drive = 0.6,
        .bright = 3400,
    };
    return dice.finished(try voice.render(ask.gpa), 0.004, 0.04);
}

test "the bulls' sounds start and end at rest" {
    try rested.check(&makers, &.{
        .{ "deep.claps", &.{ 3, 12.5, 195, 0.5 } },
        .{ "deep.snort", &.{ 0.2, 360, 0.8 } },
        .{ "deep.snort", &.{ 0.2, 380, 0.9, 1 } },
        .{ "deep.bellow", &.{ 160, 0.34, 0.5 } },
    });
}
