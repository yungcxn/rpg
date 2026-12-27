//! powder: a gun far off, the pot a bomb leaves, a bomb that goes off in the ground, their echo

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;

pub const makers = [_]Maker{
    .{ .name = "sky.gun", .make = gun },
    .{ .name = "sky.tonk", .make = tonk },
    .{ .name = "sky.burst", .make = burst },
    .{ .name = "sky.roll", .make = roll },
};

const skipped = 4;

/// one shot of black powder
/// numbers: ms the pressure stands | crack 0 to 1 | seconds the gas pours out, its top hz | ms
/// until the ground gives it back
fn gun(ask: Ask) Error!Samples {
    const push_ms, const crack, const roar, const top, const slap_ms = ask.numbers[0..5].*;
    const push = push_ms / 1000;
    const slap = signal.samples_in(slap_ms / 1000);
    const out = try signal.silence(ask.gpa, roar * 1.6 + 0.1);
    var rng = dice.rng_of(ask.seed, skipped);
    var gas: [2]Filter = @splat(.{});
    var belly: Filter = .{};
    var stirs: [2]Filter = @splat(.{});
    var snap: Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        // friedlander's front: up at once, down through nothing into a long hollow
        const front = @min(now / 0.00012, 1) * (1 - now / push) * @exp(-1.15 * now / push);
        // the gas hangs back while the hollow stands, then pours
        const hollow = 1 - 0.62 * @exp(-std.math.pow(f32, (now - push * 3.2) / (push * 1.7), 2));
        const loud = signal.decay(now, roar) * 0.75 + 0.25 * signal.decay(now, roar * 1.7);
        const eddy = 1 + 1.5 * stirs[0].next(signal.white(&rng), 24, 0.7).low * 14 +
            0.8 * stirs[1].next(signal.white(&rng), 170, 0.7).low * 6;
        const falls = 260 + (top - 260) * @exp(-now / (roar * 0.2));
        const thrown = gas[0].next(signal.white(&rng), falls, 0.6).low;
        const poured = gas[1].next(thrown, falls * 1.5, 0.6).low;
        const deep = belly.next(signal.white(&rng), 190 / (1 + push * 60), 0.9).low;
        const sharp = snap.next(signal.white(&rng), 1700, 0.7).high * signal.decay(now, 0.014);
        sample.* = front * 1.5 + sharp * crack * 0.9 +
            (poured * 1.5 + deep * 1.3) * loud * hollow * @max(eddy, 0.1) * @min(now / 0.0008, 1);
    }
    var i = out.len;
    while (i > slap) {
        i -= 1;
        out[i] += out[i - slap] * 0.45;
    }
    // a gun is too loud for any ear: it is always heard bent
    var dull: Filter = .{};
    for (out) |*sample| {
        const low = dull.next(sample.*, 5200, 0.6).low;
        sample.* = std.math.tanh(low * 1.7);
    }
    return dice.finished(out, 0, 0.06);
}

/// a mortar's cough: the wad leaves a short wide pot and its air rings
/// numbers: hz of the pot | seconds it rings | how much smoke follows
fn tonk(ask: Ask) Error!Samples {
    const hz, const ring, const gas = ask.numbers[0..3].*;
    const out = try signal.silence(ask.gpa, ring * 1.6 + 0.25);
    var rng = dice.rng_of(ask.seed +% 23, skipped);
    var pot: [4]signal.Mode = @splat(.{});
    var wad: Filter = .{};
    var smoke: Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        // the mouth opens as the bomb leaves: the pot's note jumps up a little at once
        const mouth = 1 + 0.16 * (1 - @exp(-now / 0.012));
        const push = wad.next(signal.white(&rng), 2100, 0.6).low * signal.decay(now, 0.022) +
            @as(f32, if (now < 0.0022) 0.5 else 0);
        var air: f32 = 0;
        for (&pot, [_]f32{ 1, 2.86, 4.7, 6.9 }, [_]f32{ 1, 1.1, 0.7, 0.4 }) |*mode, ratio, loud| {
            air += loud * mode.next(push, hz * ratio * mouth, ring / @sqrt(ratio));
        }
        const cough = smoke.next(signal.white(&rng), 380 + 1500 * @exp(-now / 0.03), 0.8).band;
        const puffs = @min(now / 0.02, 1) * signal.decay(@max(now - 0.02, 0), 0.2);
        sample.* = std.math.tanh(air * 0.2 + push * 1.1 + cough * gas * puffs * 1.6);
    }
    return dice.finished(out, 0.0002, 0.04);
}

/// a bomb goes off in the ground: earth holds it for a moment, then it is out
/// numbers: ms of its push | seconds | top hz | ms under the earth
fn burst(ask: Ask) Error!Samples {
    const push_ms, const long, const top, const held_ms = ask.numbers[0..4].*;
    const push = push_ms / 1000;
    const held = held_ms / 1000;
    const out = try signal.silence(ask.gpa, long * 1.5 + 0.1);
    var rng = dice.rng_of(ask.seed +% 113, skipped);
    var fire: [2]Filter = @splat(.{});
    var earth: Filter = .{};
    var tears: Filter = .{};
    var ground: [3]signal.Mode = @splat(.{});
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const inside = now < held;
        const since = @max(now - held, 0);
        const under = @sin(std.math.pi * std.math.clamp(now / (held * 2), 0, 1));
        const front = if (inside) 0 else (1 - since / push) * @exp(-1.1 * since / push) *
            @min(since / 0.0004, 1);
        const falls = if (inside) 420 else 330 + top * @exp(-since / (long * 0.17));
        const gas = fire[1].next(fire[0].next(signal.white(&rng), falls, 0.7).low, falls, 0.6).low;
        const torn = 1 + 9 * tears.next(signal.white(&rng), 90, 0.7).low;
        const loud = if (inside) 0.5 * under else signal.decay(since, long);
        const soil = earth.next(signal.white(&rng), 330, 0.7).low * signal.decay(now, long * 1.3);
        var shakes: f32 = 0;
        for (&ground, [_]f32{ 58, 97, 151 }, [_]f32{ 1, 0.9, 0.6 }) |*mode, hz, part| {
            shakes += part * mode.next(front * 0.02 + under * 0.002, hz, long * 0.4);
        }
        sample.* = std.math.tanh(1.3 * (front * 1.3 + gas * loud * @max(torn, 0.15) * 2.4 +
            soil * 1.2 * @min(now / 0.02, 1) + shakes * 0.8));
    }
    return dice.finished(out, 0.0005, 0.08);
}

/// the shot comes back from land and cloud
/// numbers: seconds | hz of the nearest hill | hills told apart | seconds until the first answers
fn roll(ask: Ask) Error!Samples {
    const long, const top, const hills, const first = ask.numbers[0..4].*;
    const out = try signal.silence(ask.gpa, long);
    var rng = dice.rng_of(ask.seed +% 11, skipped);
    for (0..@intFromFloat(hills)) |k| {
        const share = (@as(f32, @floatFromInt(k)) + 0.6 * signal.chance(&rng)) / hills;
        const at = first + (long - first) * 0.8 * std.math.pow(f32, share, 1.25);
        const wide = 0.05 + 0.16 * share + 0.05 * signal.chance(&rng);
        const loud = std.math.pow(f32, 0.09, share) * (0.6 + 0.4 * signal.chance(&rng));
        const hz = @max(top * std.math.pow(f32, 0.16, share), 130);
        var one: Filter = .{};
        var two: Filter = .{};
        var folds: Filter = .{};
        for (out[@min(signal.samples_in(at), out.len)..], 0..) |*sample, i| {
            const now = signal.seconds_at(i) / wide;
            if (now > 5) break;
            const value = two.next(one.next(signal.white(&rng), hz, 0.8).low, hz, 0.7).low;
            // trees, rocks and the wall of the cloud answer apart
            const stirred = @max(1 + 13 * folds.next(signal.white(&rng), 33, 0.7).low, 0.12);
            const face = @min(now / (0.12 + 0.5 * share), 1) * @exp(-1.4 * now);
            sample.* += value * loud * face * stirred * 2;
        }
    }
    return dice.finished(out, 0.002, long * 0.25);
}

test "powder starts and ends at rest" {
    try rested.check(&makers, &.{
        .{ "sky.gun", &.{ 7, 0.1, 0.22, 1100, 5 } },
        .{ "sky.tonk", &.{ 160, 0.1, 0.1 } },
        .{ "sky.burst", &.{ 9, 0.36, 2800, 8 } },
        .{ "sky.burst", &.{ 8, 0.36, 4600, 1 } },
        .{ "sky.roll", &.{ 0.8, 900, 3, 0.3 } },
    });
}
