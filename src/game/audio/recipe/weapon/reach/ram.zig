//! the flock heard: cloven hooves on turf, wool in the wind, breath, horn; they never bleat

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const grist = @import("../../form/wolf/grist.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

pub fn num(count: anytype) f32 {
    return @floatFromInt(count);
}

/// another take each time a word comes again
pub fn take(now: Cue) usize {
    return 7 * now.before + now.level + 31 * now.number;
}

pub fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 61);
}

/// a hand round the bell: struck, it only clacks: uneven partials, gone in 40 ms
pub fn dead(gpa: Gpa, now: Cue, seed: usize) !Samples {
    const low = now.of(.{ 1130, 640, 352 }) * (1 + 0.02 * num(seed % 3));
    const long = now.of(.{ 0.028, 0.04, 0.06 });
    return matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.12, &.{
            .{ low, 1, long },
            .{ low * 1.52, 0.9, long * 0.9 },
            .{ low * 2.41, 0.8, long * 0.7 },
            .{ low * 3.83, 0.6, long * 0.5 },
            .{ low * 5.9, 0.4, long * 0.35 },
        }, 0.0003), 0, 0.8 },
        .{ try grist.bite(gpa, seed, 3400, 0.005), 0, 0.3 },
    });
}

/// the pole's side on a body, hands tight round it: no tone. 1 a dry hollow stick, 2 thick oak,
/// its brass rings jolt, 3 a bar in meat
pub fn dull(gpa: Gpa, now: Cue, seed: usize) !Samples {
    const low = now.of(.{ 402, 236, 121 }) * (1 + 0.03 * num(seed % 3));
    const out = try grist.struck(gpa, 0.16, &.{
        .{ low, 1, now.of(.{ 0.034, 0.045, 0.06 }) },
        .{ low * 1.71, 0.9, 0.03 },
        .{ low * 2.63, now.of(.{ 0.9, 0.6, 0.6 }), 0.02 },
    }, now.of(.{ 0.0007, 0.0014, 0.0022 }));
    const all = try matter.sum(gpa, &.{
        .{ out, 0, 0.8 },
        .{ try matter.weight(gpa, 150, 88, 0.1), 0, now.of(.{ 0.22, 0.45, 0.7 }) },
        .{ try grist.bite(gpa, seed + 5, now.of(.{ 1500, 900, 600 }), 0.018), 0, 0.4 },
    });
    matter.muffle(all, &.{.{ 0, now.of(.{ 3000, 1500, 900 }) }});
    const loose = try matter.pieces(
        gpa,
        seed,
        0.09,
        &.{ .{ 0, 0 }, .{ 0.012, 90 }, .{ 0.09, 20 } },
        1900,
        4200,
        0.014,
        &.{.{ 0, 1 }},
    );
    return grist.press(try matter.sum(gpa, &.{
        .{ all, 0, 0.9 },
        .{ loose, 0.01, now.of(.{ 0, 0.22, 0 }) },
        .{ try matter.rush(
            gpa,
            seed,
            0.12,
            &.{ .{ 0, 700 }, .{ 0.12, 260 } },
            0.7,
            &.{ .{ 0, 0 }, .{ 0.015, 1 }, .{ 0.12, 0 } },
        ), 0.004, now.of(.{ 0, 0, 0.4 }) },
    }), 1.6);
}

/// turf thrown up: clods, roots, grit; `much` seconds
pub fn turf(gpa: Gpa, now: Cue, seed: usize, much: f32) !Samples {
    const low = now.of(.{ 420, 300, 190 });
    return matter.sum(gpa, &.{
        .{ try matter.pieces(
            gpa,
            seed,
            much,
            &.{ .{ 0, 170 }, .{ much * 0.4, 60 }, .{ much, 12 } },
            low,
            low * 7,
            0.018,
            &.{ .{ 0, 1 }, .{ much * 0.35, 0.4 }, .{ much, 0.08 } },
        ), 0, 0.8 },
        .{ try matter.rush(
            gpa,
            seed + 9,
            much * 0.6,
            &.{ .{ 0, 1500 }, .{ much * 0.6, 500 } },
            0.6,
            &.{ .{ 0, 0.4 }, .{ 0.012, 1 }, .{ much * 0.25, 0.25 }, .{ much * 0.6, 0 } },
        ), 0, 0.35 },
    });
}

/// one hoof set down: a low short push, turf giving way under it, the claw's dry edge. `size` 0 the
/// lamb of level 1, 1 the old ram of level 3
pub fn hoof(gpa: Gpa, seed: usize, size: f32) !Samples {
    var rng = rng_of(seed);
    const off = 0.86 + 0.28 * signal.chance(&rng);
    const low = (232 - 96 * size) * off;
    return matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.1, &.{
            .{ low, 1, 0.035 + 0.03 * size },
            .{ low * 1.9, 0.9, 0.026 },
            .{ low * 3.3, 0.7, 0.018 },
            .{ low * 5.6, 0.5, 0.01 },
        }, 0.0012 + 0.0006 * size), 0, 0.8 },
        .{ try grist.bite(gpa, seed, (1700 - 650 * size) * off, 0.012 + 0.01 * size), 0, 0.55 },
        .{ try grist.struck(gpa, 0.03, &.{
            .{ (1900 - 800 * size) * off, 1, 0.01 },
            .{ (3100 - 1000 * size) * off, 0.6, 0.006 },
        }, 0.0004), 0.003, 0.34 },
    });
}

pub const Run = struct {
    count: usize,
    // how far and near they are over the time, 0 to 1
    near: Curve,
    // seconds a stride takes
    stride: f32 = 0.36,
    seed: usize = 0,
};

/// a gallop of `count` over `long` seconds: four beats a stride, close together, then all four in
/// the air: so one ram is told from a cart, and three from one; past three no more
/// single hooves are laid but the ground and the torn turf under them
pub fn gallop(gpa: Gpa, now: Cue, long: f32, how: Run) !Samples {
    const out = try signal.silence(gpa, long + 0.12);
    const size = now.of(.{ 0, 0.5, 1 });
    var rng = rng_of(how.seed);
    // the first is heard whole, two more beside it, dull; they keep its stride: hooves strewn over
    // it at will would be 40 a second, a buzz
    const heard = @min(how.count, 3);
    for (0..heard) |ram| {
        const first = ram == 0;
        var at = 0.02 + 0.055 * num(ram) * (0.6 + 0.8 * signal.chance(&rng));
        const big = size + 0.12 * (signal.chance(&rng) - 0.5);
        while (at < long - 0.05) : (at += how.stride * (0.985 + 0.03 * signal.chance(&rng))) {
            for (
                [_][2]f32{ .{ 0, 0.5 }, .{ 0.15, 0.65 }, .{ 0.36, 1 }, .{ 0.5, 0.4 } },
                0..,
            ) |beat, k| {
                if (!first and k % 2 == 1) continue;
                const then = at + how.stride * beat[0] + 0.01 * signal.chance(&rng);
                if (then > long - 0.02) break;
                const beside: f32 = if (first) 1 else 0.45;
                const loud = beside * beat[1] * (0.8 + 0.2 * signal.chance(&rng)) * Throat.at(
                    how.near,
                    then,
                );
                signal.add(out, try hoof(gpa, rng.next() >> 9, big), then, loud);
            }
        }
    }
    signal.level(out, 0.9);
    const crowd = num(how.count -| 3) / 8;
    // the rest of them: no hoof of its own, but it heaves with the stride
    const rest = try matter.sum(gpa, &.{
        .{ try coat(gpa, how.seed + 3, long, how.near, size), 0, 0.3 },
        .{ try ground(gpa, how.seed + 5, long, how.near), 0, 0.75 * crowd },
        .{ try turf(gpa, now, how.seed + 7, long * 0.8), long * 0.12, 0.2 + 0.2 * crowd },
    });
    const turns = long / how.stride;
    for (rest, 0..) |*sample, i| {
        const stride = signal.seconds_at(i) / how.stride;
        // where the third beat falls, the loudest; the pause after it is short of still
        const beat = @cos(std.math.pi * (stride - 0.41));
        const off = 1 + 0.12 * @sin(1.7 * stride + turns);
        sample.* *= off * (0.14 + 0.86 * beat * beat * beat * beat);
    }
    const all = try matter.sum(gpa, &.{ .{ out, 0, 0.9 }, .{ rest, 0, 0.4 + 0.35 * crowd } });
    // far is dull
    var one: signal.Filter = .{};
    for (all, 0..) |*sample, i| {
        const near = Throat.at(how.near, signal.seconds_at(i));
        sample.* = one.next(sample.*, 420 + 7000 * near * near, 0.7).low;
    }
    return grist.press(all, 1.25);
}

// wool rubbing on wool, soft
fn coat(gpa: Gpa, seed: usize, long: f32, near: Curve, size: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var rng = rng_of(seed);
    var skin: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const got = skin.next(signal.white(&rng), 1150 - 450 * size, 0.6);
        sample.* = got.band * Throat.at(near, signal.seconds_at(i));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.02, 0.04);
    return out;
}

// the ground under many: thick noise, its loudness wanders slowly, no beat in it to buzz
fn ground(gpa: Gpa, seed: usize, long: f32, near: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    var floor: signal.Filter = .{};
    var goal: f32 = 0.7;
    var loud: f32 = 0.5;
    for (out, 0..) |*sample, i| {
        const turns = signal.chance(&rng) < 9.0 / @as(f32, signal.rate);
        if (turns) goal = 0.45 + 0.55 * signal.chance(&rng);
        loud += (goal - loud) * 0.0006;
        const got = one.next(signal.white(&rng), 260, 0.7);
        const value = floor.next(got.low + 0.5 * got.band, 70, 0.7).high;
        sample.* = value * loud * Throat.at(near, signal.seconds_at(i));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.03, 0.06);
    return out;
}

/// breath out of a wet nose: two quick bursts, no voice in it
pub fn snort(gpa: Gpa, seed: usize, size: f32) !Samples {
    const hz = 1500 - 650 * size;
    return matter.sum(gpa, &.{
        .{ try matter.rush(
            gpa,
            seed,
            0.09,
            &.{ .{ 0, hz * 1.3 }, .{ 0.09, hz * 0.7 } },
            1.1,
            &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.05, 0.4 }, .{ 0.09, 0 } },
        ), 0, 0.6 },
        .{ try matter.rush(
            gpa,
            seed + 1,
            0.24,
            &.{ .{ 0, hz }, .{ 0.24, hz * 0.45 } },
            0.9,
            &.{ .{ 0, 0 }, .{ 0.02, 1 }, .{ 0.1, 0.35 }, .{ 0.24, 0 } },
        ), 0.11, 0.8 },
    });
}

/// horn slides off horn: they stand close
pub fn horns(gpa: Gpa, now: Cue, seed: usize) !Samples {
    const low = now.of(.{ 1240, 830, 540 }) * (1 + 0.07 * num(seed % 3));
    return matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.1, &.{
            .{ low, 1, 0.03 },
            .{ low * 1.67, 0.8, 0.022 },
            .{ low * 2.9, 0.6, 0.012 },
        }, 0.0004), 0, 0.8 },
        .{ try grist.tear(gpa, seed, 0.07, 9, &.{
            .{ low * 0.8, 1, 0.012 },
            .{ low * 2.2, 0.7, 0.008 },
        }), 0.012, 0.35 },
    });
}

/// horn on a body. 1 one hard small head, 2 the head and then the shoulder, 3 a heavy skull, and
/// what it meets gives way under it
pub fn butt(gpa: Gpa, now: Cue, seed: usize) !Samples {
    const size = now.of(.{ 0, 0.5, 1 });
    const horn = now.of(.{ 890, 520, 286 }) * (1 + 0.05 * num(seed % 4));
    const more = switch (now.level) {
        1 => try grist.bite(gpa, seed + 1, 5200, 0.005),
        2 => try dull(gpa, now, seed),
        else => try grist.tear(gpa, seed, 0.085, 9, &.{
            .{ 390, 1, 0.026 },
            .{ 1080, 0.9, 0.016 },
            .{ 2600, 0.5, 0.007 },
        }),
    };
    return grist.press(try matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.16, &.{
            .{ horn, 1, 0.04 + 0.05 * size },
            .{ horn * 1.83, 0.9, 0.034 },
            .{ horn * 3.1, 0.7, 0.018 },
            .{ horn * 5.3, 0.4, 0.008 },
        }, 0.0005), 0, 0.85 },
        .{ more, now.of(.{ 0, 0.048, 0.006 }), now.of(.{ 0.6, 0.7, 0.7 }) },
        .{ try grist.bite(gpa, seed, 2700 - 900 * size, 0.008), 0, 0.5 },
        .{
            try matter.weight(gpa, 165 - 25 * size, 90 - 18 * size, 0.08 + 0.08 * size),
            0,
            0.22 + 0.5 * size,
        },
        .{ try matter.rush(
            gpa,
            seed + 2,
            0.16,
            &.{ .{ 0, 900 }, .{ 0.16, 380 } },
            0.6,
            &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.16, 0 } },
        ), 0.006, 0.08 + 0.25 * size },
    }), 1.7);
}
