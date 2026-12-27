//! water and the ground it breaks through: a splash, a pressed jet, a hole, turf, a beach of stones

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const wet_grain = @import("wet_grain.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;
const bubble = wet_grain.bubble;
const knock = wet_grain.knock;

pub const makers = [_]Maker{
    .{ .name = "deep.water", .make = water },
    .{ .name = "deep.jet", .make = jet },
    .{ .name = "deep.gulp", .make = gulp },
    .{ .name = "deep.earth", .make = earth },
    .{ .name = "deep.shingle", .make = shingle },
};

/// water struck or thrown: slap, sheet, bubbles, then what flew up falls back
/// numbers: size 0 to 1 | seconds | share of rain | share of slap, past 1 the sheet grows on
fn water(ask: Ask) Error!Samples {
    const size, const long, const rain, const slap = ask.numbers[0..4].*;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var one: Filter = .{};
    var two: Filter = .{};
    var skin: Filter = .{};
    var gust: wet_grain.Gust = .{};
    const top = 5200 - 2600 * size;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const hz = 420 + top * @exp(-now / (0.04 + 0.12 * size));
        const sheet = two.next(one.next(noise, hz, 0.6).low, 260, 0.6).high;
        const swells = @min(1, now / (0.004 + 0.03 * size * (1 - slap)));
        const falls = signal.decay(now, long * (0.35 + 0.3 * size));
        const hits = skin.next(noise, 1500 - 700 * size, 0.6).band * signal.decay(now, 0.035);
        sample.* = sheet * swells * falls * gust.next(&rng, 45, 0.5) * 0.5 + hits * slap * 1.8;
    }
    var now: f32 = 0.006;
    while (now < long * 0.8) {
        const left = 1 - now / long;
        const hz = dice.spread(&rng, 340 - 170 * size, 2600);
        bubble(out, now, hz, 0.15 * left * @sqrt(400 / hz) * signal.chance(&rng), 0.015);
        now += signal.wait(&rng, (170 + 330 * size) * left + 4);
    }
    now = long * 0.2;
    while (now < long - 0.02) {
        const share = now / long;
        const thick = @sin(std.math.pi * @min(1, (share - 0.2) / 0.8));
        const near = signal.chance(&rng);
        const hz = dice.spread(&rng, 1100, 4800);
        knock(out, &rng, now, hz * 1.3, 0.8, 0.006, rain * 0.6 * near);
        bubble(out, now + 0.004, hz, rain * 0.12 * near, 0.03);
        now += signal.wait(&rng, 20 + rain * 190 * thick);
    }
    return dice.finished(out, 0.0004, long * 0.25);
}

/// water pressed through a funnel, beat on beat
/// numbers: pumps | seconds | hz
fn jet(ask: Ask) Error!Samples {
    const pumps, const long, const hz = ask.numbers[0..3].*;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var funnel: Filter = .{};
    var mouth: Filter = .{};
    var low: Filter = .{};
    var gust: wet_grain.Gust = .{};
    for (out, 0..) |*sample, i| {
        const beat = @mod(signal.seconds_at(i) / long * pumps, 1);
        const pressed = @min(1, beat * 12) * std.math.pow(f32, 1 - beat, 1.6);
        const noise = signal.white(&rng) * gust.next(&rng, 90, 0.5);
        const thin = hz * (0.7 + 1.5 * pressed);
        const narrow = funnel.next(noise, thin, 1.5).band;
        const spray = mouth.next(noise, thin * 2.4, 1).band;
        sample.* = (narrow + 0.5 * spray + 0.7 * low.next(noise, 330, 1).band) * pressed;
    }
    var now: f32 = 0.01;
    while (now < long - 0.03) {
        const beat = @mod(now / long * pumps, 1);
        const small = dice.spread(&rng, 320, 1400);
        bubble(out, now, small, 0.14 * beat * signal.chance(&rng), 0.02);
        now += signal.wait(&rng, 170);
    }
    return dice.finished(out, 0.004, 0.04);
}

/// the ground swallows: a hole of water falls shut behind what went in, then it boils
/// numbers: hz of the hole | seconds | how much boils after it 0 to 1
fn gulp(ask: Ask) Error!Samples {
    const hz, const long, const boils = ask.numbers[0..3].*;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    const shuts = 0.055;
    var drawn: Filter = .{};
    var deep: Filter = .{};
    var gust: wet_grain.Gust = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng) * gust.next(&rng, 55, 0.5);
        const share = @min(1, now / shuts);
        // air pulled down the hole: its note climbs as the hole gets short
        const pulled = if (now < shuts) share else signal.decay(now - shuts, 0.02);
        const air = drawn.next(noise, 260 + 800 * share * share, 1.6).band;
        const walls = deep.next(noise, hz * 1.4, 0.8).band;
        sample.* = air * pulled * 0.8 + walls * signal.decay(now - shuts, 0.2) * 3;
    }
    knock(out, &rng, 0, 520, 0.6, 0.02, 1);
    knock(out, &rng, shuts, 1100, 0.6, 0.02, 1.4);
    // the hole breaks into a few great bubbles, no two alike, never one pure note
    for ([_]f32{ 1, 1.21, 1.52, 1.97, 2.6 }, 0..) |ratio, k| {
        const at = shuts + 0.012 * @as(f32, @floatFromInt(k)) * dice.between(&rng, 0.6, 1.4);
        bubble(out, at, hz * ratio * dice.between(&rng, 0.95, 1.05), 0.6 / ratio, 0.03);
    }
    var now: f32 = shuts + 0.03;
    while (now < long - 0.02) {
        const left = 1 - now / long;
        const small = dice.spread(&rng, hz * 2.4, hz * 16);
        const gain = 0.3 * left * signal.chance(&rng) * @sqrt(hz * 3 / small);
        bubble(out, now, small, gain, 0.02);
        now += signal.wait(&rng, 40 + 380 * boils * left);
    }
    _ = matter.shaped(out, &.{ .{ 0, 1 }, .{ long * 0.35, 1 }, .{ long, 0 } });
    return dice.finished(out, 0.0004, 0.03);
}

/// turf bursts and comes down in clods
/// numbers: seconds | clods a second | low hz | high hz | front
fn earth(ask: Ask) Error!Samples {
    const long, const each, const low, const high, const front = ask.numbers[0..5].*;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    // roots part first, the more the nearer the burst
    const roots: usize = @intFromFloat(14 * front);
    for (0..roots) |_| {
        const at = 0.03 * @sqrt(signal.chance(&rng));
        const hz = dice.spread(&rng, 500, 2400);
        knock(out, &rng, at, hz, 1.2, 0.007, 0.5 * front);
    }
    knock(out, &rng, 0.012, 330, 0.5, 0.07, 2.4 * front);
    knock(out, &rng, 0.014, 1100, 0.5, 0.03, 0.9 * front);
    var now: f32 = 0.03;
    while (now < long - 0.03) {
        const share = now / long;
        const heavy = signal.chance(&rng);
        const hz = low * std.math.pow(f32, high / low, 1 - heavy * heavy);
        knock(out, &rng, now, hz, 1.4, 0.012 + 6 / hz, (0.3 + heavy) * (1.1 - share));
        knock(out, &rng, now, hz * 3.1, 0.8, 0.005, 0.25 * (1 - share));
        now += signal.wait(&rng, each * (1.15 - share));
    }
    return dice.finished(out, 0.0004, 0.05);
}

const thrown_up: Throat.Curve = &.{ .{ 0, 0 }, .{ 0.1, 1 }, .{ 0.34, 0.45 }, .{ 1, 0 } };
const drawn_back: Throat.Curve = &.{ .{ 0, 0.05 }, .{ 0.8, 1 }, .{ 0.93, 0.8 }, .{ 1, 0 } };

/// a wave on a beach of stones
/// numbers: seconds | 0 thrown up, 1 drawn back | stones | size 0 to 1
fn shingle(ask: Ask) Error!Samples {
    const long, const back, const stones, const size = ask.numbers[0..4].*;
    const drawn = back > 0.5;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var one: Filter = .{};
    var two: Filter = .{};
    var deep: Filter = .{};
    var gust: wet_grain.Gust = .{};
    const runs = if (drawn) drawn_back else thrown_up;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const loud = Throat.at(runs, share);
        const noise = signal.white(&rng);
        const hz = if (drawn) 500 + 1500 * loud else 600 + 3000 * loud * (1 - share);
        const foam = two.next(one.next(noise, hz, 0.6).low, 300, 0.6).high;
        sample.* = (foam + size * 3.2 * deep.next(noise, 170, 0.8).band) * loud * 0.6 *
            gust.next(&rng, 40, 0.5);
    }
    var now: f32 = 0.004;
    while (now < long - 0.012) {
        const loud = Throat.at(runs, now / long);
        const hz = dice.spread(&rng, 900 - 400 * size, 3600);
        knock(out, &rng, now, hz, 5, 0.007 + 5 / hz, stones * 1.9 * loud * signal.chance(&rng));
        now += signal.wait(&rng, 60 + 380 * stones * loud);
    }
    return dice.finished(out, 0.006, 0.05);
}

test "the sea's sounds start and end at rest" {
    try rested.check(&makers, &.{
        .{ "deep.water", &.{ 0.1, 0.1, 0.3, 2 } },
        .{ "deep.water", &.{ 0.6, 0.5, 0.4, 1 } },
        .{ "deep.jet", &.{ 1, 0.11, 1050 } },
        .{ "deep.gulp", &.{ 150, 0.42, 0.5 } },
        .{ "deep.earth", &.{ 0.3, 60, 170, 900, 0.7 } },
        .{ "deep.shingle", &.{ 0.16, 1, 0.8, 0.2 } },
        .{ "deep.shingle", &.{ 0.26, 0, 0.6, 0.5 } },
    });
}
