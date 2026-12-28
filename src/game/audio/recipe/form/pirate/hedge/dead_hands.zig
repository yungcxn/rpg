//! many hands on one man: they shut on his coat, one lies on his mouth, they let the coat go

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../captain/dice.zig");
const rested = @import("../captain/rested.zig");
const ship_maker = @import("../captain/ship_maker.zig");
const wet_grain = @import("../captain/wet_grain.zig");
const himself_drawn = @import("../himself/drawn.zig");
const knocks = @import("knocks.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const between = dice.between;
const spread = dice.spread;

pub const makers = [_]Maker{
    himself_drawn.of_hedge("clutch", clutch),
    himself_drawn.named("stifled", stifled),
    himself_drawn.named("coat", coat),
};

/// no two shut together: palm on wool, then four fingers lock over it
/// numbers: hands | ms between first and last | hz of a wrist
fn clutch(ask: Ask, rng: *Rng) Error!Samples {
    const hands = ship_maker.count_of(ask.numbers[0]);
    const over = ask.numbers[1] / 1000;
    const hz = ask.numbers[2];
    const out = try signal.silence(ask.gpa, over + 0.34);
    for (0..hands) |k| {
        const share = ship_maker.along(k, hands);
        const at = if (k == 0) 0 else over * std.math.clamp(share + 0.16 * signal.white(rng), 0, 1);
        const loud: f32 = if (k == 0) 1 else between(rng, 0.45, 0.8);
        knocks.clap(out, rng, at, between(rng, 0.45, 0.9), 0.9 * loud);
        const wrist = hz * spread(rng, 0.75, 1.5);
        knocks.strike(out, at + 0.002, &.{
            .{ wrist, 1, 0.07 }, .{ wrist * 1.62, 0.6, 0.045 }, .{ wrist * 2.9, 0.4, 0.02 },
        }, 0.001, 0.8 * loud);
        var finger = at + 0.006;
        for (0..4) |_| {
            knocks.bone(out, rng, finger, spread(rng, 620, 1650), 0.75 * loud);
            finger += between(rng, 0.004, 0.017);
        }
    }
    return out;
}

/// a man with a hand over his mouth: no word, only push and nose
/// numbers: hz | seconds | effort 0 to 1
fn stifled(ask: Ask, rng: *Rng) Error!Samples {
    const hz, const long, const effort = ask.numbers[0..3].*;
    const top = hz * (1.05 + 0.3 * effort);
    const throat: Throat = .{
        .seconds = long,
        .length = 0.175,
        .seed = rng.next(),
        .hz = &.{ .{ 0, hz * 0.85 }, .{ long * 0.3, top }, .{ long, hz * 0.72 } },
        .vol = &.{ .{ 0, 0 }, .{ long * 0.14, 1 }, .{ long * 0.6, 0.7 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.5 + 0.4 * effort }},
        .open = &.{ .{ 0, 0.05 }, .{ long * 0.4, 0.16 }, .{ long, 0.04 } },
        .hump = &.{ .{ 0, 0.25 }, .{ long * 0.5, 0.4 }, .{ long, 0.3 } },
        .tight = &.{.{ 0, 0.5 }},
        .breath = &.{ .{ 0, 0.6 }, .{ long, 1.4 } },
        .wild = &.{.{ 0, 0.3 * effort }},
        .sub = &.{ .{ 0, 0 }, .{ long, 0.4 * effort } },
        .bright = 1500,
        .chest = 0.35,
        .drive = 0.4,
    };
    const voice = try throat.render(ask.gpa);
    matter.muffle(voice, &.{.{ 0, 1050 }});
    signal.level(voice, 0.8);
    const out = try signal.silence(ask.gpa, long + 0.08);
    signal.add(out, voice, 0.012, 1);
    knocks.clap(out, rng, 0, 0.35, 0.55);
    return out;
}

/// a coat of wet wool dragged off, its buttons late and few
/// numbers: seconds | size
fn coat(ask: Ask, rng: *Rng) Error!Samples {
    const long, const size = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long + 0.32);
    const drags = try matter.rush(ask.gpa, rng.next(), long, &.{
        .{ 0, 420 }, .{ long * 0.7, 1050 }, .{ long, 500 },
    }, 0.7, &.{ .{ 0, 0.1 }, .{ long * 0.2, 0.7 }, .{ long * 0.75, 1 }, .{ long, 0 } });
    var gust: wet_grain.Gust = .{};
    for (drags) |*sample| sample.* *= gust.next(rng, 26, 0.8);
    signal.add(out, drags, 0, 0.9);
    knocks.clap(out, rng, long * 0.85, size * 0.6, 1.1);
    for (0..4) |k| {
        const hz = spread(rng, 1900, 3300);
        const at = 0.02 + 0.045 * ship_maker.float(k) * between(rng, 0.5, 1.4);
        const modes = [_]matter.Mode{ .{ hz, 1, 0.05 }, .{ hz * 1.73, 0.5, 0.03 } };
        knocks.strike(out, at + long * 0.6, &modes, 0.0002, 0.16);
    }
    return out;
}

test "hands, a man they hold and his coat sound, start and end at rest" {
    try rested.check(&makers, &.{
        .{ "gate.clutch", &.{ 5, 40, 190 } },
        .{ "morph.stifled", &.{ 128, 0.12, 1 } },
        .{ "morph.stifled", &.{ 175, 0.12, 0.9 } },
        .{ "morph.coat", &.{ 0.09, 1.1 } },
    });
}
