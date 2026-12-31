//! his own arm in his hand: joints that crack one by one, all at once, on the ground, in the socket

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
    .{ .name = "bones.joints", .make = joints },
    .{ .name = "bones.breaks", .make = breaks },
    .{ .name = "bones.fingers", .make = fingers },
    .{ .name = "bones.marrow", .make = marrow },
};

const joint_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.045 },
    .{ .hz = 1.83, .gain = 1, .ring = 0.03 },
    .{ .hz = 2.71, .gain = 0.9, .ring = 0.021 },
    .{ .hz = 4.2, .gain = 0.7, .ring = 0.013 },
    .{ .hz = 6.4, .gain = 0.5, .ring = 0.008 },
};
const long_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1.2, .ring = 0.2 },
    .{ .hz = 1.51, .gain = 1, .ring = 0.17 },
    .{ .hz = 2.28, .gain = 1.1, .ring = 0.13 },
    .{ .hz = 3.4, .gain = 1, .ring = 0.1 },
    .{ .hz = 4.9, .gain = 0.8, .ring = 0.06 },
    .{ .hz = 7.6, .gain = 0.6, .ring = 0.035 },
    .{ .hz = 11.8, .gain = 0.4, .ring = 0.02 },
};
const nail_modes = [_]stuff.Partial{
    .{ .hz = 1, .gain = 1, .ring = 0.02 },
    .{ .hz = 2.4, .gain = 0.9, .ring = 0.012 },
    .{ .hz = 4.1, .gain = 0.6, .ring = 0.007 },
};

/// one joint gives: the skin of it pops, then the bone sits down again
fn crack(out: Samples, rng: *Rng, at: f32, hz: f32, gain: f32) void {
    const own = hz * dice.between(rng, 0.78, 1.28);
    stuff.grain(out, rng, at, own * 3.4, 1, 0.009, gain * 6);
    stuff.grain(out, rng, at, 4300, 0.7, 0.007, gain * 7);
    stuff.strike(out, rng, at + 0.0015, .{
        .hz = own,
        .modes = &joint_modes,
        .gain = gain,
        .dull = 0.0005,
    });
    stuff.strike(out, rng, at + dice.between(rng, 0.011, 0.019), .{
        .hz = own * 0.72,
        .modes = &joint_modes,
        .gain = gain * 0.62,
        .dull = 0.0009,
    });
}

/// one joint after the other, never evenly
/// numbers: how many, seconds they take, hz, 1 they hurry -1 they tire, a deep one at the end
fn joints(ask: Ask) Error!Samples {
    const many = @max(1, stuff.whole(ask.number(0, 4)));
    const long = ask.number(1, 0.2);
    const hz = ask.number(2, 520);
    const way = ask.number(3, 1);
    const deep = ask.number(4, 0);
    const count: f32 = @floatFromInt(many);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.16);
    const bent = if (way > 0) 1 / (1 + 0.6 * way) else 1 - 0.7 * way;
    for (0..many) |k| {
        const nth: f32 = @floatFromInt(k);
        const share = if (many == 1) 0 else nth / @as(f32, @floatFromInt(many - 1));
        const place = std.math.pow(f32, share, bent);
        const is_end = k == 0 or k + 1 == many;
        const wanders = if (is_end) 0 else dice.between(&rng, -0.35, 0.35) / count;
        const goes = if (way > 0) 0.6 + 0.4 * share else 1 - 0.45 * share;
        const loud = dice.between(&rng, 0.45, 1) * goes;
        const at = long * std.math.clamp(place + wanders, 0, 1);
        crack(out, &rng, at, hz * (1.12 - 0.25 * share), loud);
    }
    if (deep > 0) crack(out, &rng, long + 0.004, hz * 0.46, 1.3 * deep);
    return dice.finished(out, 0.0004, 0.03);
}

/// every joint at once, and the long bone behind them is bent till it cries
/// numbers: hz, seconds, joints, mass
fn breaks(ask: Ask) Error!Samples {
    const hz = ask.number(0, 190);
    const long = ask.number(1, 0.35);
    const many = stuff.whole(ask.number(2, 7));
    const mass = ask.number(3, 0.6);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.1);
    stuff.strike(out, &rng, 0, .{
        .hz = hz,
        .modes = &long_modes,
        .gain = 1.5,
        .dull = 0.0006,
    });
    stuff.grain(out, &rng, 0, 3100, 0.6, 0.026, 7);
    stuff.strike(out, &rng, 0.013, .{
        .hz = hz * 1.34,
        .modes = &long_modes,
        .gain = 0.8,
        .dull = 0.0008,
    });
    const count: f32 = @floatFromInt(@max(1, many));
    for (0..many) |k| {
        const nth: f32 = @floatFromInt(k);
        const own = dice.spread(&rng, 330, 780);
        const loud = dice.between(&rng, 0.4, 0.9);
        crack(out, &rng, 0.052 * std.math.pow(f32, nth / count, 1.4), own, loud);
    }
    // it splinters on
    var now: f32 = 0.07;
    while (now < long) {
        const own = dice.spread(&rng, 900, 2600);
        const loud = dice.between(&rng, 0.3, 1.1) * (1 - now / long);
        stuff.grain(out, &rng, now, own, 2, 0.006, loud);
        now += signal.wait(&rng, 34);
    }
    signal.level(out, 1);
    var low: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const at = signal.seconds_at(i);
        const noise = low.next(signal.white(&rng), 240, 1.2).band;
        const body = noise * signal.decay(at, 0.14) * 1.8;
        const falls = signal.sine(signal.turn(&phase, 88 + 60 * @exp(-at * 40)));
        const drops = falls * signal.decay(at, 0.22) * 0.5;
        sample.* += (body + drops) * mass * 0.62 * @min(1, at * 600);
    }
    return dice.finished(out, 0.0003, 0.05);
}

/// it walks home on its fingertips: nails first, a joint now and then
/// numbers: seconds, steps a second, hz, fingers
fn fingers(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.6);
    const each = ask.number(1, 3.4);
    const hz = ask.number(2, 700);
    const many = stuff.whole(ask.number(3, 4));
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var now: f32 = 0.01;
    while (now < long - 0.1) {
        var at = now;
        for (0..many) |k| {
            const nth: f32 = @floatFromInt(k);
            const loud = dice.between(&rng, 0.5, 1) * (1 - 0.12 * nth);
            stuff.strike(out, &rng, at, .{
                .hz = hz * dice.between(&rng, 0.8, 1.3),
                .modes = &nail_modes,
                .gain = loud,
                .dull = 0.0007,
            });
            stuff.grain(out, &rng, at + 0.002, 420, 1.1, 0.02, loud * 0.8);
            at += dice.between(&rng, 0.014, 0.034);
        }
        if (signal.chance(&rng) < 0.4) crack(out, &rng, at + 0.03, 480, 0.4);
        now += dice.between(&rng, 0.75, 1.3) / each;
    }
    return dice.finished(out, 0.001, 0.02);
}

/// what it holds is dragged: bone rubs in its socket, slow. numbers: seconds, hz, turns a second
fn marrow(ask: Ask) Error!Samples {
    const long = stuff.lasts(ask, 0, 0.4);
    const hz = ask.number(1, 300);
    const each = ask.number(2, 26);
    const dull = 0.0014;
    var rng = stuff.for_arms(ask);
    const push = try signal.silence(ask.gpa, long);
    var now: f32 = 0.004;
    var pull: stuff.Gust = .{};
    while (now < long) {
        const goes = 0.45 + 0.55 * @abs(pull.next(&rng, 700, 1));
        const loud = goes * dice.between(&rng, 0.5, 1) * stuff.swells(ask, now / long, 5, 6);
        stuff.shove(push, &rng, now, loud, dull);
        now += dice.between(&rng, 0.3, 1.9) / (each * goes);
        // it sticks, he leans into it, it gives
        if (long > 0.6 and signal.chance(&rng) < 0.16) now += dice.between(&rng, 0.12, 0.34);
    }
    const out = try signal.silence(ask.gpa, long);
    for (joint_modes) |partial| {
        var mode: signal.Mode = .{};
        const own = hz * partial.hz;
        const loud = partial.gain * stuff.answered(own, dull);
        for (out, push) |*sample, force| {
            sample.* += loud * mode.next(force, own, partial.ring * 1.4);
        }
    }
    return dice.finished(out, 0.004, 0.03);
}
