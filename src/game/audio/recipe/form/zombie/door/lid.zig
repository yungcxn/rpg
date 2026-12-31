//! the door as a lid: knuckles on it from outside and in, nails drawn out of it, it splits

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "lid.knuckles", .make = knuckles },
    .{ .name = "lid.nail", .make = nail },
    .{ .name = "lid.split", .make = split },
};

/// knuckles on a lid over nothing; heard from outside, or from the one inside
/// numbers: knocks, seconds from one to the next, hz of the board, hollow 0 to 1, 1 from inside
fn knuckles(ask: Ask) Error!Samples {
    const knocks = ask.number(0, 1);
    const gap = ask.number(1, 0.16);
    const hz = ask.number(2, 210);
    const empty = ask.number(3, 0.7);
    const is_inside = ask.number(4, 0) > 0.5;
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, gap * (knocks - 1) + 0.3 + 0.2 * empty);
    const lid = [_]stuff.Partial{
        .{ .hz = 0.52, .gain = 0.55 * empty, .ring = 0.13 + 0.15 * empty },
        .{ .hz = 1, .gain = 1.1, .ring = 0.09 },
        .{ .hz = 1.74, .gain = 1.1, .ring = 0.07 },
        .{ .hz = 2.66, .gain = 1.2, .ring = 0.05 },
        .{ .hz = 4.2, .gain = 1.2, .ring = 0.034 },
        .{ .hz = 6.7, .gain = 1.2, .ring = 0.022 },
        .{ .hz = 10.9, .gain = 1, .ring = 0.012 },
    };
    var at: f32 = 0;
    for (0..stuff.whole(knocks)) |k| {
        const is_last = k + 1 == stuff.whole(knocks);
        const loud: f32 = if (is_last) 1 else dice.between(&rng, 0.6, 0.85);
        stuff.strike(out, &rng, at, .{
            .hz = hz * dice.between(&rng, 0.97, 1.03),
            .modes = &lid,
            .gain = loud,
            .dull = if (is_inside) 0.0028 else 0.0009,
        });
        if (!is_inside) stuff.grain(out, &rng, at, 3100, 0.6, 0.014, loud * 3.4);
        at += gap * dice.between(&rng, 0.86, 1.12);
    }
    // the hollow holds the sound a moment, the lid keeps what is high in it
    const heard = try matter.hollow(ask.gpa, out, 1.9, 0.3 * empty, 0.12);
    if (is_inside) matter.muffle(heard, &.{.{ 0, 900 }});
    return dice.finished(heard, 0.0003, 0.06);
}

const jerk_steps = [_]f32{ 1, 1.16, 0.93, 1.31, 1.07 };

/// a long nail comes out of a board, a jerk at a time. numbers: seconds, jerks, hz
fn nail(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.3);
    const jerks = ask.number(1, 3);
    const hz = ask.number(2, 1100);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.06);
    const each = long / jerks;
    for (0..stuff.whole(jerks)) |k| {
        const start = each * (@as(f32, @floatFromInt(k)) + dice.between(&rng, 0, 0.25));
        const lasts = each * dice.between(&rng, 0.45, 0.75);
        const own = hz * jerk_steps[(k + ask.take) % jerk_steps.len];
        var phase: f32 = 0;
        var board: signal.Filter = .{};
        var thin: signal.Filter = .{};
        const first = signal.samples_in(start);
        const end = @min(out.len, first + signal.samples_in(lasts));
        for (out[first..end], 0..) |*sample, i| {
            const share = signal.seconds_at(i) / lasts;
            const now_hz = own * (0.82 + 0.4 * share) * (1 + 0.06 * signal.white(&rng));
            const saw = 2 * signal.turn(&phase, now_hz) - 1;
            const rubs = saw * 0.6 + 0.5 * signal.white(&rng);
            const force = rubs * @min(1, share * 14) * (1 - share);
            const squeals = thin.next(force, 2700, 2.4).band * 0.8;
            sample.* += board.next(force, 980, 2).band * 0.9 + squeals;
        }
        stuff.grain(out, &rng, start, 620, 2, 0.02, 1.1);
    }
    stuff.grain(out, &rng, long, 900, 1.2, 0.025, 1.5);
    return dice.finished(out, 0.0008, 0.02);
}

const board_modes = [_]stuff.Partial{
    .{ .hz = 0.55, .gain = 1.1, .ring = 0.09 },
    .{ .hz = 1, .gain = 1.2, .ring = 0.075 },
    .{ .hz = 1.47, .gain = 1, .ring = 0.06 },
    .{ .hz = 2.09, .gain = 1, .ring = 0.045 },
    .{ .hz = 2.93, .gain = 1.1, .ring = 0.036 },
    .{ .hz = 4.4, .gain = 1.2, .ring = 0.026 },
    .{ .hz = 7.1, .gain = 1.1, .ring = 0.017 },
    .{ .hz = 11.6, .gain = 0.8, .ring = 0.01 },
};

/// a board splits along its grain: a crack runs, faster and faster, the halves let go, the gap
/// opens and its voice falls. numbers: seconds, hz, how far 0 to 1
fn split(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.4);
    const hz = ask.number(1, 230);
    const far = ask.number(2, 0.7);
    var rng = stuff.for_arms(ask);
    const total = long + 0.2;
    const push = try signal.silence(ask.gpa, total);
    const air = try signal.silence(ask.gpa, total);
    const lets_go = long * (0.62 + 0.12 * (1 - far));
    var now: f32 = 0.001;
    stuff.shove(push, &rng, 0, 1.1, 0.0008);
    while (now < long) {
        const share = now / lets_go;
        const holds = now < lets_go;
        const runs = if (holds) 0.25 + 0.75 * share * share else signal.decay(now - lets_go, 0.3);
        const loud = runs * dice.between(&rng, 0.15, 1);
        stuff.shove(push, &rng, now, loud * 0.8, dice.between(&rng, 0.0005, 0.0014));
        stuff.grain(air, &rng, now, dice.spread(&rng, 1700, 6200), 1.4, 0.006, loud);
        now += signal.wait(&rng, if (holds) 26 + 210 * share * share else 70 * runs + 12);
    }
    for (0..stuff.whole(2 + 4 * far)) |k| {
        const late = @as(f32, @floatFromInt(k)) * 0.008 * dice.between(&rng, 0.5, 1.5);
        stuff.shove(push, &rng, lets_go + late, (1 + far) * dice.between(&rng, 0.7, 1.3), 0.003);
        stuff.grain(air, &rng, lets_go + late, 2300, 0.6, 0.03, 0.8);
    }
    const opens: Throat.Curve = &.{
        .{ 0, 1.18 },
        .{ lets_go * 0.9, 1.42 },
        .{ lets_go + 0.03, 0.9 },
        .{ total, 0.72 },
    };
    const out = try stuff.rung_hard(ask.gpa, push, hz, &board_modes, opens);
    signal.level(out, 1);
    signal.level(air, 1);
    signal.add(out, air, 0, 0.55);
    return dice.finished(out, 0.0004, 0.06);
}
