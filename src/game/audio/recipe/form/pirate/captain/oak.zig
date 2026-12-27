//! the oak of his ship: beams that groan, boards that break, ports that knock open, a deck run over

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");
const ship_maker = @import("ship_maker.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const spread = dice.spread;
const skipped = 5;

/// `groan <ms> <beams, held: how many a second> <hz> <slips a second>`,
/// `crash <size> <ms it goes on breaking> <boards>`,
/// `lids <how many> <over ms> <size> <0 no iron on them>`,
/// `feet <how many, held: a second> <over ms>`
pub const makers = [_]Maker{
    ship_maker.named("groan", groan),
    ship_maker.named("crash", crash),
    ship_maker.named("lids", lids),
    ship_maker.named("feet", feet),
};

// one beam under load: it sticks and slips, no slip like the last
fn beam(gpa: std.mem.Allocator, rng: *Rng, long: f32, deep: f32, slips: f32) Error!Samples {
    const hz = deep * spread(rng, 0.85, 1.2);
    const from = slips * spread(rng, 0.7, 1);
    return matter.grind(gpa, rng.next(), long, &.{
        .{ 0, from },
        .{ long * 0.45, from * 1.7 },
        .{ long * 0.7, from * 1.25 },
        .{ long, from * 0.6 },
    }, 1, &.{
        .{ hz, 0.7, 0.09 },        .{ hz * 1.62, 1, 0.075 },
        .{ hz * 2.43, 0.9, 0.06 }, .{ hz * 3.9, 0.8, 0.04 },
        .{ hz * 6.3, 0.6, 0.025 }, .{ hz * 9.7, 0.35, 0.012 },
    }, &.{ .{ 0, 0 }, .{ long * 0.2, 0.7 }, .{ long * 0.55, 1 }, .{ long, 0 } });
}

fn groan(ask: Ask, seed: u32) Error!Samples {
    const seconds = ship_maker.seconds_of(ask);
    const beams = ask.number(1, 1);
    const deep = ask.number(2, 150);
    const slips = ask.number(3, 17);
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(ask.gpa, seconds);
    if (ask.seconds > 0) {
        var now: f32 = 0.2;
        while (now < seconds - 0.3) : (now += 0.35 + signal.wait(&rng, beams)) {
            const long = spread(&rng, 0.3, 0.9);
            const one = try beam(ask.gpa, &rng, long, deep * spread(&rng, 0.7, 1.5), slips);
            signal.add(out, one, now, spread(&rng, 0.3, 1));
        }
        return out;
    }
    for (0..ship_maker.count_of(beams)) |nth| {
        const long = seconds * (if (nth == 0) 1 else spread(&rng, 0.5, 0.85));
        const at = (seconds - long) * signal.chance(&rng);
        const one = try beam(ask.gpa, &rng, long, deep * spread(&rng, 0.8, 1.7), slips);
        signal.add(out, one, at, if (nth == 0) 1 else 0.7);
    }
    signal.level(out, 0.95);
    return out;
}

// a beam's low crack, then boards
fn crash(ask: Ask, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const size = ask.number(0, 1);
    const seconds = ask.number(1, 60) / 1000;
    const boards = ship_maker.count_of(ask.number(2, 4));
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(gpa, seconds + 0.5);
    const deep = 82 / size;
    const keel = try matter.struck(gpa, 0.45, &.{
        .{ deep, 1, 0.3 },          .{ deep * 1.71, 0.9, 0.2 },
        .{ deep * 2.9, 0.8, 0.12 }, .{ deep * 5.2, 0.7, 0.06 },
        .{ deep * 9.1, 0.5, 0.03 },
    }, 0.0022);
    signal.add(out, keel, 0, 1);
    signal.add(out, try matter.blast(gpa, seed, 0.12, 6000, 420, 0.3), 0, 0.8);
    for (0..boards) |nth| {
        const at = if (nth == 0) 0.012 else seconds * std.math.pow(f32, signal.chance(&rng), 1.3);
        const oak = spread(&rng, 190, 520) / size;
        const long = spread(&rng, 0.04, 0.12);
        const splinter = try matter.tear(gpa, rng.next(), long, 9, &.{
            .{ oak, 1, 0.08 },         .{ oak * 1.7, 0.9, 0.055 },
            .{ oak * 3.1, 0.8, 0.03 }, .{ oak * 6.2, 0.5, 0.015 },
        });
        signal.add(out, splinter, at, spread(&rng, 0.35, 0.85));
    }
    for (out) |*sample| sample.* = std.math.tanh(sample.* * 1.4);
    signal.level(out, 0.95);
    signal.ends(out, 0.0004, 0.1);
    return out;
}

// oak a hand thick swings up on its hinge and knocks the hull
fn lids(ask: Ask, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const count = ship_maker.count_of(ask.number(0, 2));
    const over = ask.number(1, 80) / 1000;
    const size = ask.number(2, 1);
    const chained = ask.number(3, 1) == 1;
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(gpa, over + 0.2);
    for (0..count) |nth| {
        const loose = (signal.chance(&rng) - 0.5) * 1.5 / ship_maker.float(count);
        const share = std.math.clamp(ship_maker.along(nth, count) + loose, 0.03, 1);
        const at = if (nth == 0) 0 else over * share;
        const oak = 205 / size * std.math.pow(f32, 2, 0.42 * signal.white(&rng));
        const loud = if (nth == 0) 0.9 else 0.45 + 0.55 * signal.chance(&rng);
        const knock = try matter.struck(gpa, 0.19, &.{
            .{ oak, 1, 0.07 },
            .{ oak * (1.6 + 0.3 * signal.chance(&rng)), 0.95, 0.055 },
            .{ oak * (2.5 + 0.5 * signal.chance(&rng)), 0.9, 0.04 },
            .{ oak * (4.0 + 0.7 * signal.chance(&rng)), 0.7, 0.026 },
            .{ oak * (6.4 + 1.2 * signal.chance(&rng)), 0.5, 0.016 },
        }, 0.0006);
        signal.add(out, knock, at, loud);
        const slap_seed = seed +% @as(u32, @intCast(nth)) *% 71;
        const slap = try matter.blast(gpa, slap_seed, 0.03, 4200, 700, 0.1);
        signal.add(out, slap, at, 0.4 * loud);
        if (!chained) continue;
        const iron = 1700 * std.math.pow(f32, 2, 0.6 * signal.white(&rng));
        const hinge = try matter.struck(gpa, 0.09, &.{
            .{ iron, 1, 0.05 }, .{ iron * 1.47, 0.8, 0.035 }, .{ iron * 2.6, 0.5, 0.02 },
        }, 0.0002);
        signal.add(out, hinge, at + 0.012 + 0.02 * signal.chance(&rng), 0.2 * loud);
    }
    signal.level(out, 0.95);
    return out;
}

// boots: a deck is a drum, heel, then sole
fn feet(ask: Ask, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const held = ask.seconds > 0;
    const steps = ask.number(0, 9);
    const seconds = if (held) ask.seconds else ask.number(1, 300) / 1000;
    const gap = if (held) 1 / steps else seconds / steps;
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(gpa, seconds + 0.2);
    var now: f32 = if (held) 0.1 else 0;
    while (now < seconds) : (now += gap * spread(&rng, 0.55, 1.5)) {
        const deck = spread(&rng, 105, 165);
        const loud = spread(&rng, 0.4, 1);
        const heel = try matter.struck(gpa, 0.14, &.{
            .{ deck, 1, 0.075 },         .{ deck * 1.9, 0.8, 0.05 },
            .{ deck * 3.3, 0.55, 0.03 }, .{ deck * 6.7, 0.35, 0.012 },
        }, 0.0012);
        const sole = try matter.blast(gpa, rng.next(), 0.03, 2600, 500, 0.2);
        signal.add(out, heel, now, loud);
        signal.add(out, sole, now, 0.3 * loud);
        signal.add(out, sole, now + spread(&rng, 0.03, 0.06), 0.22 * loud);
    }
    const whole = out[0..signal.samples_in(if (held) seconds else seconds + 0.12)];
    signal.level(whole, 0.95);
    if (!held) signal.ends(whole, 0.0003, 0.02);
    return whole;
}

test "her oak groans, breaks, knocks and is run over, each at rest at its ends" {
    try rested.check(&makers, &.{
        .{ "ship.groan", &.{ 800, 2, 140, 16 } },
        .{ "ship.crash", &.{ 0.8, 170, 4 } },
        .{ "ship.lids", &.{ 5, 10, 1.9, 0 } },
        .{ "ship.lids", &.{ 4, 200, 1 } },
        .{ "ship.feet", &.{ 9, 300 } },
    });
    try ship_maker.check_held(&makers, &.{
        .{ "ship.groan", &.{ 0, 0.55, 160, 17 } },
        .{ "ship.feet", &.{1.55} },
    });
}
