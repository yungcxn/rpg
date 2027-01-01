//! what a blow presses out of him: shut teeth, all his air at once, the hole the sword left

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Gorge = @import("engine:audio/made/Gorge.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("../../pirate/captain/dice.zig");
const stuff = @import("../stuff.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "dead.grunt", .make = grunt },
    .{ .name = "dead.roar", .make = roar },
    .{ .name = "dead.wound", .make = wound },
    .{ .name = "dead.gulp", .make = gulp },
};

/// what a blow presses out of him through shut teeth. numbers: hz, seconds, open 0 to 1
fn grunt(ask: Ask) Error!Samples {
    const hz = ask.number(0, 105);
    const long = ask.number(1, 0.2);
    const open = ask.number(2, 0.25);
    var rng = stuff.by_take(ask);
    const own = hz * dice.between(&rng, 0.92, 1.1);
    const voice: Throat = .{
        .seconds = long,
        .length = 0.2,
        .seed = rng.next(),
        .hz = &.{ .{ 0, own * 1.25 }, .{ long * 0.3, own * 1.1 }, .{ long, own * 0.8 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ long * 0.35, 0.7 }, .{ long, 0 } },
        .press = &.{ .{ 0, 0.9 }, .{ long, 0.35 } },
        .open = &.{ .{ 0, open * 0.6 }, .{ long * 0.3, open }, .{ long, open * 0.3 } },
        .hump = &.{ .{ 0, 0.4 }, .{ long, 0.6 } },
        .tight = &.{.{ 0, 0.55 }},
        .breath = &.{ .{ 0, 0.3 }, .{ long * 0.5, 0.35 }, .{ long, 0.7 } },
        .jet = &.{ .{ 0, 0.16 }, .{ long, 0.1 } },
        .wild = &.{ .{ 0, 0.35 }, .{ long * 0.3, 0.15 }, .{ long, 0.45 } },
        .sub = &.{ .{ 0, 0.3 }, .{ long, 0.55 } },
        .chest = 0.6,
        .drive = 0.6,
        .bright = 2600,
    };
    return dice.finished(try voice.render(ask.gpa), 0.001, 0.02);
}

/// the dead lungs emptied at one go
/// numbers: hz, seconds, metres, torn 0 to 1, second it breaks out
fn roar(ask: Ask) Error!Samples {
    const hz = ask.number(0, 120);
    const long = ask.number(1, 0.6);
    const metres = ask.number(2, 0.24);
    const torn = ask.number(3, 0.7);
    const breaks = ask.number(4, 0.03);
    var rng = stuff.by_take(ask);
    const top = dice.between(&rng, 1.35, 1.6);
    const voice: Gorge = .{
        .seconds = long,
        .length = metres,
        .seed = rng.next(),
        .hz = &.{
            .{ 0, hz * 0.9 },                 .{ breaks + 0.04, hz * top },
            .{ long * 0.45, hz * top * 0.9 }, .{ long, hz * 0.88 },
        },
        .vol = &.{
            .{ 0, 0 }, .{ breaks, 0.9 }, .{ long * 0.3, 1 }, .{ long * 0.7, 0.55 }, .{ long, 0 },
        },
        .lungs = &.{ .{ 0, 2.8 }, .{ long * 0.4, 2.3 }, .{ long, 1.2 } },
        .even = &.{ .{ 0, 0.66 }, .{ long * 0.3, 0.48 }, .{ long * 0.7, 0.62 }, .{ long, 0.85 } },
        .open = &.{ .{ 0, 0.25 }, .{ breaks + 0.05, 1 }, .{ long * 0.6, 0.8 }, .{ long, 0.3 } },
        .hump = &.{ .{ 0, 0.6 }, .{ long * 0.3, 0.32 }, .{ long, 0.55 } },
        .tight = &.{.{ 0, 0.5 }},
        .breath = &.{ .{ 0, 0.18 }, .{ long * 0.4, 0.1 }, .{ long, 0.4 } },
        .wild = &.{ .{ 0, 0.15 }, .{ long * 0.3, 0.42 * torn }, .{ long, 0.3 } },
        .slap_hz = &.{ .{ 0, 104 }, .{ long * 0.3, 61 }, .{ long * 0.55, 97 }, .{ long, 70 } },
        .slap = &.{ .{ 0, 0.1 * torn }, .{ long * 0.4, 0.26 * torn }, .{ long, 0.12 * torn } },
        .chest = 0.3,
        .drive = 0.8,
        .bright = 3400,
    };
    return dice.finished(try voice.render(ask.gpa), 0.002, 0.03);
}

/// air pressed out through the hole the sword left: no voice, a chest and a torn edge
/// numbers: seconds, hz of the chest, edge 0 to 1, push
fn wound(ask: Ask) Error!Samples {
    return through_hole(ask, .out);
}

/// as `wound`, the air drawn in by it
fn gulp(ask: Ask) Error!Samples {
    return through_hole(ask, .in);
}

fn through_hole(ask: Ask, way: enum { out, in }) Error!Samples {
    const long = ask.number(0, 0.35);
    const hz = ask.number(1, 310);
    const edge = ask.number(2, 0.4);
    const front = ask.number(3, 0.3);
    var rng = stuff.by_take(ask);
    const out = try signal.silence(ask.gpa, long);
    var chest: [4]signal.Filter = @splat(.{});
    var lip: signal.Filter = .{};
    var gust: signal.Filter = .{};
    const bands = [_]f32{ 1, 2.65, 4.7, 8.1 };
    const louds = [_]f32{ 1.5, 1.15, 0.8, 0.4 };
    var flap: f32 = 0;
    var parted: f32 = 1;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const opens = @min(1, now / (0.012 + 0.05 * (1 - front)));
        const push = switch (way) {
            .out => opens * std.math.pow(f32, 1 - share, 1.3),
            .in => std.math.pow(f32, share, 1.5) * @min(1, (1 - share) * 14),
        };
        const wanders = @max(0.15, 1 + 11 * gust.next(signal.white(&rng), 17, 0.8).low);
        // the torn edge sticks now and then: never evenly, so it is no buzz
        const before = flap;
        if (signal.turn(&flap, (34 + 40 * push)) < before) parted = dice.between(&rng, 0.35, 1);
        const shut = 1 - edge * (1 - parted) * @exp(-flap * 5);
        const air = signal.white(&rng) * push * wanders * shut;
        const tone = hz * switch (way) {
            .out => 1.12 - 0.3 * share,
            .in => 0.82 + 0.4 * share,
        };
        var heard: f32 = 0;
        for (&chest, bands, louds) |*band, ratio, loud| {
            heard += band.next(air, tone * ratio, 3.2).band * loud;
        }
        sample.* = heard + lip.next(air, 3300, 0.8).band * 0.22 * (0.3 + edge);
    }
    return dice.finished(out, 0.002, 0.03);
}
