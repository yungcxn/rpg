//! no box, a mouth on a chain: lips, a tongue, teeth, what it chews, its belly, what it throws up

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "gullet.teeth", .make = teeth },
    .{ .name = "gullet.chews", .make = chews },
    .{ .name = "gullet.downs", .make = downs },
    .{ .name = "gullet.belly", .make = belly },
    .{ .name = "gullet.lips", .make = lips },
    .{ .name = "gullet.licks", .make = licks },
    .{ .name = "gullet.retch", .make = retch },
};

const tooth_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.02 },
    .{ .hz = 1.63, .gain = 1.1, .ring = 0.018 },
    .{ .hz = 2.71, .gain = 1.1, .ring = 0.013 },
    .{ .hz = 4.2, .gain = 0.9, .ring = 0.008 },
    .{ .hz = 6.6, .gain = 0.6, .ring = 0.005 },
};
const skull_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.2, .ring = 0.07 },
    .{ .hz = 1.58, .gain = 0.9, .ring = 0.05 },
    .{ .hz = 2.4, .gain = 0.7, .ring = 0.03 },
};
const shell_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.012 },
    .{ .hz = 1.7, .gain = 0.9, .ring = 0.009 },
    .{ .hz = 2.9, .gain = 0.7, .ring = 0.006 },
};
const jaw_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.03 },
    .{ .hz = 1.9, .gain = 0.9, .ring = 0.02 },
    .{ .hz = 3.1, .gain = 0.7, .ring = 0.012 },
};

/// two rows of teeth meet, never all of them at once; the skull behind them answers
fn row(out: Samples, rng: *Rng, at: f32, many: usize, hz: f32, loud: f32) void {
    for (0..many) |k| {
        const nth: f32 = @floatFromInt(k);
        stuff.strike(out, rng, at + 0.0035 * nth * dice.between(rng, 0.4, 1.6), .{
            .hz = hz * dice.between(rng, 0.75, 1.4),
            .modes = &tooth_modes,
            .gain = loud * (if (k == 0) 1 else dice.between(rng, 0.3, 0.8)),
            .dull = 0.0004,
        });
    }
    stuff.strike(out, rng, at, .{
        .hz = hz * 0.27,
        .modes = &skull_modes,
        .gain = loud * 0.8,
        .dull = 0.0018,
    });
    stuff.grain(out, rng, at, 4200, 0.7, 0.008, loud * 5);
}

/// something heavy under a sound: its pitch falls from `hz` and `more` to `hz`
const Weight = struct {
    hz: f32,
    more: f32,
    falls: f32,
    gain: f32,
    long: f32,
    rises: f32,
    phase: f32 = 0,

    fn next(self: *Weight, now: f32) f32 {
        const hz = self.hz + self.more * @exp(-now * self.falls);
        const wave = std.math.tanh(1.8 * signal.sine(signal.turn(&self.phase, hz)));
        return self.gain * wave * signal.decay(now, self.long) * @min(1, now * self.rises);
    }
};

/// numbers: teeth, hz, how hard, weight of the jaw 0 to 1, chatters after it
fn teeth(ask: Ask) Error!Samples {
    const many = @max(1, stuff.whole(ask.number(0, 5)));
    const hz = ask.number(1, 1300);
    const hard = ask.number(2, 0.6);
    const jaw = ask.number(3, 0.4);
    const chatters = stuff.whole(ask.number(4, 0));
    var rng = stuff.for_arms(ask);
    const total = 0.2 + 0.06 * @as(f32, @floatFromInt(chatters)) + 0.1 * jaw;
    const out = try signal.silence(ask.gpa, total);
    row(out, &rng, 0, many, hz, hard);
    var at: f32 = 0;
    for (0..chatters) |k| {
        at += dice.between(&rng, 0.045, 0.07);
        const loud = hard * 0.4 * std.math.pow(f32, 0.7, @floatFromInt(k));
        row(out, &rng, at, 2, hz * 1.15, loud);
    }
    signal.level(out, 1);
    var weight: Weight = .{
        .hz = 78,
        .more = 85,
        .falls = 36,
        .gain = jaw * 0.55,
        .long = 0.2,
        .rises = 700,
    };
    for (out, 0..) |*sample, i| sample.* += weight.next(signal.seconds_at(i));
    return dice.finished(out, 0.0003, 0.05);
}

/// spit and flesh between them, from `at` on for `long` seconds, `each` of them a second
const Slops = struct { at: f32, long: f32, each: f32, loud: f32, size: f32 };

/// suction that lets go, again and again, no two alike
fn slops(out: Samples, rng: *Rng, how: Slops) void {
    var now: f32 = 0;
    while (now < how.long) {
        const share = now / how.long;
        const start = signal.samples_in(how.at + now);
        if (start >= out.len) return;
        const hz = dice.spread(rng, 260, 900) / how.size;
        const holds = dice.between(rng, 0.012, 0.04) * how.size;
        const loud = how.loud * dice.between(rng, 0.25, 1) * @min(1, (1 - share) * 4);
        var phase: f32 = 0;
        var mouth: signal.Filter = .{};
        for (out[start..], 0..) |*sample, i| {
            const part = signal.seconds_at(i) / holds;
            if (part >= 1) break;
            // a bubble in a wet place: it climbs as it shuts
            const wave = signal.sine(signal.turn(&phase, hz * (1 + 1.5 * part * part)));
            const arch = @sin(std.math.pi * std.math.pow(f32, part, 0.5));
            const wet = mouth.next(signal.white(rng), hz * 2.6, 3).band * 1.5;
            sample.* += loud * arch * (wave * 0.6 + wet);
        }
        stuff.grain(out, rng, how.at + now + holds, hz * 4, 1.4, 0.007, loud * 1.6);
        now += signal.wait(rng, how.each);
    }
}

/// what is between them gives: shell, then what was in it
/// numbers: how hard 0 to 1, shell 0 to 1, wet 0 to 1, seconds
fn chews(ask: Ask) Error!Samples {
    const hard = ask.number(0, 0.6);
    const shell = ask.number(1, 0.6);
    const wet = ask.number(2, 0.5);
    const long = ask.number(3, 0.24);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.1);
    row(out, &rng, 0, 4, 1150, 0.8);
    var now: f32 = 0.002;
    while (now < long * 0.75) {
        const left = std.math.pow(f32, 1 - now / (long * 0.75), 1.4);
        const hz = dice.spread(&rng, 650, 3200);
        stuff.strike(out, &rng, now, .{
            .hz = hz,
            .modes = &shell_modes,
            .gain = shell * left * dice.between(&rng, 0.2, 1),
            .dull = 0.0006,
        });
        stuff.grain(out, &rng, now, hz * 1.6, 0.7, 0.009, shell * left * 7);
        now += signal.wait(&rng, 60 + 220 * left);
    }
    slops(out, &rng, .{ .at = 0.02, .long = long, .each = 45, .loud = wet * 0.8, .size = 1.2 });
    signal.level(out, 1);
    var weight: Weight = .{
        .hz = 70,
        .more = 90,
        .falls = 32,
        .gain = hard * 0.55,
        .long = 0.2,
        .rises = 700,
    };
    for (out[0..signal.samples_in(long)], 0..) |*sample, i| {
        sample.* += weight.next(signal.seconds_at(i));
    }
    return dice.finished(out, 0.0003, 0.05);
}

/// down it goes: the throat shuts over it, it sinks, the hollow under it opens. numbers: size
fn downs(ask: Ask) Error!Samples {
    const size = ask.number(0, 1);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, 0.36);
    slops(out, &rng, .{ .at = 0, .long = 0.05, .each = 50, .loud = 0.4, .size = size });
    const starts = 0.02;
    var phase: f32 = 0;
    var neck: signal.Filter = .{};
    for (out[signal.samples_in(starts)..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > 0.3) break;
        const hz = Throat.at(&.{
            .{ 0, 210 }, .{ 0.05, 390 }, .{ 0.09, 170 }, .{ 0.2, 105 }, .{ 0.3, 92 },
        }, now) / size;
        const push = Throat.at(&.{
            .{ 0, 0 }, .{ 0.03, 0.7 }, .{ 0.06, 0.12 }, .{ 0.09, 1 }, .{ 0.3, 0 },
        }, now);
        const wave = signal.sine(signal.turn(&phase, hz));
        sample.* += push * (wave + neck.next(signal.white(&rng), hz * 3.4, 4).band * 0.9);
    }
    stuff.grain(out, &rng, starts + 0.052, 1500, 3, 0.008, 2);
    return dice.finished(out, 0.002, 0.04);
}

/// it has not had enough: air moves in it, far in, in bubbles as big as heads
/// numbers: seconds, hz, growl 0 to 1
fn belly(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.8);
    const hz = ask.number(1, 130);
    const growl = ask.number(2, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var now: f32 = 0;
    while (now < long) {
        const goes = dice.between(&rng, 0.06, 0.2);
        const own = hz * dice.spread(&rng, 0.8, 2.2);
        const bends = dice.between(&rng, 0.7, 1.7);
        const loud = dice.between(&rng, 0.3, 1) * stuff.swells(ask, now / long, 5, 3);
        var phase: f32 = 0;
        for (out[signal.samples_in(now)..], 0..) |*sample, i| {
            const share = signal.seconds_at(i) / goes;
            if (share >= 1) break;
            const turned = signal.turn(&phase, own * std.math.pow(f32, bends, share));
            const wave = std.math.tanh((1 + 3 * growl) * signal.sine(turned));
            const arch = @sin(std.math.pi * share);
            sample.* += loud * wave * arch * (0.75 + 0.25 * signal.white(&rng));
        }
        now += dice.between(&rng, 0.03, 0.16);
    }
    var wall: signal.Filter = .{};
    for (out) |*sample| sample.* = wall.next(sample.*, 620, 0.8).low;
    return dice.finished(out, 0.01, 0.05);
}

/// it opens, and what stuck to it parts. numbers: seconds, how wet, a jaw that cracks 0 to 1
fn lips(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.16);
    const wet = ask.number(1, 0.6);
    const cracks = ask.number(2, 0.6);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.08);
    slops(out, &rng, .{ .at = 0, .long = long, .each = 60, .loud = wet, .size = 0.9 });
    for (0..3) |k| {
        const nth: f32 = @floatFromInt(k);
        stuff.strike(out, &rng, long * 0.2 + 0.011 * nth, .{
            .hz = 560 * (1 + 0.2 * nth),
            .modes = &jaw_modes,
            .gain = cracks * (1 - 0.3 * nth),
            .dull = 0.0006,
        });
    }
    return dice.finished(out, 0.001, 0.03);
}

/// a tongue comes out for something. numbers: seconds, wet, 1 it slides out, 0 it draws in
fn licks(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.2);
    const wet = ask.number(1, 0.6);
    const goes_out = ask.number(2, 1) > 0.5;
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.04);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var gust: stuff.Gust = .{};
    for (out[0..signal.samples_in(long)], 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const way = if (goes_out) share else 1 - share;
        const loud = @sin(std.math.pi * std.math.pow(f32, share, 0.8));
        const noise = signal.white(&rng) * gust.next(&rng, 42, 1.2) * loud;
        const near = one.next(noise, 480 + 1100 * way, 4).band * 1.2;
        sample.* = near + two.next(noise, 1700 + 1500 * way, 3).band * 0.6;
    }
    signal.level(out, 1);
    slops(out, &rng, .{ .at = 0.01, .long = long * 0.9, .each = 38, .loud = wet, .size = 0.8 });
    return dice.finished(out, 0.004, 0.02);
}

/// it can not keep it: the throat heaves, and out it comes
/// numbers: seconds, size, how loud the flood, silence, times its teeth shut after it
fn retch(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.5);
    const size = ask.number(1, 1.2);
    const flood = ask.number(2, 0.7);
    const silent = ask.number(3, 0.3);
    const after = stuff.whole(ask.number(4, 2));
    var rng = stuff.for_arms(ask);
    const total = long + silent + 0.15 * @as(f32, @floatFromInt(after)) + 0.15;
    const out = try signal.silence(ask.gpa, total);
    const voice: Throat = .{
        .seconds = long * 0.75,
        .length = 0.24 * size,
        .seed = rng.next() >> 8,
        .hz = &.{ .{ 0, 92 / size }, .{ long * 0.12, 170 / size }, .{ long * 0.7, 66 / size } },
        .vol = &.{ .{ 0, 0.4 }, .{ long * 0.06, 1 }, .{ long * 0.4, 0.8 }, .{ long * 0.74, 0 } },
        .press = &.{.{ 0, 0.85 }},
        .open = &.{ .{ 0, 0.4 }, .{ long * 0.1, 1 }, .{ long * 0.7, 0.6 } },
        .hump = &.{ .{ 0, 0.25 }, .{ long * 0.3, 0.45 } },
        .tight = &.{.{ 0, 0.55 }},
        .breath = &.{.{ 0, 0.4 }},
        .jet = &.{.{ 0, 0.25 }},
        .wild = &.{.{ 0, 0.75 }},
        .sub = &.{.{ 0, 0.7 }},
        .chest = 0.5,
        .drive = 2.4,
        .bright = 3400,
    };
    signal.add(out, try voice.render(ask.gpa), 0, 1);
    signal.level(out, 1);
    var body: signal.Filter = .{};
    var top: signal.Filter = .{};
    var gust: stuff.Gust = .{};
    var weight: Weight = .{
        .hz = 60,
        .more = 90,
        .falls = 26,
        .gain = 0.8,
        .long = 0.3,
        .rises = 600,
    };
    for (out[0..signal.samples_in(long)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const noise = signal.white(&rng) * gust.next(&rng, 30, 0.9);
        const pours = @min(1, share * 20) * std.math.pow(f32, 1 - share, 1.7);
        const near = body.next(noise, 520, 0.8).band * 1.8;
        const high = top.next(noise, 2100 - 1200 * share, 1).band * 0.9;
        sample.* += flood * pours * (near + high);
        sample.* += weight.next(now);
    }
    slops(out, &rng, .{
        .at = 0.04,
        .long = long * 0.9,
        .each = 55,
        .loud = 0.5 * flood,
        .size = 1.3,
    });
    for (0..after) |k| {
        const nth: f32 = @floatFromInt(k);
        const at = long + silent + 0.13 * nth * dice.between(&rng, 0.9, 1.2);
        row(out, &rng, at, 3, 1200, 0.07 * std.math.pow(f32, 0.7, nth));
    }
    return dice.finished(out, 0.0006, 0.05);
}
