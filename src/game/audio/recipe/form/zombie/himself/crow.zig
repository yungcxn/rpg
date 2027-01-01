//! his carrion crows: caws, wings, the dive, the beak, what one lets fall

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "dead.caw", .make = caw },
    .{ .name = "dead.tok", .make = tok },
    .{ .name = "dead.wings", .make = wings },
    .{ .name = "dead.dive", .make = dive },
    .{ .name = "dead.peck", .make = peck },
    .{ .name = "dead.iron", .make = iron },
};

/// caws of a carrion crow: two halves of a syrinx beat unevenly in a short neck, a bony beak
/// torn open and shut
/// numbers: caws, seconds from one to the next, hz, harsh 0 to 1, seconds of one
fn caw(ask: Ask) Error!Samples {
    const count = stuff.whole(ask.number(0, 1));
    const gap = ask.number(1, 0.4);
    const hz = ask.number(2, 430);
    const harsh = ask.number(3, 0.6);
    const says = ask.number(4, 0.26);
    var rng = stuff.by_take(ask);
    const calls: f32 = @floatFromInt(count);
    const out = try signal.silence(ask.gpa, gap * (calls - 1) * 1.1 + says * 1.25 + 0.03);
    for (0..count) |k| {
        const nth: f32 = @floatFromInt(k);
        const long = says * dice.between(&rng, 0.82, 1.15);
        const call: Call = .{
            .hz = hz * dice.between(&rng, 0.93, 1.07),
            .harsh = harsh,
            .long = long,
        };
        const one = try one_call(ask.gpa, &rng, plain, call);
        defer ask.gpa.free(one);
        const at = @max(0, nth * gap * dice.between(&rng, 0.93, 1.07));
        signal.add(out, one, at, dice.between(&rng, 0.75, 1));
    }
    return dice.finished(out, 0.001, 0.02);
}

/// how a call goes: its pitch as shares of its hz, its loudness, over its length
pub const Saying = struct { line: Throat.Curve, loud: Throat.Curve };

pub const plain: Saying = .{
    .line = &.{ .{ 0, 0.8 }, .{ 0.16, 1.1 }, .{ 0.55, 1.03 }, .{ 1, 0.76 } },
    .loud = &.{ .{ 0, 0 }, .{ 0.07, 1 }, .{ 0.65, 0.8 }, .{ 1, 0 } },
};

pub const Call = struct { hz: f32, harsh: f32, long: f32 };

pub fn one_call(gpa: std.mem.Allocator, rng: *Rng, saying: Saying, call: Call) Error!Samples {
    const harsh = call.harsh;
    const out = try signal.silence(gpa, call.long);
    var phases: [2]f32 = .{ 0, 0.4 };
    var tubes: [4]signal.Filter = @splat(.{});
    var wander: signal.Filter = .{};
    var air: signal.Filter = .{};
    var chaos: f32 = 0.37;
    var loud: f32 = 1;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / call.long;
        const line = call.hz * Throat.at(saying.line, share);
        const shake = 1 + (0.8 + 2.4 * harsh) * wander.next(signal.white(rng), 95, 0.7).low;
        const last = phases[0];
        // each beat of the folds closes harder or softer than the last, by no rule heard as one
        if (signal.turn(&phases[0], line * shake) < last) {
            chaos = 3.9 * chaos * (1 - chaos);
            loud = 1 - harsh * 0.8 * chaos;
        }
        _ = signal.turn(&phases[1], line * 0.497 * shake);
        const one = std.math.pow(f32, @max(0, 1 - phases[0] * 2.4), 1.4) * loud;
        const two = std.math.pow(f32, @max(0, 1 - phases[1] * 3), 2) * harsh * 0.6;
        const noise = air.next(signal.white(rng), 1900, 0.7).band;
        const voiced = one + two - 0.3;
        const source = voiced + noise * (0.1 + 0.4 * harsh) * (0.3 + one);
        const wide = Throat.at(&.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ 0.6, 0.85 }, .{ 1, 0.2 } }, share);
        const first = 850 + 520 * wide;
        var heard: f32 = 0.05 * source;
        heard += tubes[0].next(source, first, 4).band * 1.5;
        heard += tubes[1].next(source, 1480 + 420 * wide, 5).band * 1.6 * wide;
        heard += tubes[2].next(source, 2900, 4).band * 0.7 * wide;
        heard += tubes[3].next(source, 4300, 3).band * 0.25 * wide;
        sample.* = heard * Throat.at(saying.loud, share);
    }
    signal.level(out, 0.95);
    _ = signal.bent(out, 1.2 + 1.2 * harsh);
    signal.ends(out, 0.003, 0.014);
    return out;
}

/// it knocks in its throat: drops into a hollow. numbers: knocks, seconds between, hz, ring
fn tok(ask: Ask) Error!Samples {
    const count = stuff.whole(ask.number(0, 2));
    const gap = ask.number(1, 0.13);
    const hz = ask.number(2, 760);
    const ring = ask.number(3, 0.05);
    var rng = stuff.by_take(ask);
    const knocks: f32 = @floatFromInt(count);
    const out = try signal.silence(ask.gpa, gap * knocks * 1.15 + ring * 1.5);
    var at: f32 = 0;
    for (0..count) |_| {
        const own = hz * dice.between(&rng, 0.95, 1.05);
        const loud = dice.between(&rng, 0.75, 1);
        var phase: f32 = 0;
        for (out[@min(signal.samples_in(at), out.len)..], 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            if (now > ring * 1.3) break;
            const swept = own * (0.72 + 0.5 * @exp(-now * 85));
            sample.* += signal.sine(signal.turn(&phase, swept)) * signal.decay(now, ring) * loud *
                @min(1, now * 1500);
        }
        stuff.grain(out, &rng, at, own * 2.4, 1.2, 0.006, 1.3 * loud);
        stuff.grain(out, &rng, at, own * 0.5, 1.5, 0.02, 0.9 * loud);
        at += gap * dice.between(&rng, 0.82, 1.2);
    }
    return dice.finished(out, 0.0004, 0.02);
}

/// a crow's wings: a push of air each beat, the quills sing over it, torn ones clatter
/// numbers: beats, seconds a beat, torn 0 to 1
fn wings(ask: Ask) Error!Samples {
    const count = stuff.whole(ask.number(0, 3));
    const gap = ask.number(1, 0.19);
    const torn = ask.number(2, 0);
    var rng = stuff.by_take(ask);
    const beats: f32 = @floatFromInt(count);
    const out = try signal.silence(ask.gpa, gap * beats * 1.1 + 0.12);
    var at: f32 = 0.01;
    for (0..count) |k| {
        const loud = dice.between(&rng, 0.6, 1) * (1 - 0.14 * @as(f32, @floatFromInt(k)));
        var air: signal.Filter = .{};
        var quill: signal.Filter = .{};
        const start = signal.samples_in(at);
        const down = gap * 0.5;
        var flutter: f32 = 0;
        for (out[@min(start, out.len)..], 0..) |*sample, i| {
            const share = signal.seconds_at(i) / down;
            if (share >= 1) break;
            const push = @sin(std.math.pi * std.math.pow(f32, share, 0.6));
            _ = signal.turn(&flutter, 48 + 60 * push);
            const flaps = 1 - (0.25 + 0.5 * torn) * (0.5 + 0.5 * signal.sine(flutter));
            const noise = signal.white(&rng) * push * push * loud;
            sample.* += air.next(noise, 330 + 420 * push, 0.8).band * 1.8 +
                quill.next(noise, 2500 - 700 * torn, 1.3).band * 0.5 * flaps;
        }
        for (0..stuff.whole(torn * 7)) |_| {
            const late = at + down * dice.between(&rng, 0.2, 0.9);
            stuff.grain(out, &rng, late, dice.spread(&rng, 900, 2600), 3, 0.008, torn * loud * 0.8);
        }
        at += gap * dice.between(&rng, 0.93, 1.09);
    }
    return dice.finished(out, 0.004, 0.03);
}

/// it folds its wings and falls: air that climbs and is cut off. numbers: seconds, top hz, torn
fn dive(ask: Ask) Error!Samples {
    const long = ask.number(0, 0.2);
    const top = ask.number(1, 1500);
    const torn = ask.number(2, 0.2);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var flutter: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const speed = share * share;
        _ = signal.turn(&flutter, 40 + 95 * speed);
        const flaps = 1 - torn * (0.5 + 0.5 * signal.sine(flutter));
        const push = signal.white(&rng) * (0.1 + 0.9 * speed) * flaps * @min(1, (1 - share) * 16);
        const hz = top * (0.32 + 0.68 * speed);
        sample.* = one.next(push, hz, 1.4).band + two.next(push, hz * 0.42, 1).band * 0.9;
    }
    return dice.finished(out, 0.006, 0.006);
}

/// a beak driven into a shell: a hard point, the plate under it, a splinter off it
/// numbers: size, hz of the plate, ring, how much breaks 0 to 1
fn peck(ask: Ask) Error!Samples {
    const size = ask.number(0, 1);
    const hz = ask.number(1, 520);
    const ring = ask.number(2, 0.05);
    const breaks = ask.number(3, 0.4);
    var rng = stuff.by_take(ask);
    const push = try signal.silence(ask.gpa, ring * 1.4 + 0.12);
    stuff.shove(push, &rng, 0, 1.5, 0.0005);
    stuff.shove(push, &rng, dice.between(&rng, 0.009, 0.014), 0.5, 0.0006);
    const own = hz / size * dice.between(&rng, 0.93, 1.08);
    const partials = [_]stuff.Partial{
        .{ .hz = own * 0.41, .gain = 1.1, .ring = ring * 1.3 },
        .{ .hz = own, .gain = 1.1, .ring = ring },
        .{ .hz = own * 1.71, .gain = 1.3, .ring = ring * 0.8 },
        .{ .hz = own * 2.83, .gain = 1.8, .ring = ring * 0.6 },
        .{ .hz = own * 4.6, .gain = 2, .ring = ring * 0.4 },
        .{ .hz = own * 7.3, .gain = 1.4, .ring = ring * 0.2 },
    };
    const out = try stuff.rung(ask.gpa, push, &partials, stuff.still);
    signal.level(out, 1);
    for (0..stuff.whole(breaks * 16)) |_| {
        const share = signal.chance(&rng);
        const loud = dice.between(&rng, 0.2, 0.7) * (1 - share);
        stuff.grain(out, &rng, 0.012 + share * 0.09, dice.spread(&rng, 1100, 3800), 3, 0.007, loud);
    }
    return dice.finished(out, 0.0002, 0.02);
}

/// forged iron, short and held in a socket: a harpoon's shank and barb. numbers: hz, ring seconds
fn iron(ask: Ask) Error!Samples {
    const hz = ask.number(0, 640);
    const ring = ask.number(1, 0.12);
    var rng = dice.by_take(ask);
    const push = try signal.silence(ask.gpa, ring * 1.5 + 0.02);
    click(push, &rng, 0, 1, 0.0012);
    click(push, &rng, 0.006, 0.4, 0.001);
    const ratios = [_]f32{ 1, 1.47, 2.09, 2.76, 3.62, 5.4, 7.1 };
    var partials: [ratios.len]stuff.Partial = undefined;
    for (&partials, ratios) |*partial, ratio| partial.* = .{
        .hz = hz * ratio * dice.between(&rng, 0.99, 1.01),
        .gain = dice.between(&rng, 0.5, 1) / @sqrt(ratio),
        .ring = ring / std.math.pow(f32, ratio, 0.6),
    };
    return dice.finished(try stuff.rung(ask.gpa, push, &partials, stuff.still), 0.0002, 0.02);
}

// two bits of iron touch: noise both ways, gone in `long` seconds
fn click(push: Samples, rng: *Rng, at: f32, gain: f32, long: f32) void {
    const start = @min(signal.samples_in(at), push.len);
    const end = @min(start + signal.samples_in(long * 1.2), push.len);
    for (push[start..end], 0..) |*force, i| {
        force.* += signal.white(rng) * gain * signal.decay(signal.seconds_at(i), long);
    }
}
