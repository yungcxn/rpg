//! loose stones that knock on each other, and what else a tide drags along at each level

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const grist = @import("../../form/wolf/grist.zig");
const basalt = @import("basalt.zig");

const Gpa = std.mem.Allocator;
const Curve = Throat.Curve;
const Samples = signal.Samples;

/// loose stones that knock on each other: how many a second, how big (hz), how near (what is above
/// it is lost on the way), how loud, all over time. `wide` octaves to each side of the size
pub const Way = struct {
    seconds: f32,
    many: Curve,
    size: Curve,
    near: Curve,
    vol: Curve,
    wide: f32 = 0.8,
    // seconds a stone of 1 khz rings
    ring: f32 = 0.02,
    // how many of them roll on: two to four knocks that never keep a pace
    rolls: f32 = 0.35,
    // 0 dry and crumbling, 1 round and clear
    clear: f32 = 0.5,
    // how many are chips off the big ones, three octaves up
    chips: f32 = 0,
    // how far single knocks are pressed into the rest
    dense: f32 = 3,
};

pub fn heap(gpa: Gpa, seed: usize, way: Way) !Samples {
    const out = try signal.silence(gpa, way.seconds + 0.09);
    var rng: Rng = .init(@as(u32, @truncate(seed)) *% 2654435761 +% 1009);
    var now: f32 = 0.004 * signal.chance(&rng);
    while (now < way.seconds) : (now += signal.wait(&rng, @max(Throat.at(way.many, now), 1))) {
        const size = Throat.at(way.size, now);
        const chip: f32 = if (signal.chance(&rng) < way.chips) 5 + 5 * signal.chance(&rng) else 1;
        const hz = chip * size * std.math.pow(f32, 2, way.wide * (2 * signal.chance(&rng) - 1));
        const luck = signal.chance(&rng);
        var loud = (0.16 + 0.84 * luck * luck * luck) * std.math.pow(
            f32,
            size / hz * @sqrt(chip),
            0.4,
        );
        var knocks: usize = 1;
        if (signal.chance(&rng) < way.rolls) {
            knocks += 1 + @as(usize, @trunc(signal.chance(&rng) * 2.99));
        }
        var when = now;
        for (0..knocks) |_| {
            if (when >= way.seconds) break;
            // it comes down on another side each time
            clack(out, &rng, when, hz * (0.86 + 0.3 * signal.chance(&rng)), loud, way);
            when += (0.014 + 0.05 * signal.chance(&rng)) * std.math.pow(f32, 900 / hz, 0.25);
            loud *= 0.4 + 0.5 * signal.chance(&rng);
        }
    }
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const hz = Throat.at(way.near, signal.seconds_at(i));
        sample.* = two.next(one.next(sample.*, hz, 0.7).low, hz, 0.6).low;
    }
    signal.no_offset(out);
    _ = grist.press(out, way.dense);
    for (out, 0..) |*sample, i| sample.* *= Throat.at(way.vol, signal.seconds_at(i));
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.01);
    return out;
}

// one stone on another: a short soft push, three modes that fit no scale, the crumbs between them
fn clack(out: Samples, rng: *Rng, when: f32, hz: f32, loud: f32, way: Way) void {
    const ratios = [3]f32{ 1, 1.62 + 0.7 * signal.chance(rng), 2.8 + 1.3 * signal.chance(rng) };
    const ring = way.ring * @sqrt(1000 / hz) * (0.6 + 0.8 * signal.chance(rng));
    const push_long = std.math.clamp(0.26 * signal.rate / hz, 5, 26);
    var modes: [3]signal.Mode = @splat(.{});
    var crumbs: signal.Filter = .{};
    const start = signal.samples_in(when);
    const long = signal.samples_in(ring * 1.1 + 0.004);
    for (out[@min(start, out.len)..@min(start + long, out.len)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = basalt.num(i) / push_long;
        const push = if (share < 1) @sin(std.math.pi * share) * 1.57 / push_long else 0;
        const dust = @min(basalt.num(i) / 12, 1) * crumbs.next(
            signal.white(rng),
            hz * 3,
            0.8,
        ).band * signal.decay(now, 0.005 + 2 / hz);
        const body = modes[0].next(push, hz * ratios[0], ring) +
            0.7 * modes[1].next(push, hz * ratios[1], ring * 0.7) +
            0.45 * modes[2].next(push, hz * ratios[2], ring * 0.45);
        sample.* += loud * (body + (0.75 - 0.6 * way.clear) * dust);
    }
}

// what it is made of. 1 dry crumbs and chips under a thin mist, 2 round clear pebbles with his pots
// among them, 3 lumps of basalt and what they grind
const Matter = struct {
    far: f32,
    near: f32,
    wide: f32,
    ring: f32,
    clear: f32,
    many: f32,
    rolls: f32,
    chips: f32 = 0,
    dense: f32 = 3,
};

pub const matters = [3]Matter{
    .{
        .far = 4300,
        .near = 2300,
        .wide = 0.6,
        .ring = 0.01,
        .clear = 0,
        .many = 150,
        .rolls = 0.15,
        .dense = 3.6,
    },
    .{
        .far = 2500,
        .near = 1150,
        .wide = 0.7,
        .ring = 0.028,
        .clear = 1,
        .many = 74,
        .rolls = 0.45,
    },
    .{
        .far = 1100,
        .near = 400,
        .wide = 1.0,
        .ring = 0.024,
        .clear = 0.35,
        .many = 66,
        .rolls = 0.55,
        .chips = 0.45,
    },
};

// blades bend and spring back one after the other: ticks so thin that they are a rustle
pub fn grass(gpa: Gpa, seed: usize, seconds: f32, comes: bool) !Samples {
    const few: f32 = 36;
    const lots: f32 = 170;
    return matter.pieces(
        gpa,
        seed,
        seconds,
        if (comes) &.{ .{ 0, few }, .{ seconds, lots } } else &.{ .{ 0, lots }, .{ seconds, few } },
        2600,
        7200,
        0.003,
        if (comes) &.{ .{ 0, 0.1 }, .{ seconds, 1 } } else &.{ .{ 0, 1 }, .{ seconds, 0.05 } },
    );
}

pub fn pots(gpa: Gpa, seed: usize, knocks: []const [2]f32) !Samples {
    const out = try signal.silence(gpa, knocks[knocks.len - 1][0] + 0.15);
    for (knocks, 0..) |knock, k| signal.add(out, try pot(gpa, seed + 3 * k), knock[0], knock[1]);
    return out;
}

// a clay pot among them, level 2: hollow, round, never twice the same
fn pot(gpa: Gpa, seed: usize) !Samples {
    const hz = 392 + 31 * basalt.num(seed % 5);
    return grist.struck(gpa, 0.13, &.{
        .{ hz, 1, 0.1 },
        .{ hz * 2.37, 0.7, 0.06 },
        .{ hz * 3.91, 0.45, 0.04 },
        .{ hz * 6.3, 0.3, 0.02 },
    }, 0.0006);
}

// the weight that is dragged along at level 3: rock over ground, it catches and lets go
pub fn hauled(gpa: Gpa, seed: usize, seconds: f32, comes: bool) !Samples {
    const s = seconds;
    const out = try grist.grind(
        gpa,
        seed,
        s,
        if (comes) &.{ .{ 0, 60 }, .{ s, 330 } } else &.{ .{ 0, 380 }, .{ s, 60 } },
        1,
        &.{ .{ 171, 1, 0.03 }, .{ 293, 0.9, 0.022 }, .{ 640, 0.6, 0.012 }, .{ 1480, 0.35, 0.006 } },
        &.{.{ 0, 1 }},
    );
    var rng: Rng = .init(@as(u32, @truncate(seed)) *% 7919 +% 3);
    var holds: f32 = 0.5;
    var next: f32 = 0;
    var smooth: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now >= next) {
            next = now + 0.035 + 0.05 * signal.chance(&rng);
            holds = if (holds > 0.4) 0.12 else 0.6 + 0.4 * signal.chance(&rng);
        }
        smooth += (holds - smooth) * 0.004;
        const share = now / s;
        sample.* *= smooth * if (comes) 0.12 + 0.88 * share * share else (1 - share) * (1 - share);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.012);
    return out;
}
