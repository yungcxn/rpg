//! what is hit and what gives in: flesh, bone, cloth, the ground, hot metal

const std = @import("std");
const matter = @import("engine:audio/made/matter.zig");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const Bank = @import("Bank.zig");
const seeded = @import("seeded.zig");

const Ask = Maker.Ask;
const Samples = signal.Samples;

const salt = 991;

pub const makers = [_]Maker{
    .{ .name = "meat", .make = seeded.by(salt, meat) },
    .{ .name = "bone", .make = seeded.by(salt, bone) },
    .{ .name = "rip", .make = seeded.by(salt, rip) },
    .{ .name = "cave", .make = seeded.by(salt, cave) },
    .{ .name = "spew", .make = seeded.by(salt, spew) },
    .{ .name = "cloth", .make = seeded.by(salt, cloth) },
    .{ .name = "quench", .make = seeded.by(salt, quench) },
};

// a shell under the hide was tried and left out, its draws stay
const shell_draws = 15;

/// hz of the body, ms, wet 0 to 1: the hide gives, the inside slaps after it
fn meat(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const long = ask.number(1, 110) / 1000;
    const wet = ask.number(2, 0.4);
    const out = try signal.silence(ask.gpa, long + 0.05);
    var body: Bank = .{};
    for ([_]f32{ 1, 1.7, 2.6, 4.1 }, [_]f32{ 1, 0.7, 0.5, 0.3 }) |ratio, loud| {
        const hz = ask.number(0, 150) * ratio * (1 + 0.06 * signal.white(rng));
        body.add(hz, loud, long * 0.7 / ratio, 0, 0);
    }
    seeded.skip(rng, shell_draws);
    var slap: signal.Filter = .{};
    var juice: signal.Filter = .{};
    body.hit(1.3, 0.0006, 0);
    var drop: f32 = 0;
    var pitch: f32 = 900;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const top = 350 + 3600 * @exp(-now / 0.006);
        const smack = slap.next(signal.white(rng), top, 0.8).low * signal.decay(now, 0.055);
        if (now > 0.012 and signal.chance(rng) < 130.0 / 32000.0) {
            drop = signal.chance(rng) * signal.decay(now, long);
            pitch = 600 + 1500 * signal.chance(rng);
        }
        drop *= 0.992;
        const slick = juice.next(signal.white(rng), pitch, 4).band * drop;
        sample.* = std.math.tanh(body.next() * 1.5 + smack * 2.6) + slick * wet * 3;
    }
    signal.ends(out, 0.0003, 0.03);
    return out;
}

const longest_piece = 3001;

/// hz, pieces, seconds, hollow 0 to 1: one great crack, then what was whole lies in bits
fn bone(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const hz = ask.number(0, 700);
    const pieces: usize = @intFromFloat(ask.number(1, 7));
    const seconds = ask.number(2, 0.3);
    const rings = 0.02 + 0.05 * ask.number(3, 0.4);
    const out = try signal.silence(ask.gpa, seconds + 0.12);
    for (0..pieces) |k| {
        const rank = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(pieces));
        const at = if (k == 0) 0 else 0.012 + seconds * rank * (0.6 + 0.5 * signal.chance(rng));
        const smaller = 1.7 * signal.chance(rng);
        const own = if (k == 0) hz else hz * std.math.pow(f32, 2, smaller);
        const force = if (k == 0) 1.4 else (1 - 0.7 * rank) * (0.25 + 0.6 * signal.chance(rng));
        var piece: Bank = .{};
        for ([_]f32{ 1, 1.58, 2.41, 3.77, 5.3 }, [_]f32{ 1, 0.8, 0.6, 0.4, 0.25 }) |ratio, loud| {
            const off = 1 + 0.05 * signal.white(rng);
            piece.add(own * ratio * off, loud, rings / @sqrt(ratio), 0, 0);
        }
        const start = @min(signal.samples_in(at), out.len);
        for (out[start..@min(start + longest_piece, out.len)], 0..) |*sample, i| {
            if (i == 0) piece.hit(force, 0.00009, 0);
            if (i == 130) piece.hit(force * 0.4, 0.00009, 0);
            sample.* += piece.next();
        }
    }
    var snap: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const crack = snap.next(signal.white(rng), 2700, 0.7).low;
        const twice = signal.decay(now, 0.02) + 0.5 * signal.decay(now - 0.011, 0.012);
        sample.* += crack * twice * 1.4;
    }
    signal.ends(out, 0.0002, 0.02);
    return out;
}

/// seconds, hz at first, hz at last, threads a second: cloth or hide parts thread by thread
fn rip(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(0, 0.2);
    const from = ask.number(1, 900);
    const to = ask.number(2, 2600);
    const threads = ask.number(3, 420);
    const out = try signal.silence(ask.gpa, seconds + 0.04);
    var low: signal.Filter = .{};
    var high: signal.Filter = .{};
    var thread: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = @min(signal.seconds_at(i) / seconds, 1);
        const pull = 0.35 + 0.65 * share;
        if (share < 1 and signal.chance(rng) < threads * pull / signal.rate) {
            const strong = 0.25 + 0.75 * signal.chance(rng) * signal.chance(rng);
            thread = @max(thread, pull * strong);
        }
        thread *= 0.975;
        const noise = signal.white(rng) * thread;
        const hz = from * std.math.pow(f32, to / from, share);
        sample.* = low.next(noise, hz, 1.2).band + 0.6 * high.next(noise, hz * 2.4, 1.5).band;
    }
    signal.ends(out, 0.002, 0.01);
    return out;
}

/// seconds, hz, stones: the ground gives in, sinks and takes its stones along
fn cave(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(0, 0.6);
    const hz = ask.number(1, 90);
    const out = try matter.pieces(
        ask.gpa,
        ask.seed,
        seconds,
        &.{ .{ 0, ask.number(2, 90) }, .{ seconds, 14 } },
        190,
        1500,
        0.022,
        &.{ .{ 0, 0.2 }, .{ 0.05, 1 }, .{ seconds * 0.5, 0.5 }, .{ seconds, 0 } },
    );
    var roof: signal.Filter = .{};
    var low: signal.Filter = .{};
    var shake: f32 = 0;
    var to: f32 = 1;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (i % 700 == 0) to = 0.25 + 0.75 * signal.chance(rng);
        shake += (to - shake) * 0.004;
        const noise = signal.white(rng);
        const rumble = low.next(noise, hz * (1.5 - 0.6 * now / seconds), 2.6).band * 5;
        const sand = roof.next(noise, 900 - 500 * now / seconds, 0.7).low;
        const loud = @min(now / 0.03, 1) * signal.decay(now, seconds * 1.6);
        sample.* = sample.* * 0.8 + (rumble + sand * 0.7) * shake * loud;
    }
    signal.ends(out, 0.004, 0.06);
    return out;
}

/// seconds, hz, stones: the ground throws up: a push from under it, clods fly, then rain down
fn spew(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(0, 0.7);
    const hz = ask.number(1, 420);
    const out = try matter.pieces(
        ask.gpa,
        ask.seed,
        seconds,
        &.{
            .{ 0, 20 },
            .{ seconds * 0.3, 8 },
            .{ seconds * 0.6, ask.number(2, 70) },
            .{ seconds, 10 },
        },
        170,
        1100,
        0.02,
        &.{ .{ 0, 0.4 }, .{ seconds * 0.3, 0.1 }, .{ seconds * 0.65, 0.5 }, .{ seconds, 0 } },
    );
    var jet: signal.Filter = .{};
    var deep: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(rng);
        const rise = @min(now / 0.02, 1) * signal.decay(now, seconds * 0.7);
        const up = jet.next(noise, hz * (0.7 + 2.4 * @min(now / 0.15, 1)), 0.8).band;
        const push = deep.next(noise, 130, 2).band * 3 * signal.decay(now, 0.2);
        sample.* = sample.* * 0.9 + (up * 1.1 + push) * rise;
    }
    signal.ends(out, 0.003, 0.05);
    return out;
}

/// 1 (one flap), seconds, hz: a long coat swung round, the flap ends in a snap
fn cloth(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(1, 0.25);
    const out = try signal.silence(ask.gpa, seconds + 0.03);
    var air: signal.Filter = .{};
    var snap: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / seconds;
        const flap = if (share < 1) std.math.pow(f32, share, 0.85) else 0;
        const swell = flap * flap * (1 - std.math.pow(f32, flap, 14));
        const noise = signal.white(rng);
        const fold = snap.next(noise, 1500, 0.9).band * std.math.pow(f32, flap, 16) * 1.3;
        const wind = air.next(noise, ask.number(2, 420) * (0.5 + 1.5 * flap), 1.1).band;
        const loud = if (share < 1) 1 - share * share * 0.6 else 0;
        sample.* = (wind * swell + fold) * loud;
    }
    signal.ends(out, 0.006, 0.02);
    return out;
}

/// seconds, hz, boiling 0 to 1: red metal in water: it screams, boils in fits, then only ticks
fn quench(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(0, 0.4);
    const boils = ask.number(2, 0.6);
    const out = try signal.silence(ask.gpa, seconds + 0.05);
    var steam: signal.Filter = .{};
    var boil: signal.Filter = .{};
    var bubble: f32 = 0;
    var size: f32 = 500;
    var shut: Bank = .bar(rng, 90, 0.05);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(now / seconds, 1);
        const noise = signal.white(rng);
        if (signal.chance(rng) < (40 + 110 * share) / signal.rate) {
            bubble = 0.4 + 0.6 * signal.chance(rng);
            size = 260 + 900 * signal.chance(rng);
        }
        bubble *= 0.9965;
        size *= 1.00025;
        if (share < 1 and signal.chance(rng) < 26.0 / 32000.0) {
            shut.hit(0.3 * share, 0.0001, 0.1);
        }
        const hiss = steam.next(noise, ask.number(1, 2600) * (1 - 0.45 * share), 0.8).band;
        const wet = boil.next(noise, size, 5).band * bubble * boils * 2.4;
        const fade = @min(now / 0.012, 1) * (1 - share) * (1 - share * 0.4);
        sample.* = (hiss * (0.4 + 0.6 * bubble) + wet) * fade + shut.next();
    }
    signal.ends(out, 0.003, 0.02);
    return out;
}

test "each sound of what gives in comes to rest, the same twice" {
    try @import("test_makers.zig").sound_right(&makers, &.{
        &.{ 160, 60, 0.5, 0 },
        &.{ 760, 10, 0.24, 0.5 },
        &.{ 0.19, 1300, 500, 700 },
        &.{ 0.6, 70, 20 },
        &.{ 0.3, 340, 0 },
        &.{ 1, 0.25, 320 },
        &.{ 0.42, 1800, 0.4 },
    });
}
