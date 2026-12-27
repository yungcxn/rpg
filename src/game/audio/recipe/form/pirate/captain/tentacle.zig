//! an arm of the deep: wet flesh laid down, its tip that cracks, its hide drawn tight round a foe

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const wet_grain = @import("wet_grain.zig");
const rested = @import("rested.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const Filter = signal.Filter;
const knock = wet_grain.knock;

pub const makers = [_]Maker{
    .{ .name = "deep.flesh", .make = flesh },
    .{ .name = "deep.whip", .make = whip },
    .{ .name = "deep.hide", .make = hide },
};

/// heavy flesh laid down on something: contact runs along it, the fat behind it shakes
/// numbers: weight 0 to 1 | seconds the contact runs | hz of the shaking fat | wet
fn flesh(ask: Ask) Error!Samples {
    const mass, const lays, const fat, const wet = ask.numbers[0..4].*;
    var rng = dice.by_take(ask);
    const long = lays + 0.16 + 0.22 * mass;
    const out = try signal.silence(ask.gpa, long);
    const slaps = 2 + @as(usize, @intFromFloat(lays * 90));
    for (0..slaps) |k| {
        const share = @as(f32, @floatFromInt(k + 1)) / @as(f32, @floatFromInt(slaps));
        const at = lays * @sqrt(share) - lays * @sqrt(1 / @as(f32, @floatFromInt(slaps)));
        const loud = share * dice.between(&rng, 0.75, 1);
        const body = dice.between(&rng, 330, 520) * (1.3 - 0.5 * mass);
        knock(out, &rng, at, body, 0.6, 0.05, 1.5 * loud);
        knock(out, &rng, at, dice.between(&rng, 1300, 2100), 0.6, 0.012, 1.1 * loud);
        knock(out, &rng, at + 0.004, dice.between(&rng, 2600, 3600), 0.9, 0.006, wet * loud);
    }
    // the fat is a slack bag: a push of many pitches that sways as it settles
    var bags: [3]Filter = @splat(.{});
    const landed = signal.samples_in(lays * 0.8);
    for (out[landed..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const noise = signal.white(&rng) * @min(1, now * 260);
        const sways = 1 + 0.5 * @sin(std.math.tau * (15 - 20 * now) * now + 1.3);
        var bag: f32 = 0;
        for (&bags, [_]f32{ 1, 1.9, 3.3 }, [_]f32{ 2.2, 1.1, 0.5 }) |*filter, ratio, loud| {
            const ring = (0.1 + 0.2 * mass) / ratio;
            bag += filter.next(noise, fat * ratio, 1.6).band * loud * signal.decay(now, ring);
        }
        sample.* += bag * sways * mass * 2.4;
    }
    const drops: usize = @intFromFloat(wet * 12);
    for (0..drops) |_| {
        const at = lays + dice.between(&rng, 0.03, 0.14);
        knock(out, &rng, at, dice.spread(&rng, 900, 3200), 1.4, 0.007, 0.35 * wet);
    }
    return dice.finished(out, 0.0004, 0.05);
}

const crack_samples = 34;

/// a long arm through the air: a dull push of air, thinner to its tip, at the end the tip cracks
/// numbers: seconds until the crack | how hard it cracks | hz of the thick end
fn whip(ask: Ask) Error!Samples {
    const until, const crack, const thick = ask.numbers[0..3].*;
    var rng = dice.by_take(ask);
    const out = try signal.silence(ask.gpa, until + 0.09);
    var air: Filter = .{};
    var edge: Filter = .{};
    var gust: wet_grain.Gust = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = @min(1, now / until);
        const hz = thick * std.math.pow(f32, 7, share * share);
        const push = share * share * (if (share < 1) 1 else signal.decay(now - until, 0.03));
        const noise = air.next(signal.white(&rng), hz, 1.3).band;
        sample.* = edge.next(noise, hz * 1.5, 0.7).low * push * gust.next(&rng, 70, 0.4);
    }
    // the tip passes the speed of sound: one pressure front there and back
    const at = signal.samples_in(until);
    for (out[at..][0..crack_samples], 0..) |*sample, i| {
        const share = @as(f32, @floatFromInt(i)) / (crack_samples / 2) - 1;
        sample.* += -share * @exp(-share * share * 1.2) * 2.2 * crack;
    }
    knock(out, &rng, until, 2100, 0.6, 0.02, 1.6 * crack);
    return dice.finished(out, 0.004, 0.02);
}

const slip_samples = 110;

/// wet hide drawn tight over something hard: it sticks, gives, sticks
/// numbers: hz it slips at the start | at the end | seconds | size of the body in hz
fn hide(ask: Ask) Error!Samples {
    const from, const to, const long, const body = ask.numbers[0..4].*;
    var rng = dice.by_take(ask);
    const push = try signal.silence(ask.gpa, long);
    var now: f32 = 0;
    while (now < long - 0.01) {
        const share = now / long;
        const hz = from * std.math.pow(f32, to / from, share) * dice.between(&rng, 0.6, 1.5);
        const loud = dice.between(&rng, 0.25, 1) * @sin(std.math.pi * (0.12 + 0.83 * share));
        const start = signal.samples_in(now);
        for (push[start..@min(start + slip_samples, push.len)], 0..) |*force, i| {
            const since = signal.seconds_at(i);
            const fades = signal.decay(since, 0.005) * @min(1, since / 0.001);
            force.* += (0.4 + signal.white(&rng)) * loud * fades;
        }
        now += 1 / hz;
    }
    const partials = [_]wet_grain.Partial{
        .{ .hz = body, .gain = 1, .ring = 0.05 },
        .{ .hz = body * 1.83, .gain = 0.9, .ring = 0.034 },
        .{ .hz = body * 3.1, .gain = 0.7, .ring = 0.02 },
        .{ .hz = body * 5.3, .gain = 0.45, .ring = 0.012 },
    };
    const out = try wet_grain.rung(ask.gpa, push, &partials, &.{ .{ 0, 0.85 }, .{ long, 1.35 } });
    return dice.finished(out, 0.004, 0.03);
}

test "an arm's sounds start and end at rest" {
    try rested.check(&makers, &.{
        .{ "deep.flesh", &.{ 0.7, 0.035, 142, 0.4 } },
        .{ "deep.flesh", &.{ 1, 0.004, 128, 0.3 } },
        .{ "deep.whip", &.{ 0.008, 0.8, 230 } },
        .{ "deep.hide", &.{ 50, 120, 0.3, 330 } },
    });
}
