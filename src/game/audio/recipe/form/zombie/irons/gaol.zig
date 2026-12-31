//! the house the irons were torn from: cell doors, a bolt, the warder with his keys, a corridor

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
    .{ .name = "gaol.gate", .make = gate },
    .{ .name = "gaol.bolt", .make = bolt },
    .{ .name = "gaol.warder", .make = warder },
    .{ .name = "gaol.doors", .make = doors },
};

const gate_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 0.9, .ring = 0.42 },
    .{ .hz = 1.41, .gain = 0.9, .ring = 0.42 },
    .{ .hz = 1.97, .gain = 1.1, .ring = 0.42 },
    .{ .hz = 2.66, .gain = 1, .ring = 0.38 },
    .{ .hz = 3.52, .gain = 1.1, .ring = 0.35 },
    .{ .hz = 4.71, .gain = 1.1, .ring = 0.31 },
    .{ .hz = 6.28, .gain = 1.1, .ring = 0.27 },
    .{ .hz = 8.4, .gain = 1, .ring = 0.22 },
    .{ .hz = 11.6, .gain = 0.9, .ring = 0.17 },
    .{ .hz = 15.7, .gain = 0.8, .ring = 0.13 },
    .{ .hz = 21.9, .gain = 0.6, .ring = 0.09 },
    .{ .hz = 29.3, .gain = 0.45, .ring = 0.06 },
};
const bolt_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.09 },
    .{ .hz = 1.67, .gain = 1, .ring = 0.075 },
    .{ .hz = 2.75, .gain = 0.9, .ring = 0.06 },
    .{ .hz = 4.3, .gain = 0.7, .ring = 0.04 },
    .{ .hz = 6.9, .gain = 0.5, .ring = 0.025 },
};
const heel_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.05 },
    .{ .hz = 1.9, .gain = 0.9, .ring = 0.035 },
    .{ .hz = 3.3, .gain = 0.8, .ring = 0.022 },
    .{ .hz = 6.1, .gain = 0.5, .ring = 0.012 },
};
const key_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.11 },
    .{ .hz = 1.48, .gain = 0.8, .ring = 0.08 },
    .{ .hz = 2.2, .gain = 0.6, .ring = 0.05 },
};

/// a door of bars falls into its frame
fn swung(out: Samples, rng: *Rng, hz: f32, ring: f32) void {
    var modes = gate_modes;
    for (&modes) |*mode| mode.ring *= ring;
    stuff.strike(out, rng, 0, .{ .hz = hz, .modes = &modes, .gain = 1, .dull = 0.0005 });
    stuff.strike(out, rng, dice.between(rng, 0.021, 0.034), .{
        .hz = hz * 1.013,
        .modes = &modes,
        .gain = 0.5,
        .dull = 0.0008,
    });
    stuff.grain(out, rng, 0, 3300, 0.6, 0.03, 6);
}

const walls = [_]f32{ 0.115, 0.187, 0.296, 0.433, 0.602, 0.81, 1.07 };
// each wall is rough: it gives it back smeared over some milliseconds
const rough_late = [_]usize{ 0, 97, 251, 433, 787 };
const rough_share = [_]f32{ 0.6, 0.5, -0.4, 0.35, -0.25 };

/// what a stone corridor makes of it: each wall further, darker, later
fn corridor(gpa: std.mem.Allocator, near: []const f32, share: f32, long: f32) Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(near.len) + long);
    signal.add(out, near, 0, 1);
    if (share <= 0) return out;
    for (walls, 0..) |wall, k| {
        if (wall > long) break;
        const nth: f32 = @floatFromInt(k);
        var dark: signal.Filter = .{};
        var thin: signal.Filter = .{};
        const start = signal.samples_in(wall);
        const loud = share * std.math.pow(f32, 0.74, nth);
        const dark_hz = 1900 * std.math.pow(f32, 0.84, nth);
        for (near, 0..) |value, i| {
            const heard = thin.next(dark.next(value, dark_hz, 0.7).low, 210, 0.7).high * loud;
            for (rough_late, rough_share) |late, part| {
                if (start + i + late < out.len) out[start + i + late] += heard * part;
            }
        }
    }
    return out;
}

/// a door of bars is thrown shut, in a house of stone
/// numbers: hz, ring, mass, how much of the house, seconds of it
fn gate(ask: Ask) Error!Samples {
    const hz = ask.number(0, 170);
    const ring = ask.number(1, 0.6);
    const heavy = ask.number(2, 0.5);
    const house = ask.number(3, 0.4);
    const long = ask.number(4, 0.7);
    var rng = stuff.for_arms(ask);
    const near = try signal.silence(ask.gpa, 0.12 + 0.8 * ring);
    swung(near, &rng, hz, ring);
    signal.level(near, 1);
    var phase: f32 = 0;
    for (near, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const low = signal.sine(signal.turn(&phase, 84 + 70 * @exp(-now * 38)));
        sample.* += low * heavy * 0.5 * signal.decay(now, 0.24) * @min(1, now * 600);
    }
    return dice.finished(try corridor(ask.gpa, near, house, long), 0.0003, 0.12);
}

/// a bolt shot home: iron over iron, then its stop
/// numbers: seconds, hz, how hard it stops, how much of the house
fn bolt(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.09);
    const hz = ask.number(1, 640);
    const stops = ask.number(2, 0.8);
    const house = ask.number(3, 0.25);
    var rng = stuff.for_arms(ask);
    const near = try signal.silence(ask.gpa, long + 0.2);
    const push = try signal.silence(ask.gpa, signal.seconds_at(near.len));
    for (push[0..signal.samples_in(long)], 0..) |*force, i| {
        const share = signal.seconds_at(i) / long;
        const teeth: f32 = if (signal.chance(&rng) < 0.02) 5 else 0.5;
        force.* = signal.white(&rng) * teeth * share * 0.05;
    }
    for (bolt_modes) |partial| {
        var mode: signal.Mode = .{};
        for (near, push) |*sample, force| {
            sample.* += partial.gain * mode.next(force, hz * partial.hz, 0.03);
        }
    }
    stuff.strike(near, &rng, long, .{
        .hz = hz * 0.8,
        .modes = &bolt_modes,
        .gain = stops,
        .dull = 0.0007,
    });
    stuff.strike(near, &rng, long + 0.017, .{
        .hz = hz * 0.83,
        .modes = &bolt_modes,
        .gain = stops * 0.4,
        .dull = 0.0007,
    });
    return dice.finished(try corridor(ask.gpa, near, house, 0.45), 0.002, 0.08);
}

/// somebody comes down the corridor behind him, keys on a ring
/// numbers: seconds, steps a second, hz of the keys, how near 0 to 1
fn warder(ask: Ask) Error!Samples {
    const is_held = ask.seconds > 0;
    const long = stuff.lasts(ask, 0, 1.2);
    const pace = ask.number(1, 1.7);
    const hz = ask.number(2, 2300);
    const near = ask.number(3, 0.4);
    var rng = stuff.for_arms(ask);
    const dry = try signal.silence(ask.gpa, long);
    // a whole number of steps, so the loop runs into itself
    const steps = @max(2, stuff.whole(@round(long * pace)));
    const each = long / @as(f32, @floatFromInt(steps));
    for (0..steps) |k| {
        const at = each * @as(f32, @floatFromInt(k)) + 0.012;
        const side: f32 = if (k % 2 == 0) 1 else 0.86;
        stuff.strike(dry, &rng, at, .{
            .hz = 205 * side,
            .modes = &heel_modes,
            .gain = 1,
            .dull = 0.0013,
        });
        stuff.strike(dry, &rng, at + 0.055, .{
            .hz = 330 * side,
            .modes = &heel_modes,
            .gain = 0.4,
            .dull = 0.0009,
        });
        stuff.grain(dry, &rng, at, 150, 1.3, 0.09, 1.5);
        for (0..3 + (rng.next() >> 8) % 3) |j| {
            const swings = at + each * 0.4 + 0.022 * @as(f32, @floatFromInt(j));
            stuff.strike(dry, &rng, swings + dice.between(&rng, 0, 0.015), .{
                .hz = hz * dice.between(&rng, 0.75, 1.3),
                .modes = &key_modes,
                .gain = 0.16 * dice.between(&rng, 0.4, 1),
                .dull = 0.0005,
            });
        }
    }
    const out = try corridor(ask.gpa, dry, 0.3 - 0.14 * near, 0.5);
    // what runs over its end is there again at its start
    if (is_held) for (out[dry.len..], 0..) |value, i| {
        out[i % dry.len] += value;
    };
    var far: signal.Filter = .{};
    for (out) |*sample| sample.* = far.next(sample.*, 1500 + 4500 * near, 0.7).low;
    return dice.finished(if (is_held) out[0..dry.len] else out, 0.002, 0.05);
}

/// one door falls shut, and down the whole corridor the others do
/// numbers: doors, seconds they take, hz, seconds till the first
fn doors(ask: Ask) Error!Samples {
    const many = stuff.whole(ask.number(0, 3));
    const long = ask.number(1, 1);
    const hz = ask.number(2, 170);
    const starts = ask.number(3, 0.34);
    var rng = stuff.for_arms(ask);
    const dry = try signal.silence(ask.gpa, long + 0.35);
    const count: f32 = @floatFromInt(@max(1, many));
    for (0..many) |k| {
        const share = @as(f32, @floatFromInt(k)) / count;
        const one = try signal.silence(ask.gpa, 0.34);
        swung(one, &rng, hz * dice.between(&rng, 0.86, 1.2), 0.45);
        var dark: signal.Filter = .{};
        const dark_hz = 2600 * std.math.pow(f32, 0.36, share);
        for (one) |*sample| sample.* = dark.next(sample.*, dark_hz, 0.7).low;
        signal.level(one, std.math.pow(f32, 0.3, share));
        const at = starts + (long - starts) * share + dice.between(&rng, 0, 0.05);
        signal.add(dry, one, at, 1);
    }
    return dice.finished(try corridor(ask.gpa, dry, 0.7, 1.1), 0.002, 0.2);
}
