//! the ground they stand in: it bursts, runs back into its holes, its roots give way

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
const spread = dice.spread;
const grain = wet_grain.knock;

pub const makers = [_]Maker{
    himself_drawn.named("turf", turf),
    himself_drawn.named("crumbs", crumbs),
    himself_drawn.of_hedge("roots", roots),
};

const Fall = struct { long: f32, thick: Throat.Curve, loud: Throat.Curve };

fn clods(ask: Ask, rng: *Rng, is: Fall) Error!Samples {
    return matter.pieces(ask.gpa, rng.next(), is.long, is.thick, 230, 950, 0.0095, is.loud);
}

/// the sod bursts from below: roots snap one by one, then the lump goes over
/// numbers: hz of the lump | ms the roots hold | roots
fn turf(ask: Ask, rng: *Rng) Error!Samples {
    const hz = ask.numbers[0];
    const holds = ask.numbers[1] / 1000;
    const count = ask.numbers[2];
    const out = try signal.silence(ask.gpa, holds + 0.2);
    for (0..ship_maker.count_of(count)) |k| {
        const share = (ship_maker.float(k) + signal.chance(rng)) / count;
        const own = spread(rng, 620, 1500);
        const loud = 0.3 + 0.6 * share;
        const at = holds * @sqrt(share);
        const modes = [_]matter.Mode{ .{ own, 1, 0.012 }, .{ own * 2.2, 0.6, 0.006 } };
        knocks.strike(out, at, &modes, 0.0004, loud);
        grain(out, rng, at, own * 1.6, 0.9, 0.006, 0.6 * loud);
    }
    grain(out, rng, holds, hz, 0.9, 0.085, 4);
    grain(out, rng, holds, hz * 3.6, 0.6, 0.03, 1.6);
    const falls = try clods(ask, rng, .{
        .long = 0.19,
        .thick = &.{ .{ 0, 130 }, .{ 0.18, 30 } },
        .loud = &.{ .{ 0, 0.5 }, .{ 0.05, 1 }, .{ 0.19, 0.1 } },
    });
    signal.add(out, falls, holds + 0.01, 0.45);
    return out;
}

/// loose earth runs back into a hole: dull, thick, then a few last crumbs
/// numbers: seconds | how hard the ground shuts over it at the end
fn crumbs(ask: Ask, rng: *Rng) Error!Samples {
    const long, const shuts = ask.numbers[0..2].*;
    const out = try signal.silence(ask.gpa, long + 0.14);
    const runs = try clods(ask, rng, .{
        .long = long + 0.08,
        .thick = &.{ .{ 0, 60 }, .{ long * 0.5, 230 }, .{ long, 50 } },
        .loud = &.{ .{ 0, 0.3 }, .{ long * 0.5, 1 }, .{ long, 0.25 } },
    });
    signal.add(out, runs, 0, 0.7);
    const slides = try matter.rush(ask.gpa, rng.next(), long, &.{
        .{ 0, 340 }, .{ long, 210 },
    }, 0.8, &.{ .{ 0, 0 }, .{ long * 0.5, 1 }, .{ long, 0 } });
    signal.add(out, slides, 0, 0.6);
    if (shuts > 0) {
        grain(out, rng, long, 165, 0.9, 0.08, 4 * shuts);
        grain(out, rng, long, 700, 0.7, 0.02, 1.2 * shuts);
    }
    return out;
}

/// grass roots let go under one hand after another
/// numbers: ms | hands | hz of the sod
fn roots(ask: Ask, rng: *Rng) Error!Samples {
    const long = ask.numbers[0] / 1000;
    const hands = ask.numbers[1];
    const hz = ask.numbers[2];
    const out = try signal.silence(ask.gpa, long + 0.16);
    for (0..ship_maker.count_of(hands)) |k| {
        const at = (ship_maker.float(k) + signal.chance(rng)) / hands * long;
        for (0..3) |n| {
            const snaps = at - 0.012 * ship_maker.float(3 - n) * signal.chance(rng);
            grain(out, rng, snaps, spread(rng, 900, 2100), 0.9, 0.007, 0.8);
        }
        grain(out, rng, at, hz * spread(rng, 0.8, 1.4), 0.9, 0.06, 2.6);
        grain(out, rng, at + 0.004, hz * 3.1, 0.6, 0.022, 0.9);
    }
    return out;
}

test "turf bursts, crumbs fall, roots let go: each starts and ends at rest" {
    try rested.check(&makers, &.{
        .{ "morph.turf", &.{ 170, 60, 4 } },
        .{ "morph.crumbs", &.{ 0.1, 0.5 } },
        .{ "morph.crumbs", &.{ 0.16, 0 } },
        .{ "gate.roots", &.{ 260, 5, 220 } },
    });
}
