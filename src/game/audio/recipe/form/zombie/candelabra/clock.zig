//! a candle clock: nails sit in the wax and fall into the pan as it burns down, the hour is struck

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
    .{ .name = "clock.stand", .make = stand },
    .{ .name = "clock.nails", .make = nails },
    .{ .name = "clock.ticks", .make = ticks },
    .{ .name = "clock.quivers", .make = quivers },
    .{ .name = "clock.grinds", .make = grinds },
    .{ .name = "clock.intowax", .make = intowax },
    .{ .name = "clock.hour", .make = hour },
};

// a tall rod with arms on it, badly forged: no two of its modes agree
const rod_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.75 },
    .{ .hz = 1.52, .gain = 0.9, .ring = 0.7 },
    .{ .hz = 2.31, .gain = 1, .ring = 0.55 },
    .{ .hz = 3.17, .gain = 1, .ring = 0.5 },
    .{ .hz = 4.42, .gain = 1, .ring = 0.42 },
    .{ .hz = 5.83, .gain = 0.9, .ring = 0.34 },
    .{ .hz = 7.9, .gain = 0.9, .ring = 0.26 },
    .{ .hz = 10.6, .gain = 0.8, .ring = 0.19 },
    .{ .hz = 14.7, .gain = 0.7, .ring = 0.13 },
    .{ .hz = 20.3, .gain = 0.55, .ring = 0.09 },
    .{ .hz = 27.9, .gain = 0.4, .ring = 0.06 },
};
const nail_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.16 },
    .{ .hz = 2.71, .gain = 0.8, .ring = 0.09 },
    .{ .hz = 5.2, .gain = 0.5, .ring = 0.045 },
};
const pan_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.1, .ring = 0.34 },
    .{ .hz = 1.58, .gain = 0.9, .ring = 0.3 },
    .{ .hz = 2.24, .gain = 0.9, .ring = 0.24 },
    .{ .hz = 3.36, .gain = 0.8, .ring = 0.17 },
    .{ .hz = 4.9, .gain = 0.6, .ring = 0.11 },
    .{ .hz = 7.3, .gain = 0.4, .ring = 0.07 },
};
const wheel_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.03 },
    .{ .hz = 1.93, .gain = 0.9, .ring = 0.02 },
    .{ .hz = 3.6, .gain = 0.8, .ring = 0.012 },
    .{ .hz = 6.1, .gain = 0.5, .ring = 0.007 },
};
const case_modes = [_]stuff.Partial{.{ .hz = 1, .gain = 1, .ring = 0.05 }};
// a coil of steel, not a bell
const coil_modes = [_]stuff.Partial{
    .{ .hz = 0.5, .gain = 0.5, .ring = 0.9 },
    .{ .hz = 1, .gain = 1, .ring = 0.8 },
    .{ .hz = 1.02, .gain = 0.6, .ring = 0.8 },
    .{ .hz = 2.42, .gain = 0.9, .ring = 0.55 },
    .{ .hz = 4.33, .gain = 0.8, .ring = 0.36 },
    .{ .hz = 6.71, .gain = 0.6, .ring = 0.22 },
    .{ .hz = 9.6, .gain = 0.45, .ring = 0.13 },
    .{ .hz = 13.2, .gain = 0.3, .ring = 0.08 },
};

/// it is struck, or strikes
/// numbers: hz, how hard, seconds its arms swing on, mass 0 to 1, arms
fn stand(ask: Ask) Error!Samples {
    const hz = ask.number(0, 118);
    const hard = ask.number(1, 0.6);
    const long = ask.number(2, 0.5);
    const heavy = ask.number(3, 0.5);
    const arms = stuff.whole(ask.number(4, 3));
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.2);
    var modes = rod_modes;
    for (&modes) |*mode| mode.ring *= long;
    stuff.strike(out, &rng, 0, .{
        .hz = hz,
        .modes = &modes,
        .gain = 1,
        .dull = 0.0009 - 0.0005 * hard,
    });
    stuff.grain(out, &rng, 0, 3400, 0.5, 0.03, 34 * hard);
    // each arm hits the ground a moment after the shaft
    for (0..arms) |k| {
        const nth: f32 = @floatFromInt(k);
        const at = 0.013 + 0.019 * nth * dice.between(&rng, 0.7, 1.4);
        stuff.strike(out, &rng, at, .{
            .hz = hz * dice.between(&rng, 2.1, 4.3),
            .modes = modes[0..8],
            .gain = 0.42 * dice.between(&rng, 0.6, 1),
            .dull = 0.001,
        });
        stuff.grain(out, &rng, at, 2600, 0.6, 0.02, 17 * hard);
    }
    var beats: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        // they swing: what they ring beats against itself
        const beat = 0.5 + 0.5 * signal.sine(signal.turn(&beats, 9.5));
        sample.* *= 1 - 0.45 * beat * @min(1, now * 8);
    }
    signal.level(out, 1);
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const low = signal.sine(signal.turn(&phase, 62 + 80 * @exp(-now * 34)));
        sample.* += low * heavy * 0.8 * signal.decay(now, 0.26) * @min(1, now * 600);
    }
    return dice.finished(out, 0.0002, 0.12);
}

/// one falls into the pan, leaps, leaps lower, rolls, lies
fn nail(out: Samples, rng: *Rng, at: f32, hz: f32, pan: f32, loud: f32) void {
    var now = at;
    var gap = dice.between(rng, 0.085, 0.13);
    var hits = loud;
    const own = hz * dice.between(rng, 0.92, 1.1);
    while (gap > 0.008 and hits > 0.02) {
        stuff.strike(out, rng, now, .{
            .hz = own * dice.between(rng, 0.97, 1.03),
            .modes = &nail_modes,
            .gain = hits * 0.6,
            .dull = 0.00025,
        });
        stuff.strike(out, rng, now, .{
            .hz = pan * dice.between(rng, 0.995, 1.005),
            .modes = &pan_modes,
            .gain = hits,
            .dull = 0.0005,
        });
        now += gap;
        gap *= dice.between(rng, 0.55, 0.72);
        hits *= 0.6;
    }
}

/// the wax has burnt down to a nail, and it falls
/// numbers: silence, nails, seconds they take, hz of the nail, hz of the pan
fn nails(ask: Ask) Error!Samples {
    const silent = ask.number(0, 0.35);
    const many = @max(1, stuff.whole(ask.number(1, 1)));
    const long = ask.number(2, 0.3);
    const hz = ask.number(3, 3100);
    const pan = ask.number(4, 620);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, silent + long + 0.75);
    for (0..many) |k| {
        const at = if (many == 1) silent else at: {
            const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(many - 1));
            const falls = silent + long * std.math.pow(f32, share, 1.5);
            break :at falls + dice.between(&rng, 0, 0.02);
        };
        const own = hz * dice.between(&rng, 0.8, 1.25);
        nail(out, &rng, at, own, pan, dice.between(&rng, 0.6, 1));
    }
    return dice.finished(out, 0.0002, 0.15);
}

/// the wax works in itself: it ticks, unevenly even, as a clock in another room
/// numbers: seconds, ticks a second at first, at last, hz
fn ticks(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.4);
    const from = ask.number(1, 5);
    const to = ask.number(2, 5);
    const hz = ask.number(3, 1250);
    var rng = stuff.for_arms(ask);
    const rest: f32 = if (ask.seconds > 0) 0 else 0.08;
    const out = try signal.silence(ask.gpa, long + rest);
    var now: f32 = 0.004;
    var is_tick = true;
    while (now < long - 0.02) : (is_tick = !is_tick) {
        const share = now / long;
        stuff.strike(out, &rng, now, .{
            .hz = hz * @as(f32, if (is_tick) 1 else 0.79),
            .modes = &wheel_modes,
            .gain = if (is_tick) 1 else 0.75,
            .dull = 0.0004,
        });
        stuff.strike(out, &rng, now + 0.008, .{
            .hz = hz * 1.6,
            .modes = &wheel_modes,
            .gain = 0.3,
            .dull = 0.0004,
        });
        stuff.strike(out, &rng, now, .{
            .hz = 260,
            .modes = &case_modes,
            .gain = 0.35,
            .dull = 0.002,
        });
        now += 1 / (from + (to - from) * share);
    }
    return dice.finished(out, 0.0004, 0.02);
}

const hum_ratios = [_]f32{ 1, 1.52, 2.31, 3.17 };
const hum_gains = [_]f32{ 0.7, 0.8, 0.6, 0.4 };

/// it goes through the air and its arms hum
/// numbers: seconds, hz at first, at last, when it is fastest as a share
fn quivers(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.25);
    const from = ask.number(1, 170);
    const to = ask.number(2, 260);
    const peak = ask.number(3, 0.85);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var phases: [4]f32 = .{ 0, 0.3, 0.6, 0.1 };
    var air: signal.Filter = .{};
    var beat: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const fast = if (share < peak)
            std.math.pow(f32, share / peak, 1.7)
        else
            std.math.pow(f32, (1 - share) / (1 - peak), 0.8);
        const hz = from * std.math.pow(f32, to / from, share);
        var sum: f32 = 0;
        for (&phases, hum_ratios, hum_gains) |*phase, ratio, loud| {
            sum += std.math.tanh(1.8 * signal.sine(signal.turn(phase, hz * ratio))) * loud;
        }
        const shakes = 0.6 + 0.4 * signal.sine(signal.turn(&beat, 21));
        const wind = air.next(signal.white(&rng), hz * 5, 1.2).band * 0.9;
        sample.* = fast * (sum * 0.35 * shakes + wind);
    }
    return dice.finished(out, 0.006, 0.012);
}

/// the foot of it is turned on a stone. numbers: seconds, hz, how it catches 0 to 1
fn grinds(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.4);
    const hz = ask.number(1, 150);
    const catching = ask.number(2, 0.5);
    var rng = stuff.for_arms(ask);
    const push = try signal.silence(ask.gpa, long + 0.05);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var gust: stuff.Gust = .{};
    var now: f32 = 0;
    while (now < long) {
        const loud = stuff.swells(ask, now / long, 6, 4) * dice.between(&rng, 0.25, 1);
        stuff.shove(push, &rng, now, loud, 0.0008);
        const gap = dice.between(&rng, 0.002, 0.007);
        const catches: f32 = if (signal.chance(&rng) < 0.13) 1 else 0;
        now += gap * (1 + 5 * catching * catches);
    }
    for (push, 0..) |*force, i| {
        const rubs = signal.white(&rng) * 0.05 * gust.next(&rng, 18, 1);
        force.* += rubs * stuff.swells(ask, @min(1, signal.seconds_at(i) / long), 6, 4);
    }
    for (rod_modes[0..9]) |partial| {
        var mode: signal.Mode = .{};
        for (out, push) |*sample, force| {
            sample.* += partial.gain * mode.next(force, hz * partial.hz, partial.ring * 0.3);
        }
    }
    return dice.finished(out, 0.004, 0.03);
}

const swallowed_ratios = [_]f32{ 0.24, 1, 2.71 };
const swallowed_gains = [_]f32{ 0.5, 0.5, 0.25 };

/// the wax rises, and it takes the nails back, one by one. numbers: seconds, nails, hz
fn intowax(ask: Ask) Error!Samples {
    const long = ask.number(0, 1);
    const many = stuff.whole(ask.number(1, 8));
    const hz = ask.number(2, 2600);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.06);
    const count: f32 = @floatFromInt(many);
    const rises = 0.09;
    for (0..many) |k| {
        const nth: f32 = @floatFromInt(k);
        const at = long * std.math.pow(f32, (nth + 0.6) / count, 0.72);
        // backwards: it grows out of nothing and is swallowed
        const start = signal.samples_in(@max(0, at - rises));
        const own = hz * (0.7 + 0.5 * nth / count) * dice.between(&rng, 0.97, 1.03);
        var phases: [3]f32 = @splat(0);
        for (out[start..], 0..) |*sample, i| {
            const share = signal.seconds_at(i) / rises;
            if (share >= 1) break;
            const loud = std.math.pow(f32, share, 3) * @min(1, (1 - share) * 40);
            for (&phases, swallowed_ratios, swallowed_gains) |*phase, ratio, part| {
                const wave = signal.sine(signal.turn(phase, own * ratio));
                sample.* += wave * loud * part * (0.5 + 0.5 * nth / count);
            }
        }
        stuff.grain(out, &rng, at, 420, 2, 0.02, 1.6);
    }
    return dice.finished(out, 0.002, 0.03);
}

/// the hour is struck. numbers: hz, seconds, strokes, seconds between
fn hour(ask: Ask) Error!Samples {
    const hz = ask.number(0, 236);
    const long = ask.number(1, 1.1);
    const many = @max(1, stuff.whole(ask.number(2, 1)));
    const gap = ask.number(3, 0.4);
    var rng = stuff.for_arms(ask);
    const total = gap * @as(f32, @floatFromInt(many - 1)) + long;
    const out = try signal.silence(ask.gpa, total);
    var modes = coil_modes;
    for (&modes) |*mode| mode.ring *= long * 0.62;
    for (0..many) |k| {
        const at = gap * @as(f32, @floatFromInt(k));
        stuff.strike(out, &rng, at, .{ .hz = hz, .modes = &modes, .gain = 1, .dull = 0.0009 });
        stuff.grain(out, &rng, at, 900, 1, 0.012, 2);
    }
    return dice.finished(out, 0.0003, 0.2);
}
