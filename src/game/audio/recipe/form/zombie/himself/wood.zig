//! the dead tree in him: a limb that bends, one that breaks, thorn twigs, a trunk let fall

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "dead.creak", .make = creak },
    .{ .name = "dead.snap", .make = snap },
    .{ .name = "dead.twigs", .make = twigs },
    .{ .name = "dead.trunk", .make = trunk },
};

/// a thick old limb bends: fibres stick and let go, the wood round them answers, drawn tighter it
/// speaks higher. numbers: seconds, slips a second at first, at last, hz of the limb
fn creak(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.5);
    const slow = ask.number(1, 14);
    const quick = ask.number(2, 46);
    const hz = ask.number(3, 210);
    var rng = stuff.by_take(ask);
    const push = try signal.silence(ask.gpa, long + 0.16);
    var now: f32 = 0.004;
    var strain: f32 = 0.5;
    while (now < long) {
        const share = now / long;
        // what held long lets go hard
        strain = 0.35 * strain + 0.65 * dice.between(&rng, 0.15, 1);
        const swells = @min(1, share * 5 + 0.25) * @min(1, (1 - share) * 6);
        stuff.shove(push, &rng, now, strain * swells, 0.0016);
        if (strain > 0.7) stuff.shove(push, &rng, now + 0.0042, strain * swells * 0.5, 0.0012);
        const each = slow * std.math.pow(f32, quick / slow, share);
        now += (0.2 + 1.5 * strain * strain * dice.between(&rng, 0.6, 1.4)) / each;
    }
    // under strain the fibres rub all the time, most just before one lets go
    var rubs: signal.Filter = .{};
    var held: f32 = 0;
    for (push[0..signal.samples_in(long)], 0..) |*force, i| {
        const share = signal.seconds_at(i) / long;
        held = if (@abs(force.*) > 0.2) 0 else held + (1 - held) * 0.0011;
        const swells = @min(1, share * 5) * @min(1, (1 - share) * 6);
        force.* += rubs.next(signal.white(&rng), 1500, 0.8).band * 0.3 * held * swells;
    }
    const partials = [_]stuff.Partial{
        .{ .hz = hz * 0.62, .gain = 1.2, .ring = 0.036 },
        .{ .hz = hz, .gain = 1, .ring = 0.036 },
        .{ .hz = hz * 1.57, .gain = 0.9, .ring = 0.03 },
        .{ .hz = hz * 2.23, .gain = 1, .ring = 0.026 },
        .{ .hz = hz * 3.61, .gain = 1.1, .ring = 0.02 },
        .{ .hz = hz * 5.9, .gain = 1.1, .ring = 0.013 },
        .{ .hz = hz * 9.4, .gain = 0.9, .ring = 0.008 },
        .{ .hz = hz * 14.3, .gain = 0.6, .ring = 0.005 },
    };
    const tight: Throat.Curve = &.{ .{ 0, 0.8 }, .{ long * 0.8, 1.22 }, .{ long, 0.92 } };
    return dice.finished(try stuff.rung(ask.gpa, push, &partials, tight), 0.001, 0.04);
}

/// a branch breaks: skin first, then the long fibres, splinters after. numbers: size, seconds, dry
fn snap(ask: Ask) Error!Samples {
    const size = ask.number(0, 1);
    const long = ask.number(1, 0.1);
    const dry = ask.number(2, 0.7);
    var rng = stuff.by_take(ask);
    const push = try signal.silence(ask.gpa, long + 0.14);
    stuff.shove(push, &rng, 0, 1.6, 0.0007);
    stuff.shove(push, &rng, dice.between(&rng, 0.007, 0.013), 1, 0.0011);
    for (0..stuff.whole(5 + 9 * size)) |_| {
        const share = signal.chance(&rng);
        const loud = dice.between(&rng, 0.15, 0.8) * (1 - share * 0.8);
        stuff.shove(push, &rng, long * share * share, loud, 0.0007);
    }
    const hz = 520 / size;
    const partials = [_]stuff.Partial{
        .{ .hz = hz * 0.52, .gain = 1.1, .ring = 0.05 },
        .{ .hz = hz, .gain = 1, .ring = 0.034 },
        .{ .hz = hz * 1.83, .gain = 1, .ring = 0.022 },
        .{ .hz = hz * 3.1, .gain = 1.8 * dry, .ring = 0.016 },
        .{ .hz = hz * 5.4, .gain = 2 * dry, .ring = 0.011 },
        .{ .hz = hz * 9.3, .gain = 1.6 * dry, .ring = 0.007 },
    };
    const out = try stuff.rung(ask.gpa, push, &partials, stuff.still);
    signal.level(out, 1);
    for (out, push) |*sample, force| sample.* += force * 0.16 * dry;
    return dice.finished(out, 0.0002, 0.03);
}

/// dry thorn twigs scrape and tick on each other. numbers: seconds, ticks a second
fn twigs(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.25);
    const each = ask.number(1, 70);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long + 0.03);
    var now: f32 = 0.002;
    // they come in handfuls, a branch at a time
    var handful: f32 = 1;
    while (now < long) {
        if (signal.chance(&rng) < 0.12) handful = dice.between(&rng, 0.15, 1);
        const hz = dice.spread(&rng, 900, 3200);
        const swells = @sin(std.math.pi * @min(1, now / long + 0.2));
        const loud = handful * dice.between(&rng, 0.2, 1) * swells;
        stuff.grain(out, &rng, now, hz, 5, 0.009, loud);
        stuff.grain(out, &rng, now, hz * 2.3, 2, 0.003, loud * 0.45);
        now += signal.wait(&rng, each * (0.3 + 1.2 * handful));
    }
    return dice.finished(out, 0.0005, 0.03);
}

/// a log let fall: end first, then its length, the hollow in it. numbers: size, second its length
/// comes down after its end, how hollow
fn trunk(ask: Ask) Error!Samples {
    const size = ask.number(0, 1);
    const lays = ask.number(1, 0.045);
    const empty = ask.number(2, 0.6);
    var rng = stuff.by_take(ask);
    const push = try signal.silence(ask.gpa, 0.34 + 0.22 * size);
    stuff.shove(push, &rng, 0, 0.9, 0.002);
    stuff.shove(push, &rng, lays, 1.6, 0.003);
    for (0..stuff.whole(6 * size)) |_| {
        const at = lays + 0.05 * size * signal.chance(&rng);
        stuff.shove(push, &rng, at, dice.between(&rng, 0.2, 0.7), 0.0014);
    }
    stuff.shove(push, &rng, lays * 2.7, 0.35, 0.007);
    const hz = 148 / size;
    const partials = [_]stuff.Partial{
        .{ .hz = hz, .gain = 1.4, .ring = 0.07 + 0.06 * size },
        .{ .hz = hz * 1.27, .gain = 1.2, .ring = 0.05 + 0.05 * size },
        .{ .hz = hz * 1.62, .gain = 1.2 * empty, .ring = 0.05 + 0.05 * size },
        .{ .hz = hz * 2.06, .gain = 1.1, .ring = 0.06 },
        .{ .hz = hz * 2.71, .gain = 1.2, .ring = 0.055 },
        .{ .hz = hz * 4.3, .gain = 1.6, .ring = 0.055 },
        .{ .hz = hz * 7.2, .gain = 1.7, .ring = 0.034 },
        .{ .hz = hz * 12.6, .gain = 1.6, .ring = 0.02 },
        .{ .hz = hz * 19.4, .gain = 1.2, .ring = 0.012 },
    };
    const out = try stuff.rung(ask.gpa, push, &partials, &.{ .{ 0, 1.1 }, .{ 0.09, 1 } });
    signal.level(out, 1);
    stuff.grain(out, &rng, 0, 1500, 0.5, 0.016, 0.8);
    stuff.grain(out, &rng, lays, 1900, 0.5, 0.03, 1.1);
    stuff.grain(out, &rng, lays, 480, 0.5, 0.06, 1.2);
    return dice.finished(out, 0.0004, 0.06);
}
