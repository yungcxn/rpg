//! where he digs: turf turned over, packed earth, and a bell on a string rung from a coffin

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "coffin.toll", .make = toll },
    .{ .name = "coffin.turned", .make = turned },
    .{ .name = "coffin.tamp", .make = tamp },
};

const bell_modes = [_]stuff.Partial{
    .{ .hz = 0.5, .gain = 0.5, .ring = 1 },
    .{ .hz = 1, .gain = 1, .ring = 0.8 },
    .{ .hz = 1.19, .gain = 0.9, .ring = 0.7 },
    .{ .hz = 1.51, .gain = 0.5, .ring = 0.5 },
    .{ .hz = 2.01, .gain = 1.1, .ring = 0.55 },
    .{ .hz = 2.52, .gain = 0.5, .ring = 0.34 },
    .{ .hz = 2.67, .gain = 0.55, .ring = 0.32 },
    .{ .hz = 3.03, .gain = 0.6, .ring = 0.26 },
    .{ .hz = 4.19, .gain = 0.5, .ring = 0.18 },
    .{ .hz = 5.47, .gain = 0.35, .ring = 0.12 },
};
const most_hz = 11800;
const clapper_dull = 0.0009;

/// a small old bell on a string, its clapper swung by a hand that shakes; under the ground dull
/// numbers: hz, strikes, seconds from one to the next, ring, earth over it 0 to 1, cracked 0 to 1
fn toll(ask: Ask) Error!Samples {
    const hz = ask.number(0, 900);
    const strikes = stuff.whole(ask.number(1, 1));
    const gap = ask.number(2, 0.16);
    const ring = ask.number(3, 0.8);
    const earth = ask.number(4, 0.5);
    const cracked = ask.number(5, 0.5);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, gap * @as(f32, @floatFromInt(strikes)) + ring);
    const push = try signal.silence(ask.gpa, signal.seconds_at(out.len));
    var at: f32 = 0;
    for (0..strikes) |k| {
        // to and fro: one side of the bell is nearer
        const is_near = k % 2 == 0;
        const loud: f32 = @as(f32, if (is_near) 1 else 0.62) * dice.between(&rng, 0.75, 1);
        stuff.shove(push, &rng, at, loud, clapper_dull);
        if (cracked > 0) {
            const later = at + dice.between(&rng, 0.003, 0.007);
            stuff.shove(push, &rng, later, loud * cracked * 0.5, 0.0005);
        }
        at += gap * @as(f32, if (is_near) 0.84 else 1.16) * dice.between(&rng, 0.88, 1.14);
    }
    const twins = [_]f32{ 1, 1 + 0.004 + 0.012 * cracked };
    for (bell_modes) |partial| for (twins, [_]f32{ 1, 0.55 + 0.3 * cracked }) |twin, share| {
        var mode: signal.Mode = .{};
        const own = @min(hz * partial.hz * twin, most_hz);
        const lasts = ring * partial.ring * (1 - 0.35 * cracked) * 1.3;
        const loud = partial.gain * share * stuff.answered(own, clapper_dull);
        for (out, push) |*sample, force| sample.* += loud * mode.next(force, own, lasts);
    };
    if (earth <= 0) return dice.finished(out, 0.0004, 0.12);
    matter.muffle(out, &.{.{ 0, 6500 * std.math.pow(f32, 0.13, earth) }});
    // a coffin's hollow round it
    const boxed = try matter.hollow(ask.gpa, out, 1.4, 0.35 * earth, 0.08);
    return dice.finished(boxed, 0.0004, 0.1);
}

/// turf turned over: soft, cut roots, no stones. numbers: seconds, hz
fn turned(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.12);
    const hz = ask.number(1, 1300);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.03);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const share = @min(1, signal.seconds_at(i) / long);
        const arch = @sin(std.math.pi * std.math.pow(f32, share, 0.6));
        const noise = signal.white(&rng) * std.math.pow(f32, @max(0, arch), 1.4);
        sample.* = one.next(noise, hz * (1.25 - 0.6 * share), 1.4).band +
            two.next(noise, hz * 0.3, 1.2).band * 1.2;
    }
    return dice.finished(out, 0.003, 0.02);
}

/// packed earth meets something: no crumb of it falls. numbers: size 0 to 1, seconds
fn tamp(ask: Ask) Error!Samples {
    const size = ask.number(0, 0.5);
    const long = ask.number(1, 0.16);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng);
        const hz = (128 - 42 * size) * (1 + 0.7 * @exp(-now * 55));
        const low = signal.sine(signal.turn(&phase, hz)) * signal.decay(now, long * 0.9);
        const middle = one.next(noise, 430 - 130 * size, 1.1).band * signal.decay(now, long * 0.55);
        const top = two.next(noise, 1500, 0.7).band * signal.decay(now, 0.022);
        sample.* = @min(1, now / 0.002) * (low * 0.4 + middle * 3.6 + top * 2.6);
    }
    return dice.finished(out, 0.0004, 0.03);
}
