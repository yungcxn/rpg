//! the old screen's small speaker: somebody counts in it, dead stations, a word that tears its cone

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
    .{ .name = "wireless.says", .make = says },
    .{ .name = "wireless.dial", .make = dial },
    .{ .name = "wireless.bursts", .make = bursts },
    .{ .name = "wireless.pants", .make = pants },
    .{ .name = "wireless.relay", .make = relay },
};

/// a man, a woman, what is no longer either
const Who = enum(u2) { man, woman, neither };

fn who_of(ask: Ask, index: usize) Who {
    return @fromBackingInt(@as(u2, @intCast(@min(stuff.whole(ask.number(index, 0)), 2))));
}

const folds_hz = std.EnumArray(Who, f32).init(.{ .man = 104, .woman = 172, .neither = 78 });
const throat_long = std.EnumArray(Who, f32).init(.{ .man = 0.17, .woman = 0.148, .neither = 0.24 });

const Speech = struct { seconds: f32, words: usize = 1, who: Who, press: f32 };

/// somebody counts, flat, a word a beat
fn speech(gpa: std.mem.Allocator, rng: *Rng, own: Speech) Error!Samples {
    const count = @max(1, own.words);
    const press = own.press;
    const vol = try gpa.alloc([2]f32, count * 4);
    const open = try gpa.alloc([2]f32, count * 3);
    const hump = try gpa.alloc([2]f32, count * 2);
    const hz = try gpa.alloc([2]f32, count * 2);
    const each = own.seconds / @as(f32, @floatFromInt(count));
    for (0..count) |k| {
        const from = each * @as(f32, @floatFromInt(k));
        const long = each * dice.between(rng, 0.62, 0.84);
        vol[k * 4 ..][0..4].* = .{
            .{ from, 0 },
            .{ from + long * 0.14, 1 },
            .{ from + long * 0.6, 0.8 },
            .{ from + long, 0 },
        };
        open[k * 3 ..][0..3].* = .{
            .{ from, 0.05 },
            .{ from + long * 0.4, dice.between(rng, 0.35, 0.9) },
            .{ from + long, 0.08 },
        };
        const vowels = [_]f32{ 0.2, 0.78, 0.42, 0.3 };
        const vowel = vowels[rng.next() >> 8 & 3];
        hump[k * 2 ..][0..2].* = .{
            .{ from + long * 0.1, vowel },
            .{ from + long * 0.8, dice.between(rng, 0.25, 0.75) },
        };
        const tone = folds_hz.get(own.who) * dice.between(rng, 0.98, 1.03);
        hz[k * 2 ..][0..2].* = .{
            .{ from, tone * (1.04 + 0.3 * press) },
            .{ from + long, tone * 0.93 },
        };
    }
    const strange = own.who == .neither;
    const voice: Throat = .{
        .seconds = own.seconds,
        .length = throat_long.get(own.who),
        .seed = rng.next() >> 8,
        .hz = hz,
        .vol = vol,
        .open = open,
        .hump = hump,
        .press = &.{.{ 0, 0.45 + 0.5 * press }},
        .tight = &.{.{ 0, 0.62 }},
        .breath = &.{.{ 0, 0.12 + 0.25 * press }},
        .wild = &.{.{ 0, 0.05 + 0.5 * press * press + @as(f32, if (strange) 0.3 else 0) }},
        .sub = &.{.{ 0, if (strange) 0.6 else 0.35 * press }},
        .drive = 2.5 * press,
        .bright = 3600,
    };
    return voice.render(gpa);
}

/// what a hand sized paper cone leaves of it; `out` 0 all of it in there, 1 it stands beside you
fn cone(samples: Samples, out: Throat.Curve, torn: f32) void {
    var under: signal.Filter = .{};
    var over: signal.Filter = .{};
    var peak: signal.Filter = .{};
    for (samples, 0..) |*sample, i| {
        const free = Throat.at(out, signal.seconds_at(i));
        const pushed = std.math.tanh(sample.* * (1.4 + 7 * torn)) * (1 - 0.3 * torn);
        const thin = under.next(pushed, 420, 0.8).high;
        const small = over.next(thin, 2500 + 2600 * torn, 0.8).low +
            peak.next(thin, 1150, 2.2).band * 0.9;
        sample.* = small * (1 - free) + sample.* * free * 1.25;
    }
}

/// a snatch of the counting voice
/// numbers: seconds, words, who, press, how far out of the speaker at first, at last
fn says(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.3);
    const press = ask.number(3, 0.2);
    var rng = stuff.for_arms(ask);
    const out = try speech(ask.gpa, &rng, .{
        .seconds = long,
        .words = stuff.whole(ask.number(1, 1)),
        .who = who_of(ask, 2),
        .press = press,
    });
    const first = ask.number(4, 0);
    cone(out, &.{ .{ 0, first }, .{ long * 0.45, ask.number(5, first) } }, press * 0.5);
    return dice.finished(out, 0.004, 0.02);
}

/// the needle runs over the dial: a hum, a word, a code, between them nothing but air
/// numbers: seconds, stations, how loud the air
fn dial(ask: Ask) Error!Samples {
    const is_held = ask.seconds > 0;
    const long = stuff.lasts(ask, 0, 0.3);
    const stations = @max(1, stuff.whole(ask.number(1, 4)));
    const station_count: f32 = @floatFromInt(stations);
    const air = ask.number(2, 0.3);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    const each = long / station_count;
    for (0..stations) |k| {
        const lasts = each * dice.between(&rng, 0.7, 1.15);
        const kind = (k + (rng.next() >> 8 & 1)) % 3;
        const what: Samples = switch (kind) {
            0 => try speech(ask.gpa, &rng, .{
                .seconds = @max(lasts, 0.09),
                .who = if (k % 2 == 0) .man else .woman,
                .press = 0.25,
            }),
            1 => try chord(ask.gpa, &rng, @max(lasts, 0.05)),
            2 => try code(ask.gpa, &rng, @max(lasts, 0.05)),
            else => unreachable,
        };
        // it comes in and is gone as the needle passes
        for (what, 0..) |*sample, i| {
            const share = signal.seconds_at(i) / signal.seconds_at(what.len);
            const passes = std.math.pow(f32, @max(0, @sin(std.math.pi * share)), 0.7);
            sample.* *= passes * dice.between(&rng, 0.98, 1);
        }
        const from = each * @as(f32, @floatFromInt(k));
        signal.add(out, what, from, dice.between(&rng, 0.6, 1));
    }
    var band: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const near = 0.5 + 0.5 * @cos(std.math.tau * share * station_count);
        sample.* += band.next(signal.white(&rng), 900 + 700 * near, 1.6).band * air * near;
        if (is_held) continue;
        const arch = @sin(std.math.pi * std.math.pow(f32, share, 1.3));
        sample.* *= std.math.pow(f32, @max(0, arch), 0.6);
    }
    cone(out, &.{.{ 0, 0 }}, 0.2);
    return dice.finished(out, 0.006, 0.02);
}

/// a dance band that nobody listens to any more: a minor chord, its record worn out of round
fn chord(gpa: std.mem.Allocator, rng: *Rng, long: f32) Error!Samples {
    const out = try signal.silence(gpa, long);
    const root = 196 * std.math.pow(f32, 2, @floor(dice.between(rng, 0, 4)) / 12);
    for ([_]f32{ 1, 1.189, 1.498, 2.378 }) |ratio| {
        var phase: f32 = signal.chance(rng);
        var wow: f32 = 0.3;
        for (out) |*sample| {
            const wobble = 1 + 0.012 * signal.sine(signal.turn(&wow, 3.1));
            const at = signal.turn(&phase, root * ratio * wobble);
            sample.* += (2 * at - 1 + 0.6 * signal.sine(at)) * 0.2;
        }
    }
    return out;
}

/// a key somewhere, still sending
fn code(gpa: std.mem.Allocator, rng: *Rng, long: f32) Error!Samples {
    const out = try signal.silence(gpa, long);
    var phase: f32 = 0;
    var keyed: f32 = 0;
    var is_down = true;
    var left = signal.samples_in(0.045);
    for (out) |*sample| {
        if (left == 0) {
            is_down = !is_down;
            left = signal.samples_in(if (signal.chance(rng) < 0.5) 0.035 else 0.09);
        }
        left -= 1;
        keyed += (@as(f32, if (is_down) 1 else 0) - keyed) * 0.02;
        const tone = signal.sine(signal.turn(&phase, 610));
        sample.* = std.math.tanh(tone * 2) * keyed * 0.5;
    }
    return out;
}

const goes_on_for = 0.34;

/// the blow turns it up: a word tears the cone, is cut off, and after a silence goes on, small
/// numbers: seconds of the word, voices, torn 0 to 1, silence after it, who speaks then (3 nobody)
fn bursts(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.16);
    const voices = @max(1, stuff.whole(ask.number(1, 1)));
    const torn = ask.number(2, 0.5);
    const silent = ask.number(3, 0.14);
    const goes_on = ask.number(4, 0) < 3;
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + if (goes_on) silent + goes_on_for else 0.12);
    for (0..voices) |k| {
        const word = try speech(ask.gpa, &rng, .{
            .seconds = long * dice.between(&rng, 0.85, 1.1),
            .who = @fromBackingInt(@as(u2, @intCast(k % 3))),
            .press = 0.55 + 0.45 * torn,
        });
        // the front is there at once
        const from = @min(word.len, signal.samples_in(long * 0.09));
        signal.add(out, word[from..], 0, 1 / @sqrt(@as(f32, @floatFromInt(voices))));
    }
    signal.level(out, 1);
    cone(out, &.{.{ 0, 0.16 }}, 0.35 + 0.65 * torn);
    signal.level(out, 1);
    // the cone is thrown to its stop, and the case it hangs in answers
    var phase: f32 = 0;
    var slap: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > long) sample.* *= signal.decay(now - long, 0.03);
        const stop = signal.sine(signal.turn(&phase, 118 + 95 * @exp(-now * 30)));
        const flaps = std.math.tanh(2.2 * stop) * signal.decay(now, 0.16 + 0.1 * torn);
        const paper = slap.next(signal.white(&rng), 1700, 0.9).band * signal.decay(now, 0.03);
        sample.* += @min(1, now * 900) * (flaps * (0.35 + 0.25 * torn) + paper * 1.6);
    }
    if (!goes_on) return dice.finished(out, 0.0004, 0.03);
    const rest = try speech(ask.gpa, &rng, .{
        .seconds = goes_on_for,
        .words = 2,
        .who = who_of(ask, 4),
        .press = 0.12,
    });
    cone(rest, &.{.{ 0, 0 }}, 0);
    signal.level(rest, 0.3);
    signal.add(out, rest, long + silent, 1);
    return dice.finished(out, 0.0004, 0.03);
}

/// it runs, and breathes out at each step. numbers: seconds, who, press
fn pants(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.13);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.05);
    const voice = try speech(ask.gpa, &rng, .{
        .seconds = long,
        .who = who_of(ask, 1),
        .press = ask.number(2, 0.4),
    });
    signal.add(out, voice, 0.012, 0.6);
    var mouth: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(1, now / long);
        const breath = mouth.next(signal.white(&rng), 1250 - 500 * share, 3).band *
            @sin(std.math.pi * share) * 0.9;
        const heel = signal.sine(signal.turn(&phase, 96 + 80 * @exp(-now * 45)));
        const foot = std.math.tanh(2 * heel) * signal.decay(now, 0.1) * @min(1, now * 600);
        sample.* += breath + foot * 0.5;
    }
    return dice.finished(out, 0.001, 0.02);
}

const anchor_modes = [_]stuff.Partial{
    .{ .hz = 0.31, .gain = 0.7, .ring = 0.05 },
    .{ .hz = 1, .gain = 1, .ring = 0.034 },
    .{ .hz = 1.73, .gain = 0.9, .ring = 0.026 },
    .{ .hz = 2.94, .gain = 0.7, .ring = 0.016 },
    .{ .hz = 4.6, .gain = 0.5, .ring = 0.01 },
};

/// a relay the size of a fist: its anchor falls, bounces, stays. numbers: hz, how heavy
fn relay(ask: Ask) Error!Samples {
    const hz = ask.number(0, 900);
    const heavy = ask.number(1, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, 0.12 + 0.08 * heavy);
    const falls: stuff.Struck = .{ .hz = hz, .modes = &anchor_modes, .gain = 1, .dull = 0.0006 };
    stuff.strike(out, &rng, 0, falls);
    var bounces = falls;
    bounces.hz = hz * 1.04;
    bounces.gain = 0.45;
    stuff.strike(out, &rng, dice.between(&rng, 0.019, 0.027), bounces);
    var stays = falls;
    stays.hz = hz * 0.97;
    stays.gain = 0.2;
    stuff.strike(out, &rng, dice.between(&rng, 0.036, 0.044), stays);
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const low = signal.sine(signal.turn(&phase, 150));
        sample.* += low * heavy * signal.decay(now, 0.09) * @min(1, now * 700);
    }
    return dice.finished(out, 0.0003, 0.03);
}
