//! what the crows of the field say: one asks, scolds or has the last word, all shout, some chuckle

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Rng = @import("engine:Rng.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");
const crow = @import("../himself/crow.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "field.says", .make = says },
    .{ .name = "field.mobbed", .make = mobbed },
    .{ .name = "field.chuckle", .make = chuckle },
};

const asks: crow.Saying = .{
    .line = &.{ .{ 0, 0.78 }, .{ 0.3, 0.9 }, .{ 0.8, 1.22 }, .{ 1, 1.3 } },
    .loud = &.{ .{ 0, 0 }, .{ 0.1, 0.7 }, .{ 0.75, 1 }, .{ 1, 0 } },
};
const last_word: crow.Saying = .{
    .line = &.{ .{ 0, 0.85 }, .{ 0.1, 1.16 }, .{ 0.4, 1.02 }, .{ 0.75, 0.84 }, .{ 1, 0.6 } },
    .loud = &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.5, 0.85 }, .{ 0.8, 0.5 }, .{ 1, 0 } },
};
const scolds: crow.Saying = .{
    .line = &.{ .{ 0, 1 }, .{ 0.12, 1.2 }, .{ 0.5, 1.12 }, .{ 1, 0.9 } },
    .loud = &.{ .{ 0, 0 }, .{ 0.04, 1 }, .{ 0.5, 0.9 }, .{ 1, 0 } },
};
const sayings = [_]crow.Saying{ asks, crow.plain, last_word, scolds };

/// one crow says one thing
/// numbers: 0 it asks 1 a plain caw 2 the last word 3 it scolds, hz, harsh 0 to 1, seconds
fn says(ask: Ask) Error!Samples {
    var rng = stuff.for_arms(ask);
    const hz = ask.number(1, 430) * dice.between(&rng, 0.95, 1.05);
    const long = ask.number(3, 0.26) * dice.between(&rng, 0.92, 1.08);
    const call: crow.Call = .{ .hz = hz, .harsh = ask.number(2, 0.6), .long = long };
    const saying = sayings[stuff.whole(ask.number(0, 1))];
    return dice.finished(try crow.one_call(ask.gpa, &rng, saying, call), 0.001, 0.02);
}

// no two that follow each other are of one age
const ages = [_]f32{ 1, 1.34, 0.76, 1.15, 0.88, 1.5, 0.82 };

/// they all shout him down: one by one, each falls back as the next is there
/// numbers: seconds, calls, hz, where it is at its worst as a share, harsh
fn mobbed(ask: Ask) Error!Samples {
    const long = ask.number(0, 1);
    const calls = stuff.whole(ask.number(1, 10));
    const middle = ask.number(2, 430);
    const top = ask.number(3, 0.4);
    const harsh = ask.number(4, 0.75);
    var rng = stuff.for_arms(ask);
    const out = try signal.silence(ask.gpa, long + 0.25);
    const gap = long / @as(f32, @floatFromInt(calls));
    for (0..calls) |k| {
        const off = 0.38 * (signal.chance(&rng) - 0.5) * @as(f32, if (k == 0) 0 else 1);
        const at = (@as(f32, @floatFromInt(k)) + off) * gap;
        const share = at / long;
        const swell = if (share < top)
            0.7 + 0.3 * share / top
        else
            1 - 0.6 * (share - top) / (1 - top);
        const age = ages[(k * 3 + ask.take) % ages.len];
        const hz = middle * age * dice.between(&rng, 0.96, 1.04);
        const saying = if (signal.chance(&rng) < 0.7) scolds else crow.plain;
        const one = try crow.one_call(ask.gpa, &rng, saying, .{
            .hz = hz,
            .long = @max(0.1, gap * dice.between(&rng, 1.1, 1.5)),
            .harsh = harsh * dice.between(&rng, 0.6, 1.2),
        });
        defer ask.gpa.free(one);
        for (one, 0..) |*sample, i| {
            const past = signal.seconds_at(i) - gap;
            if (past > 0) sample.* *= 0.1 + 0.9 * @exp(-past * 60);
        }
        const is_far = k % 3 == 2;
        if (is_far) matter.muffle(one, &.{.{ 0, 1900 }});
        signal.add(out, one, @max(0, at), swell * dice.between(&rng, 0.6, 1));
    }
    return dice.finished(out, 0.001, 0.05);
}

/// low in its throat, for who stands near: soft drops in a hollow neck, a run at a time
/// numbers: runs, drops a run, seconds a drop, hz
fn chuckle(ask: Ask) Error!Samples {
    const runs = stuff.whole(ask.number(0, 2));
    const drops = stuff.whole(ask.number(1, 5));
    const gap = ask.number(2, 0.042);
    const hz = ask.number(3, 620);
    var rng = stuff.for_arms(ask);
    const each = @as(f32, @floatFromInt(drops)) * gap * 1.5 + 0.12;
    const out = try signal.silence(ask.gpa, @as(f32, @floatFromInt(runs)) * each + 0.12);
    var at: f32 = 0.002;
    for (0..runs) |run| {
        const lower = 1 - 0.1 * @as(f32, @floatFromInt(run));
        const own = hz * lower * dice.between(&rng, 0.96, 1.04);
        for (0..drops) |k| {
            const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(drops));
            const swell = 0.45 + 0.55 * @sin(std.math.pi * (share * 0.8 + 0.15));
            drop(out, &rng, at, own, swell * dice.between(&rng, 0.7, 1));
            at += gap * (0.8 + 0.7 * share) * dice.between(&rng, 0.84, 1.2);
        }
        at += dice.between(&rng, 0.07, 0.12);
    }
    return dice.finished(try matter.hollow(ask.gpa, out, 0.25, 0.3, 0.04), 0.0005, 0.03);
}

fn drop(out: Samples, rng: *Rng, at: f32, hz: f32, loud: f32) void {
    var phase: f32 = 0;
    var neck: signal.Filter = .{};
    var gape: signal.Filter = .{};
    for (out[@min(signal.samples_in(at), out.len)..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > 0.05) break;
        const falls = signal.turn(&phase, hz * (0.66 + 0.5 * @exp(-now * 130)));
        const tone = signal.sine(falls) * signal.decay(now, 0.045);
        const puff = signal.white(rng) * signal.decay(now, 0.014);
        sample.* += loud * @min(1, now * 1300) * (tone * 0.7 +
            neck.next(puff, hz * 1.9, 4).band * 1.5 + gape.next(puff, 2700, 3).band * 0.6);
    }
}
