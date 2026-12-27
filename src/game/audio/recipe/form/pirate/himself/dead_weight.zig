//! his dull tread on sod, and the cursed silver that falls out of his coat into it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const dice = @import("../captain/dice.zig");
const rested = @import("../captain/rested.zig");
const Bank = @import("../cutlass/Bank.zig");
const himself_drawn = @import("drawn.zig");
const himself_grit = @import("grit.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const between = dice.between;

pub const makers = [_]Maker{
    .{ .name = "tread.trudge", .make = trudge },
    .{ .name = "tread.fall", .make = fall },
    .{ .name = "tread.tip", .make = tip },
    .{ .name = "tread.whirl", .make = whirl },
    .{ .name = "tread.fetch", .make = fetch },
};

const Thud = struct { at: f32 = 0, soft: f32, gain: f32 = 1 };

// a push as soft as what it meets, sent through a body's modes
fn thud(ask: Ask, out: Samples, modes: []const matter.Mode, is: Thud) Error!void {
    signal.add(out, try matter.struck(ask.gpa, 0.16, modes, is.soft), is.at, is.gain);
}

/// a heavy man in dry boots: dull, down, no ring; grass and grit under the sole
/// numbers: hz of the ground | 1 running
fn trudge(ask: Ask) Error!Samples {
    const runs = ask.number(1, 0) == 1;
    var rng = himself_drawn.by_take(ask);
    const deep = ask.number(0, 84) * between(&rng, 0.9, 1.12);
    const out = try signal.silence(ask.gpa, if (runs) 0.12 else 0.15);
    const sod = [_]matter.Mode{
        .{ deep, 1, 0.07 },           .{ deep * 1.48, 1, 0.055 }, .{ deep * 2.3, 0.85, 0.036 },
        .{ deep * 3.45, 0.6, 0.022 },
    };
    try thud(ask, out, &sod, .{ .soft = if (runs) 0.0028 else 0.004 });
    himself_grit.puff(out, &rng, .{
        .hz = .{ 1300, 420 },
        .q = 0.55,
        .front = 0.0009,
        .long = if (runs) 0.022 else 0.032,
        .gain = 0.75,
    });
    if (runs) {
        // on his toes: they dig in and throw sod behind him
        try thud(ask, out, &sod, .{ .at = 0.013, .soft = 0.0016, .gain = 0.45 });
        himself_grit.puff(out, &rng, .{
            .at = 0.022,
            .hz = .{ 1900, 700 },
            .q = 0.7,
            .front = 0.014,
            .long = 0.055,
            .gain = 0.75,
        });
    } else {
        const sole = between(&rng, 0.05, 0.066);
        try thud(ask, out, &sod, .{ .at = sole, .soft = 0.006, .gain = 0.4 });
        himself_grit.puff(out, &rng, .{
            .at = sole,
            .hz = .{ 800, 380 },
            .q = 0.7,
            .front = 0.005,
            .long = 0.045,
            .gain = 0.3,
        });
    }
    // blades and grit give one by one
    for (0..if (runs) 7 else 12) |_| himself_grit.puff(out, &rng, .{
        .at = between(&rng, 0.003, 0.075),
        .hz = .{ dice.spread(&rng, 900, 3200), 900 },
        .q = 1.6,
        .front = 0.0006,
        .long = 0.007,
        .gain = 0.22,
    });
    return himself_drawn.rested(out, 0.0003, 0.03);
}

const cursed = 0.00006;

fn own_hz(ask: Ask, rng: *Rng) f32 {
    return ask.number(0, 1750) * dice.spread(rng, 0.78, 1.27);
}

// his silver rings backwards: out of nothing up to `until`, cut there
fn swell(out: Samples, rng: *Rng, until: f32, hz: f32, gain: f32) void {
    var coin: Bank = .coin(rng, hz, 0.24);
    coin.hit(1, cursed, signal.chance(rng));
    const last = signal.samples_in(until);
    for (0..last) |k| {
        // the last half millisecond bows out, or the cut is a click
        const bows = @min(1, @as(f32, @floatFromInt(k)) / 24);
        out[last - 1 - k] += coin.next() * gain * bows;
    }
}

const Choked = struct { at: f32, hz: f32, ring: f32, gain: f32 };

// a coin in sod: it says its note and no more
fn choked(out: Samples, rng: *Rng, is: Choked) void {
    var coin: Bank = .coin(rng, is.hz, is.ring);
    const start = signal.samples_in(is.at);
    if (start >= out.len) return;
    const long = signal.samples_in(is.ring * 1.2 + 0.004);
    coin.hit(1, cursed * 2, signal.chance(rng));
    for (out[start..@min(start + long, out.len)]) |*sample| sample.* += coin.next() * is.gain;
    himself_grit.puff(out, rng, .{
        .at = is.at,
        .hz = .{ 700, 300 },
        .q = 0.7,
        .front = 0.0006,
        .long = 0.022,
        .gain = 0.8 * is.gain,
    });
}

/// numbers: hz | seconds it falls | seconds it hops
fn fall(ask: Ask) Error!Samples {
    var rng = himself_drawn.by_take(ask);
    const hz = own_hz(ask, &rng);
    const lands = ask.number(1, 0.1);
    const hop = ask.number(2, 0.165);
    const out = try signal.silence(ask.gpa, lands + hop + 0.07);
    swell(out, &rng, lands, hz, 0.5);
    choked(out, &rng, .{ .at = lands, .hz = hz, .ring = 0.05, .gain = 1 });
    choked(out, &rng, .{ .at = lands + hop, .hz = hz * 1.01, .ring = 0.035, .gain = 0.4 });
    return himself_drawn.rested(out, 0.002, 0.01);
}

/// it has rolled out: it tips over, rocks on its rim faster and faster and lies
/// numbers: hz | seconds
fn tip(ask: Ask) Error!Samples {
    var rng = himself_drawn.by_take(ask);
    const hz = own_hz(ask, &rng);
    const long = ask.number(1, 0.12);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var now: f32 = 0.001;
    var gap = long * 0.34;
    while (now < long and gap > 0.004) {
        const left = 1 - now / long;
        choked(out, &rng, .{
            .at = now,
            .hz = hz * between(&rng, 0.98, 1.02),
            .ring = 0.014 + 0.02 * left,
            .gain = 0.35 + 0.65 * left,
        });
        now += gap;
        gap *= between(&rng, 0.62, 0.76);
    }
    return himself_drawn.rested(out, 0.0004, 0.015);
}

/// one falls and stands, spinning, on its edge: each turn its ring swells to the ear and is cut;
/// lower and lower, then the rim runs round and it stops dead
/// numbers: hz | seconds it falls | seconds it spins | turns a second
fn whirl(ask: Ask) Error!Samples {
    var rng = himself_drawn.by_take(ask);
    const hz = own_hz(ask, &rng);
    const lands = ask.number(1, 0.1);
    const long = ask.number(2, 0.42);
    const turns = ask.number(3, 7.6);
    const out = try signal.silence(ask.gpa, lands + long + 0.2);
    swell(out, &rng, lands, hz, 0.45);
    choked(out, &rng, .{ .at = lands, .hz = hz, .ring = 0.04, .gain = 0.8 });
    var coin: Bank = .coin(&rng, hz, 0.16);
    var rub: signal.Filter = .{};
    var phase: f32 = 0.35;
    const first = signal.samples_in(lands);
    for (out[first..][0..signal.samples_in(long)], 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const face = signal.turn(&phase, turns * (1 - 0.35 * share) * 2);
        const rises = face * face * @min(1, (1 - face) * 14);
        if (signal.chance(&rng) < 620.0 / @as(f32, signal.rate)) {
            coin.hit(0.75 * signal.chance(&rng), cursed * 2, signal.chance(&rng));
        }
        const grass = rub.next(signal.white(&rng), 1500, 0.9).band * (0.3 + 0.7 * rises);
        const loud = @min(1, share * 12) * (0.75 + 0.25 * @sin(std.math.pi * share));
        sample.* += (coin.next() * (0.12 + 0.88 * rises) * 0.55 + grass * 0.16) * loud;
    }
    var now = lands + long;
    var gap: f32 = 0.034;
    while (gap > 0.004) {
        choked(out, &rng, .{
            .at = now,
            .hz = hz * 0.97,
            .ring = 0.01 + gap * 0.6,
            .gain = 0.25 + gap * 11,
        });
        now += gap;
        gap *= 0.72;
    }
    return himself_drawn.rested(out, 0.002, 0.015);
}

/// two fingers of bone shut on the coin and go down with it; the sod closes
/// numbers: hz of the coin
fn fetch(ask: Ask) Error!Samples {
    var rng = himself_drawn.by_take(ask);
    const hz = own_hz(ask, &rng);
    const out = try signal.silence(ask.gpa, 0.3);
    var at: f32 = 0;
    for ([_]f32{ 0.7, 1 }) |loud| {
        const bone = between(&rng, 560, 760);
        const dry = [_]matter.Mode{
            .{ bone, 1, 0.03 }, .{ bone * 1.83, 0.9, 0.022 }, .{ bone * 3.6, 0.6, 0.011 },
        };
        try thud(ask, out, &dry, .{ .at = at, .soft = 0.0005, .gain = loud });
        at += between(&rng, 0.022, 0.036);
    }
    choked(out, &rng, .{ .at = at - 0.02, .hz = hz, .ring = 0.03, .gain = 0.4 });
    himself_grit.puff(out, &rng, .{
        .at = 0.1,
        .hz = .{ 760, 240 },
        .q = 0.8,
        .front = 0.05,
        .long = 0.12,
        .gain = 0.45,
    });
    return himself_drawn.rested(out, 0.0003, 0.04);
}

test "his boots and his silver sound, start and end at rest" {
    try rested.check(&makers, &.{
        .{ "tread.trudge", &.{ 90, 0 } },
        .{ "tread.trudge", &.{ 102, 1 } },
        .{ "tread.fall", &.{ 1700, 0.1, 0.165 } },
        .{ "tread.tip", &.{ 1700, 0.12 } },
        .{ "tread.whirl", &.{ 1500, 0.1, 0.42, 7.6 } },
        .{ "tread.fetch", &.{1600} },
    });
}
