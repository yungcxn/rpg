//! the sword and his flesh: a heart behind ribs, wet meat, a point through hide, drops on grass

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
    .{ .name = "meat.beat", .make = beat },
    .{ .name = "meat.squelch", .make = squelch },
    .{ .name = "meat.pierce", .make = pierce },
    .{ .name = "meat.chop", .make = chop },
    .{ .name = "meat.spurt", .make = spurt },
};

// seconds one blow of it is heard at most
const fist_rings = 0.5;

/// a blow of a fist from within: driven, its overtones are what a small speaker gives of it
fn fist(out: Samples, rng: *Rng, at: f32, hz: f32, hard: f32, gain: f32) void {
    const start = signal.samples_in(at);
    if (start >= out.len) return;
    var phase: f32 = 0;
    var chest: signal.Filter = .{};
    var ribs: signal.Filter = .{};
    var valve: signal.Filter = .{};
    const lasts = 0.21 * @max(1, 62 / hz) * (0.8 + 0.5 * hard);
    const end = @min(out.len, start + signal.samples_in(fist_rings));
    for (out[start..end], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const falls = hz * (1 + 1.5 * @exp(-now * 30));
        const tone = signal.sine(signal.turn(&phase, falls));
        const driven = std.math.tanh(tone * (1.6 + 3.4 * hard));
        const wave = driven * signal.decay(now, lasts) * @min(1, now * 260);
        const noise = signal.white(rng) * signal.decay(now, 0.045) * @min(1, now * 500);
        const flaps = valve.next(noise, 640, 2.2).band * (0.5 + 0.8 * hard);
        const answered = chest.next(wave, 205, 3).band * 1.1 +
            ribs.next(wave, 430, 3.2).band * (1 + 2.2 * hard);
        sample.* += gain * (wave * 0.3 + answered * 1.25 + flaps * 2);
    }
}

/// a heart behind ribs: two blows each time, the second shorter; the chest answers
/// numbers: hz, beats, seconds from beat to beat, how hard 0 to 1, the next gap's share of each
fn beat(ask: Ask) Error!Samples {
    const hz = ask.number(0, 62);
    const beats = @max(1, stuff.whole(ask.number(1, 1)));
    const gap = ask.number(2, 0.5);
    const hard = ask.number(3, 0.6);
    const hurries = ask.number(4, 1);
    var rng = stuff.for_arms(ask);
    var total: f32 = 0;
    var each = gap;
    for (1..beats) |_| {
        total += each;
        each *= hurries;
    }
    const splits = @min(0.17, each * 0.42);
    const out = try signal.silence(ask.gpa, total + splits + 0.5);
    var at: f32 = 0;
    each = gap;
    for (0..beats) |_| {
        fist(out, &rng, at, hz, hard, 1);
        fist(out, &rng, at + splits * dice.between(&rng, 0.97, 1.03), hz * 1.32, hard, 0.66);
        at += each;
        each *= hurries;
    }
    return dice.finished(out, 0.002, 0.08);
}

/// a skin that bursts
fn bubble(out: Samples, at: f32, hz: f32, gain: f32) void {
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    const lasts = 14 / hz + 0.006;
    var phase: f32 = 0;
    const end = @min(out.len, start + signal.samples_in(lasts * 1.2));
    for (out[start..end], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const own = hz * (1 + 0.9 * now / lasts);
        const fades = signal.decay(now, lasts);
        const wave = signal.sine(signal.turn(&phase, own));
        sample.* += wave * gain * fades * @min(1, now * 1600);
    }
}

// samples from one pull of the meat to the next
const pulls_every = 480;

/// wet meat sucks at what moves in it
/// numbers: seconds, hz low, hz high, 1 drawn out -1 pushed in, how wet
fn squelch(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.3);
    const low = ask.number(1, 320);
    const high = ask.number(2, 1500);
    const way = ask.number(3, 1);
    const wet = ask.number(4, 0.6);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.07);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var place: f32 = 0.5;
    var goal: f32 = 0.5;
    var open: f32 = 0;
    var opens: f32 = 1;
    for (out[0..signal.samples_in(long)], 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        if (i % pulls_every == 0) {
            const trend = if (way > 0) share else 1 - share;
            const leaps = 0.35 * signal.chance(&rng);
            const shakes = 0.12 * (signal.chance(&rng) - 0.5);
            goal = @max(0, @min(1, 0.65 * trend + leaps + shakes));
            opens = if (signal.chance(&rng) < 0.38)
                dice.between(&rng, 0.02, 0.2)
            else
                dice.between(&rng, 0.55, 1);
        }
        place += (goal - place) * 0.0045;
        open += (opens - open) * 0.006;
        const hz = low * std.math.pow(f32, high / low, place);
        const noise = signal.white(&rng) * open * stuff.swells(ask, share, 9, 6);
        sample.* = one.next(noise, hz, 5.5).band * 2.2 + two.next(noise, hz * 2.35, 6).band * 1.1;
    }
    signal.level(out, 1);
    var now: f32 = 0.01;
    while (now < long) {
        const own = dice.spread(&rng, 260, 800);
        const loud = wet * dice.between(&rng, 0.06, 0.24) * stuff.swells(ask, now / long, 8, 5);
        bubble(out, now, own, loud);
        now += signal.wait(&rng, 12 + 22 * wet);
    }
    if (way > 0) bubble(out, long - 0.01, low * 0.8, 0.4);
    return dice.finished(out, 0.003, 0.03);
}

/// a point goes in through hide: it holds a moment, gives, stops dead
/// numbers: seconds, hz of the hide, how hard it stops
fn pierce(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.05);
    const hz = ask.number(1, 1500);
    const stop = ask.number(2, 1);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.16);
    var skin: signal.Filter = .{};
    var body: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const share = @min(1, now / long);
        const gives = @min(1, @max(0, (long - now) * 300));
        const push = noise * std.math.pow(f32, share, 0.7) * gives;
        const through = skin.next(push, hz * (0.7 + 0.8 * share), 1.6).band;
        const after = @max(0, now - long);
        const dead = if (now < long)
            0
        else
            body.next(noise, 210 + 420 * @exp(-after * 60), 1.4).band *
                signal.decay(after, 0.17) * @min(1, after * 700);
        sample.* = through * 1.3 + dead * 3.2 * stop;
    }
    return dice.finished(out, 0.002, 0.04);
}

const bone_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.022 },
    .{ .hz = 1.62, .gain = 1, .ring = 0.016 },
    .{ .hz = 2.7, .gain = 0.8, .ring = 0.01 },
};

/// a cleaver in a side of beef: a full dull blow, the meat closes on it. numbers: size 0 to 1, bone
fn chop(ask: Ask) Error!Samples {
    const size = ask.number(0, 0.5);
    const bone = ask.number(1, 0.3);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, 0.28 + 0.2 * size);
    var shuts: signal.Filter = .{};
    var body: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const front = shuts.next(noise, 380 + 2300 * @exp(-now * 46), 0.8).low *
            signal.decay(now, 0.13 + 0.09 * size);
        const fat = body.next(noise, 330 - 110 * size, 2.4).band *
            signal.decay(now, 0.26 + 0.16 * size);
        const falls = (150 - 45 * size) * (1 + 0.9 * @exp(-now * 45));
        const thump = signal.sine(signal.turn(&phase, falls)) *
            signal.decay(now, 0.16 + 0.08 * size);
        sample.* = @min(1, now / 0.0015) * (front * 1.5 + fat * 2.6 + thump * 0.55);
    }
    if (bone > 0) stuff.strike(out, &rng, 0.011, .{
        .hz = 1150 - 380 * size,
        .modes = &bone_modes,
        .gain = bone * 3,
        .dull = 0.0006,
    });
    return dice.finished(out, 0.0003, 0.05);
}

/// thrown out: a slap of it, then single heavy drops on the ground
/// numbers: seconds, drops a second, how heavy
fn spurt(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.35);
    const many = ask.number(1, 60);
    const heavy = ask.number(2, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var sheet: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const slap = sheet.next(signal.white(&rng), 1700 * @exp(-now * 7) + 450, 1.1).band;
        sample.* = slap * signal.decay(now, 0.15) * @min(1, now / 0.006) * 1.6;
    }
    var now: f32 = 0.03;
    while (now < long) {
        const loud = dice.between(&rng, 0.15, 0.7) * (1 - 0.6 * now / long);
        const own = dice.spread(&rng, 500, 1500) * (1 - 0.35 * heavy);
        stuff.grain(out, &rng, now, own * 1.3, 1.1, 0.013, loud * 1.6);
        bubble(out, now + 0.004, own * 0.6, loud * 0.2);
        now += signal.wait(&rng, many * (1 - 0.55 * now / long));
    }
    return dice.finished(out, 0.0008, 0.03);
}
