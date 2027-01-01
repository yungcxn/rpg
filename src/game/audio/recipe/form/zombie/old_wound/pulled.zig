//! the sword in his hand: its hilt breaks out notch by notch, will not come, goes over, bites

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "pulled.notches", .make = notches },
    .{ .name = "pulled.strain", .make = strain },
    .{ .name = "pulled.whoom", .make = whoom },
    .{ .name = "pulled.bite", .make = bite },
};

const notch_ratios = [_]f32{ 1, 1.37, 2.12, 2.756, 4.18, 5.404, 7.3, 8.933 };

/// iron dragged over bone: notch after notch, a scrape lies under them
/// numbers: seconds, notches a second at first, at last, hz, ring, how even 0 to 1
fn notches(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.35);
    const from = ask.number(1, 26);
    const to = ask.number(2, 60);
    const hz = ask.number(3, 480);
    const ring = ask.number(4, 0.05);
    const even = ask.number(5, 0.5);
    var rng = stuff.by_take(ask);
    const push = try signal.silence(ask.gpa, long + ring * 1.2 + 0.02);
    const scrape = try signal.silence(ask.gpa, long + ring * 1.2 + 0.02);
    var now: f32 = 0.002;
    while (now < long) {
        const share = now / long;
        const loud = dice.between(&rng, 0.25, 1) *
            @min(1, share * 7 + 0.3) * @min(1, (1 - share) * 5 + 0.2);
        stuff.shove(push, &rng, now, loud, dice.between(&rng, 0.0004, 0.0026));
        stuff.grain(scrape, &rng, now + 0.002, dice.between(&rng, 1500, 2700), 1.4, 0.014, loud);
        const each = from * std.math.pow(f32, to / from, share);
        now += (0.35 + 1.3 * (even * 0.5 + (1 - even) * signal.chance(&rng))) / each;
    }
    var lies: signal.Filter = .{};
    var sway: signal.Filter = .{};
    for (scrape[0..signal.samples_in(long)], 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const presses = @max(0.1, 1 + 13 * sway.next(signal.white(&rng), 26, 0.8).low);
        const ends = @min(1, share * 9) * @min(1, (1 - share) * 6);
        const rubs = lies.next(signal.white(&rng), 1100 + 900 * presses, 1.2).band;
        sample.* += rubs * 0.27 * presses * ends;
    }
    var modes: [notch_ratios.len]stuff.Partial = undefined;
    for (&modes, notch_ratios) |*mode, ratio| mode.* = .{
        .hz = hz * ratio * dice.between(&rng, 0.985, 1.015),
        .gain = dice.between(&rng, 0.6, 1),
        .ring = 0.7 * ring / std.math.pow(f32, ratio, 0.45),
    };
    const out = try stuff.rung(ask.gpa, push, &modes, stuff.still);
    signal.level(out, 1);
    signal.level(scrape, 1);
    signal.add(out, scrape, 0, 1);
    return dice.finished(out, 0.0008, 0.03);
}

const log_modes = [_]stuff.Partial{
    .{ .hz = 0.55, .gain = 1.1, .ring = 0.09 },
    .{ .hz = 1, .gain = 1.2, .ring = 0.075 },
    .{ .hz = 1.47, .gain = 1, .ring = 0.06 },
    .{ .hz = 2.09, .gain = 1, .ring = 0.045 },
    .{ .hz = 2.93, .gain = 1.1, .ring = 0.036 },
    .{ .hz = 4.4, .gain = 1.2, .ring = 0.026 },
    .{ .hz = 7.1, .gain = 1.1, .ring = 0.017 },
    .{ .hz = 11.6, .gain = 0.8, .ring = 0.01 },
};

/// wood under a load that does not leave it: slow slips, rubbing between them
/// numbers: seconds, slips a second, hz
fn strain(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.5);
    const each = ask.number(1, 13);
    const hz = ask.number(2, 230);
    var rng = stuff.for_arms(ask);
    const push = try signal.silence(ask.gpa, long);
    var held: f32 = 0;
    var now: f32 = 0.004;
    while (now < long) {
        held = 0.4 * held + 0.6 * dice.between(&rng, 0.1, 1);
        const loud = held * stuff.swells(ask, now / long, 5, 5);
        stuff.shove(push, &rng, now, loud, 0.0015);
        if (held > 0.6) stuff.shove(push, &rng, now + 0.004, loud * 0.5, 0.0011);
        now += (0.25 + 1.4 * held * dice.between(&rng, 0.6, 1.4)) / each;
    }
    var rubs: signal.Filter = .{};
    var gust: stuff.Gust = .{};
    for (push, 0..) |*force, i| {
        const loud = stuff.swells(ask, signal.seconds_at(i) / long, 5, 5);
        const rub = rubs.next(signal.white(&rng), 1300, 0.8).band * 0.05;
        force.* += rub * gust.next(&rng, 5, 0.7) * loud;
    }
    const out = try stuff.rung_hard(ask.gpa, push, hz, &log_modes, stuff.still);
    return dice.finished(out, 0.002, 0.03);
}

/// a wide blade goes round through the air and beats it. numbers: seconds, hz, flutter
fn whoom(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const hz = ask.number(1, 210);
    const flutter = ask.number(2, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var edge: signal.Filter = .{};
    var flaps: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const arc = @sin(std.math.pi * std.math.pow(f32, share, 1.25));
        const swell = std.math.pow(f32, @max(0, arc), 2.2);
        const goes = 0.72 + 0.5 * swell;
        const turns = signal.sine(signal.turn(&flaps, 27 + 16 * swell));
        const beats = 1 - flutter * 0.55 * (0.5 + 0.5 * turns);
        const noise = signal.white(&rng) * swell * beats;
        sample.* = one.next(noise, hz * goes, 4.5).band * 2.6 +
            two.next(noise, hz * 2.3 * goes, 3.5).band * 1.5 +
            edge.next(noise, hz * 7 * goes, 1).band * 0.28 * swell;
    }
    return dice.finished(out, 0.005, 0.03);
}

/// an iron blade goes into ground: one clean cut, it stops
/// numbers: seconds, hz of the iron, how stony
fn bite(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.09);
    const hz = ask.number(1, 1150);
    const stony = ask.number(2, 0.4);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.17);
    var rub: signal.Filter = .{};
    var low: signal.Filter = .{};
    var body: signal.Filter = .{};
    var iron: [3]signal.Mode = @splat(.{});
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(1, now / long);
        const noise = signal.white(&rng);
        const cut = noise * @min(1, now / 0.004) * (1 - share * share);
        const rubs = rub.next(cut, 3600 - 1700 * share, 1.1).band +
            low.next(cut, 1100, 1).band * 0.6;
        var rings: f32 = 0;
        for (&iron, [_]f32{ 1, 1.58, 2.73 }) |*mode, ratio| {
            rings += mode.next(rubs, hz * ratio, 0.13);
        }
        const after = @max(0, now - long * 0.8);
        const stops = body.next(noise, 170 + 260 * @exp(-after * 50), 1.2).band *
            signal.decay(after, 0.12) * @min(1, after * 500);
        sample.* = rubs * 1.2 + rings * 0.09 * (0.4 + stony) + stops * 2.7;
    }
    return dice.finished(out, 0.0008, 0.05);
}
