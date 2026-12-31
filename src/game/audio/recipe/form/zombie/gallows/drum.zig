//! a hanging, done in order: a winch, a rope that runs off, its end, a drum under cloth, the trap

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
    .{ .name = "drum.roll", .make = roll },
    .{ .name = "drum.stroke", .make = stroke },
    .{ .name = "drum.trap", .make = trap },
    .{ .name = "drum.ratchet", .make = ratchet },
    .{ .name = "drum.snaps", .make = snaps },
    .{ .name = "drum.boards", .make = boards },
    .{ .name = "drum.runsoff", .make = runsoff },
};

const skin_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.3, .ring = 0.19 },
    .{ .hz = 1.59, .gain = 1, .ring = 0.12 },
    .{ .hz = 2.14, .gain = 0.7, .ring = 0.09 },
    .{ .hz = 2.65, .gain = 0.5, .ring = 0.06 },
};
const plank_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.3, .ring = 0.2 },
    .{ .hz = 1.44, .gain = 1.1, .ring = 0.16 },
    .{ .hz = 2.03, .gain = 1.2, .ring = 0.13 },
    .{ .hz = 2.9, .gain = 1.2, .ring = 0.1 },
    .{ .hz = 4.2, .gain = 1.2, .ring = 0.07 },
    .{ .hz = 6.4, .gain = 1.1, .ring = 0.05 },
    .{ .hz = 9.7, .gain = 0.9, .ring = 0.034 },
    .{ .hz = 14.8, .gain = 0.7, .ring = 0.02 },
};
const latch_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.045 },
    .{ .hz = 1.71, .gain = 0.9, .ring = 0.035 },
    .{ .hz = 2.83, .gain = 0.8, .ring = 0.022 },
    .{ .hz = 4.6, .gain = 0.6, .ring = 0.014 },
};
const pin_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.03 },
    .{ .hz = 1.58, .gain = 0.9, .ring = 0.024 },
    .{ .hz = 2.6, .gain = 0.9, .ring = 0.015 },
};
const tooth_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.03 },
    .{ .hz = 1.49, .gain = 1, .ring = 0.026 },
    .{ .hz = 2.61, .gain = 0.9, .ring = 0.02 },
    .{ .hz = 4.4, .gain = 0.8, .ring = 0.012 },
    .{ .hz = 7.3, .gain = 0.6, .ring = 0.007 },
};
const post_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.2, .ring = 0.06 },
    .{ .hz = 1.9, .gain = 0.9, .ring = 0.04 },
};
const neck_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.022 },
    .{ .hz = 1.77, .gain = 1, .ring = 0.017 },
    .{ .hz = 2.9, .gain = 0.9, .ring = 0.011 },
    .{ .hz = 4.8, .gain = 0.6, .ring = 0.007 },
};
const creak_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.03 },
    .{ .hz = 1.7, .gain = 0.8, .ring = 0.02 },
};

fn beaten(out: Samples, rng: *Rng, at: f32, hz: f32, loud: f32, cloth: f32) void {
    stuff.strike(out, rng, at, .{
        .hz = hz,
        .modes = &skin_modes,
        .gain = loud,
        .dull = 0.003 + 0.003 * cloth,
    });
    stuff.grain(out, rng, at, 360, 0.8, 0.045, loud * 3.4);
    // the snares are slack under the cloth, they only breathe
    stuff.grain(out, rng, at + 0.002, 2300, 0.7, 0.05, loud * 7 * (1.3 - cloth));
}

/// a drum under black cloth, rolled
/// numbers: seconds, strokes a second, loud at first, at last, hz, cloth 0 to 1
fn roll(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.7);
    const each = ask.number(1, 24);
    const first = ask.number(2, 0.2);
    const last = ask.number(3, 1);
    const hz = ask.number(4, 118);
    const cloth = ask.number(5, 0.7);
    var rng = stuff.for_arms(ask);
    const rest: f32 = if (ask.seconds > 0) 0 else 0.05;
    const out = try signal.silence(ask.gpa, long + rest);
    var now: f32 = 0.002;
    var is_right = true;
    while (now < long) : (is_right = !is_right) {
        const share = now / long;
        const side: f32 = if (is_right) 1 else 0.82;
        const swell = first + (last - first) * share * share;
        const loud = swell * side * dice.between(&rng, 0.8, 1);
        beaten(out, &rng, now, hz * @as(f32, if (is_right) 1 else 1.02), loud, cloth);
        now += dice.between(&rng, 0.93, 1.07) / each;
    }
    return dice.finished(out, 0.002, 0.03);
}

/// one stroke on it, and the square it stands in gives it back
/// numbers: hz, cloth, square 0 to 1, strokes, seconds between
fn stroke(ask: Ask) Error!Samples {
    const hz = ask.number(0, 105);
    const cloth = ask.number(1, 0.6);
    const square = ask.number(2, 0.4);
    const many = @max(1, stuff.whole(ask.number(3, 1)));
    const gap = ask.number(4, 0.3);
    var rng = stuff.for_arms(ask);
    const near = try signal.silence(ask.gpa, 0.36 + gap * @as(f32, @floatFromInt(many - 1)));
    for (0..many) |k| {
        const loud: f32 = if (k + 1 == many) 1 else 0.75;
        beaten(near, &rng, gap * @as(f32, @floatFromInt(k)), hz, loud, cloth);
    }
    return dice.finished(try yard(ask.gpa, near, square, 0.5), 0.0006, 0.1);
}

// house walls round a square: how late, how loud, how dark each gives it back
const walls = [_][3]f32{ .{ 0.168, 0.5, 1500 }, .{ 0.241, 0.36, 1100 }, .{ 0.397, 0.25, 700 } };
const smeared = 383;

fn yard(gpa: std.mem.Allocator, near: []const f32, share: f32, long: f32) Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(near.len) + long);
    signal.add(out, near, 0, 1);
    for (walls) |wall| {
        const late, const loud, const dull = wall;
        var dark: signal.Filter = .{};
        const start = signal.samples_in(late);
        for (near, 0..) |value, i| {
            const heard = dark.next(value, dull, 0.7).low * loud * share;
            if (start + i < out.len) out[start + i] += heard;
            if (start + i + smeared < out.len) out[start + i + smeared] -= heard * 0.6;
        }
    }
    return out;
}

/// the floor goes: a bolt slides, two leaves fall and beat on the posts, a hollow under them,
/// then a leaf swings on
/// numbers: size 0 to 1, seconds the bolt takes, how much hollow, swings, seconds between those
fn trap(ask: Ask) Error!Samples {
    const size = ask.number(0, 0.6);
    const slides = ask.number(1, 0.02);
    const deep = ask.number(2, 0.6);
    const swings = stuff.whole(ask.number(3, 2));
    const gap = ask.number(4, 0.42);
    var rng = stuff.for_arms(ask);
    const total = slides + 0.5 + 0.3 * size + gap * @as(f32, @floatFromInt(swings));
    const out = try signal.silence(ask.gpa, total);
    if (slides > 0.01) stuff.strike(out, &rng, 0, .{
        .hz = 910,
        .modes = &latch_modes,
        .gain = 0.6,
        .dull = 0.0006,
    });
    const hz = 96 - 34 * size;
    const second = slides + 0.027 + 0.02 * size;
    stuff.strike(out, &rng, slides, .{
        .hz = hz,
        .modes = &plank_modes,
        .gain = 1,
        .dull = 0.0022,
    });
    stuff.strike(out, &rng, second, .{
        .hz = hz * 1.13,
        .modes = &plank_modes,
        .gain = 0.85,
        .dull = 0.0018,
    });
    stuff.grain(out, &rng, slides, 2600, 0.5, 0.045, 26);
    stuff.grain(out, &rng, slides + 0.002, 720, 0.6, 0.09, 7);
    stuff.grain(out, &rng, second, 1900, 0.5, 0.06, 20);
    signal.level(out, 1);
    // what lies under it takes a breath
    var hole: signal.Filter = .{};
    var phase: f32 = 0;
    for (out[signal.samples_in(slides)..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const air = hole.next(signal.white(&rng), 105, 3.2).band * 3.2 * signal.decay(now, 0.55);
        const low = signal.sine(signal.turn(&phase, 58 + 60 * @exp(-now * 26)));
        const under = air + low * 0.55 * signal.decay(now, 0.42);
        sample.* += @min(1, now * 260) * deep * under;
    }
    for (0..swings) |k| {
        const nth: f32 = @floatFromInt(k);
        const side: f32 = @floatFromInt(k % 2);
        const from = slides + 0.34 + gap * nth;
        const loud = 0.1 * std.math.pow(f32, 0.6, nth);
        var now: f32 = 0;
        while (now < 0.17) {
            const bow = @sin(std.math.pi * now / 0.17);
            stuff.strike(out, &rng, from + now, .{
                .hz = (690 - 110 * side) * (0.9 + 0.3 * bow),
                .modes = &pin_modes,
                .gain = loud * bow * dice.between(&rng, 0.5, 1),
                .dull = 0.0009,
            });
            now += dice.between(&rng, 0.6, 1.4) / (45 + 60 * bow);
        }
    }
    return dice.finished(out, 0.0003, 0.08);
}

/// a pawl over the teeth of a winch. numbers: clicks, seconds, hz, load 0 to 1
fn ratchet(ask: Ask) Error!Samples {
    const clicks = @max(1, stuff.whole(ask.number(0, 4)));
    const long = ask.number(1, 0.2);
    const hz = ask.number(2, 720);
    const load = ask.number(3, 0.4);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.12);
    for (0..clicks) |k| {
        // under a load each tooth comes later than the last
        const nth = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(clicks));
        const share = std.math.pow(f32, nth, 1 / (1 + 0.6 * load));
        const at = long * share + dice.between(&rng, 0, 0.004);
        stuff.strike(out, &rng, at, .{
            .hz = hz * dice.between(&rng, 0.95, 1.05),
            .modes = &tooth_modes,
            .gain = dice.between(&rng, 0.7, 1),
            .dull = 0.0005,
        });
        stuff.strike(out, &rng, at + 0.006, .{
            .hz = hz * 0.8,
            .modes = &tooth_modes,
            .gain = 0.4,
            .dull = 0.0006,
        });
        stuff.strike(out, &rng, at, .{
            .hz = 230,
            .modes = &post_modes,
            .gain = 0.16 + 0.26 * load,
            .dull = 0.002,
        });
        stuff.grain(out, &rng, at, 3700, 0.9, 0.007, 3.2);
        stuff.grain(out, &rng, at + 0.006, 5200, 1.2, 0.005, 1.8);
    }
    return dice.finished(out, 0.0003, 0.03);
}

/// the rope is at its end: it cracks like a whip, the neck after it, the beam takes it
/// numbers: how hard, hz of the beam, neck 0 to 1, creaks after it 0 to 1
fn snaps(ask: Ask) Error!Samples {
    const hard = ask.number(0, 0.6);
    const hz = ask.number(1, 150);
    const neck = ask.number(2, 0.6);
    const creaks = ask.number(3, 0.4);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, 0.24 + 0.4 * creaks);
    stuff.grain(out, &rng, 0, 1900, 0.5, 0.016, 26 * hard);
    stuff.grain(out, &rng, 0.001, 4700, 0.8, 0.009, 17 * hard);
    stuff.strike(out, &rng, 0, .{
        .hz = hz,
        .modes = &plank_modes,
        .gain = hard,
        .dull = 0.0016,
    });
    for (0..3) |k| {
        const nth: f32 = @floatFromInt(k);
        stuff.strike(out, &rng, 0.031 + 0.006 * nth, .{
            .hz = 830 + 210 * nth,
            .modes = &neck_modes,
            .gain = 2.2 * neck * (1 - 0.25 * nth),
            .dull = 0.0005,
        });
    }
    var now: f32 = 0.11;
    while (now < 0.11 + 0.36 * creaks) {
        const bow = @sin(std.math.pi * (now - 0.11) / (0.36 * creaks));
        stuff.strike(out, &rng, now, .{
            .hz = hz * 2.4 * (0.9 + 0.25 * bow),
            .modes = &creak_modes,
            .gain = 0.24 * bow * hard,
            .dull = 0.0013,
        });
        now += dice.between(&rng, 0.011, 0.024);
    }
    return dice.finished(out, 0.0002, 0.04);
}

/// something goes over the boards on its hands. numbers: beats, seconds, hz, hollow 0 to 1
fn boards(ask: Ask) Error!Samples {
    const beats = @max(1, stuff.whole(ask.number(0, 1)));
    const long = ask.number(1, 0.1);
    const hz = ask.number(2, 190);
    const deep = ask.number(3, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.16);
    for (0..beats) |k| {
        const nth = long * @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(beats));
        const at = nth + dice.between(&rng, 0, 0.008);
        stuff.strike(out, &rng, at, .{
            .hz = hz * dice.between(&rng, 0.86, 1.2),
            .modes = &plank_modes,
            .gain = dice.between(&rng, 0.6, 1),
            .dull = 0.0024,
        });
        stuff.grain(out, &rng, at, 2400, 0.8, 0.014, 5);
    }
    signal.level(out, 1);
    var hole: signal.Filter = .{};
    for (out) |*sample| sample.* += hole.next(sample.*, 145, 4).band * deep * 1.4;
    return dice.finished(out, 0.0004, 0.05);
}

/// rope runs off through an iron eye. numbers: seconds, hz at first, at last
fn runsoff(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.2);
    const from = ask.number(1, 500);
    const to = ask.number(2, 1300);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var eye: signal.Filter = .{};
    var ring: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const fast = std.math.pow(f32, share, 0.6);
        // each turn of its strands is a small beat on the iron
        const beat = std.math.pow(f32, 1 - signal.turn(&phase, 48 + 130 * fast), 3);
        const rubs = signal.white(&rng) * (0.25 + beat) * (0.25 + 0.75 * fast);
        const noise = rubs * @min(1, (1 - share) * 14);
        const hz = from * std.math.pow(f32, to / from, fast);
        sample.* = eye.next(noise, hz, 1.5).band + ring.next(noise, hz * 2.7, 5).band * 0.6;
    }
    return dice.finished(out, 0.004, 0.008);
}
