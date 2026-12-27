//! the old bridge as matter: a rusted girder, a lattice truss, a slab of road; parts, no blow

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");

pub const Gpa = std.mem.Allocator;
pub const Curve = Throat.Curve;
const Mode = matter.Mode;
const Samples = signal.Samples;

pub fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 1117);
}

fn at_curve(curve: Curve, now: f32) f32 {
    return Throat.at(curve, now);
}

/// how the free iron rings: a rusted bar is few and dead, a lattice many members, a torn road only
/// its bent rail; no two stand in a chord
pub const rings = [3][]const Mode{
    &.{
        .{ 151, 0.45, 0.87 },  .{ 241, 0.55, 0.81 }, .{ 338, 0.6, 0.78 },   .{ 452, 0.7, 0.8 },
        .{ 571, 0.8, 0.75 },   .{ 713, 0.8, 0.75 },  .{ 858, 0.85, 0.72 },  .{ 1019, 0.7, 0.67 },
        .{ 1187, 0.85, 0.65 }, .{ 1420, 0.7, 0.52 }, .{ 1570, 0.8, 0.52 },  .{ 2140, 0.8, 0.41 },
        .{ 2950, 0.7, 0.29 },  .{ 3870, 0.55, 0.2 }, .{ 5010, 0.35, 0.13 },
    },
    &.{
        .{ 208, 0.35, 1.0 },   .{ 291, 0.5, 1.05 },  .{ 397, 0.6, 0.95 }, .{ 471, 0.6, 1.1 },
        .{ 618, 0.7, 0.95 },   .{ 742, 0.75, 1.05 }, .{ 905, 0.7, 0.85 }, .{ 1130, 0.8, 0.9 },
        .{ 1390, 0.75, 0.75 }, .{ 1685, 0.75, 0.8 }, .{ 2080, 0.7, 0.6 }, .{ 2610, 0.65, 0.5 },
        .{ 3220, 0.55, 0.4 },  .{ 4050, 0.45, 0.3 }, .{ 5230, 0.3, 0.2 },
    },
    &.{
        .{ 118, 0.4, 0.7 },  .{ 187, 0.6, 0.66 },  .{ 262, 0.6, 0.62 },  .{ 331, 0.6, 0.6 },
        .{ 397, 0.6, 0.6 },  .{ 546, 0.75, 0.6 },  .{ 755, 0.85, 0.5 },  .{ 1010, 0.8, 0.4 },
        .{ 1240, 0.6, 0.3 }, .{ 1490, 0.6, 0.28 }, .{ 2260, 0.5, 0.18 }, .{ 3310, 0.35, 0.1 },
    },
};

/// what the blow itself says, before anything rings: a dead clunk, rods against rods, concrete
pub const bodies = [3][]const Mode{
    &.{
        .{ 176, 1, 0.13 },
        .{ 338, 1, 0.1 },
        .{ 571, 0.8, 0.07 },
        .{ 1187, 0.5, 0.035 },
        .{ 2140, 0.3, 0.018 },
    },
    &.{
        .{ 142, 0.8, 0.1 },
        .{ 291, 0.8, 0.11 },
        .{ 618, 0.9, 0.1 },
        .{ 905, 0.8, 0.08 },
        .{ 1390, 0.7, 0.06 },
        .{ 2610, 0.4, 0.03 },
    },
    &.{
        .{ 97, 1, 0.15 },
        .{ 163, 1, 0.12 },
        .{ 246, 0.9, 0.09 },
        .{ 415, 0.7, 0.06 },
        .{ 730, 0.6, 0.04 },
        .{ 1320, 0.4, 0.022 },
        .{ 2300, 0.25, 0.014 },
    },
};

pub const Knock = struct { at: f32, loud: f32, dull: f32 = 0.0007 };

/// a row of knocks as a push, to go through modes
pub fn pushes(gpa: Gpa, seed: usize, seconds: f32, knocks: []const Knock) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    for (knocks) |one| {
        const start = signal.samples_in(@max(one.at, 0));
        const long = signal.samples_in(one.dull);
        for (0..long) |i| {
            if (start + i >= out.len) break;
            const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(long));
            const push = @sin(std.math.pi * share) * (0.75 + 0.25 * signal.white(&rng));
            out[start + i] += push * one.loud;
        }
    }
    return out;
}

/// modes driven by any push. `bend` semitones all of them move over the time, `skew` picks another
/// weighting of the same iron: another take
pub fn driven(gpa: Gpa, push: Samples, modes: []const Mode, skew: usize, bend: ?Curve) !Samples {
    const out = try signal.silence(gpa, signal.seconds_at(push.len));
    var rng = rng_of(skew *% 31 + 5);
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        const loud = mode[1] * (0.55 + 0.8 * signal.chance(&rng)) * @max(@sqrt(mode[0] / 500), 0.6);
        const hz = mode[0] * (1 + 0.012 * signal.white(&rng));
        var now_hz = hz;
        for (out, push, 0..) |*sample, force, i| {
            if (bend) |curve| {
                if (i % 32 == 0) now_hz = hz * std.math.pow(
                    f32,
                    2,
                    at_curve(curve, signal.seconds_at(i)) / 12,
                );
            }
            sample.* += loud * ring.next(force, now_hz, mode[2]);
        }
    }
    return out;
}

/// it comes late: pressed into the ground it is still, then it swings free
pub fn late(samples: Samples, seconds: f32) Samples {
    for (samples, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / seconds;
        sample.* *= 1 - @exp(-share * share);
    }
    signal.level(samples, 0.9);
    signal.ends(samples, 0.002, 0.06);
    return samples;
}

/// tons on the ground: two low bodies side by side that hardly sink, earth packed under them
pub fn mass(gpa: Gpa, seed: usize, hz: f32, long: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var rng = rng_of(seed);
    var low: f32 = 0;
    var other: f32 = 0;
    var dull: signal.Filter = .{};
    var duller: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const sunk = 1 + 0.28 * @exp(-now / 0.016);
        const one = signal.sine(signal.turn(&low, hz * sunk)) * signal.decay(now, long);
        const over = signal.sine(signal.turn(&other, hz * 1.71 * sunk));
        const two = over * signal.decay(now, long * 0.6);
        const ground = duller.next(dull.next(signal.white(&rng), 420, 0.7).low, 300, 0.7).low;
        const packed_ = ground * signal.decay(now, long * 0.55) * 3.2;
        sample.* = std.math.tanh(1.5 * (one + 0.55 * two + packed_));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0025, 0.02);
    return out;
}

/// noise under a lid: earth that is pressed, a gust along the grass
pub fn earth(gpa: Gpa, seed: usize, seconds: f32, lid: Curve, vol: Curve) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var floor: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hz = at_curve(lid, now);
        const value = two.next(one.next(signal.white(&rng), hz, 0.8).low, hz, 0.8).low;
        sample.* = floor.next(value, 70, 0.7).high * at_curve(vol, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.003, 0.015);
    return out;
}

/// many small bodies, as matter.pieces, but each a soft knock that rings: none a bare click
pub fn crumbs(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    each_second: Curve,
    low: f32,
    high: f32,
    ring: f32,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed + 11);
    const body = @max(ring, 0.014);
    var now: f32 = signal.wait(&rng, @max(at_curve(each_second, 0), 1));
    while (now < seconds - 0.012) {
        defer now += signal.wait(&rng, @max(at_curve(each_second, now), 1));
        const small = signal.chance(&rng);
        const hz = low * std.math.pow(f32, high / low, small);
        const loud = at_curve(vol, now) * (1.1 - 0.7 * small) * (0.55 + 0.45 * signal.chance(&rng));
        const ratio = 1.5 + 0.9 * signal.chance(&rng);
        const push_for = std.math.clamp(0.5 / hz, 0.0006, 0.002);
        const push_long: usize = @intFromFloat(push_for * signal.rate);
        var one: signal.Mode = .{};
        var two: signal.Mode = .{};
        const start = signal.samples_in(now);
        const long = signal.samples_in(body * 1.6);
        for (out[start..@min(start + long, out.len)], 0..) |*sample, i| {
            const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(push_long));
            const force = @sin(std.math.pi * share) * (0.6 + 0.4 * signal.white(&rng)) * 1.6;
            const push = if (share < 1) force / @as(f32, @floatFromInt(push_long)) else 0;
            const second = two.next(push, hz * ratio, body * 0.7);
            sample.* += loud * (one.next(push, hz, body) + 0.6 * second);
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.012);
    return out;
}

/// fibres part, as grist.tear, each with a front of a millisecond and a body behind it
pub fn rips(gpa: Gpa, seed: usize, seconds: f32, count: usize, modes: []const Mode) !Samples {
    const out = try signal.silence(gpa, seconds + 0.14);
    var rng = rng_of(seed + 13);
    const push = try signal.silence(gpa, seconds + 0.14);
    for (0..count) |k| {
        const share = num(k + 1) / num(count);
        const place = std.math.clamp(@sqrt(share) + (signal.chance(&rng) - 0.5) * 0.12, 0, 1);
        const start = signal.samples_in(place * seconds);
        const loud = 0.25 + 0.75 * share * share * (0.4 + 0.6 * signal.chance(&rng));
        for (push[start..@min(start + 320, push.len)], 0..) |*force, i| {
            const now = signal.seconds_at(i);
            force.* += signal.white(&rng) * loud * @min(now / 0.001, 1) * signal.decay(now, 0.009);
        }
    }
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, push) |*sample, force| sample.* += mode[1] * ring.next(
            force,
            mode[0],
            @max(mode[2], 0.02),
        );
    }
    for (out, push) |*sample, force| sample.* += force * 0.35;
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.012);
    return out;
}

/// what lies between iron and ground is ground to dust: hard short grains, thick at first
pub fn gravel(gpa: Gpa, seed: usize, seconds: f32, low: f32, high: f32) !Samples {
    const crush = try crumbs(
        gpa,
        seed,
        seconds,
        &.{ .{ 0, 900 }, .{ 0.03, 420 }, .{ seconds, 30 } },
        low,
        high,
        0.007,
        &.{ .{ 0, 0.7 }, .{ 0.012, 1 }, .{ seconds * 0.4, 0.3 }, .{ seconds, 0.05 } },
    );
    signal.ends(crush, 0.001, 0.02);
    return crush;
}

/// old joints give way one after another: `parts` of them, each slips on its own, a short run that
/// quickens and stops; `rate` slips a second; never one tone, never one pace
pub fn groan(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    parts: usize,
    rate: Curve,
    modes: []const Mode,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    for (0..parts) |part| {
        const push = try signal.silence(gpa, seconds);
        const own = 0.6 + 1.0 * signal.chance(&rng);
        var now = 0.22 * signal.chance(&rng) * @min(seconds, 1);
        while (now < seconds - 0.02) {
            const run = 0.05 + 0.15 * signal.chance(&rng);
            const loud = 0.35 + 0.65 * signal.chance(&rng);
            const from = now;
            while (now < @min(from + run, seconds - 0.01)) {
                const share = (now - from) / run;
                const swell = @sin(std.math.pi * @min(share * 0.9 + 0.1, 1));
                const start = signal.samples_in(now);
                for (push[start..@min(start + 40, push.len)], 0..) |*force, i| {
                    const shape = @sin(std.math.pi * @as(f32, @floatFromInt(i)) / 40);
                    const rough = 0.8 + 0.4 * signal.white(&rng);
                    force.* += shape * swell * loud * at_curve(vol, now) * rough;
                }
                const slips = at_curve(rate, now) * own * (0.8 + 0.6 * share);
                now += (1 + 0.35 * signal.white(&rng)) / slips;
            }
            now += 0.04 + 0.16 * signal.chance(&rng);
        }
        for (0..4) |k| {
            const mode = modes[(part * 3 + k * 2 + 1) % modes.len];
            var ring: signal.Mode = .{};
            const hz = mode[0] * (0.94 + 0.12 * signal.chance(&rng));
            for (out, push) |*sample, force| {
                sample.* += mode[1] * ring.next(force, hz, @min(mode[2], 0.16));
            }
        }
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.025);
    return out;
}

/// the ticks of a creak: they crowd as `rate` a second climbs, each through another piece of the
/// modes, tighter the later
pub fn creak(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    rate: Curve,
    modes: []const Mode,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds + 0.05);
    var rng = rng_of(seed);
    var now: f32 = 0.004;
    var count: usize = 0;
    while (now < seconds) : (count += 1) {
        const tight = std.math.pow(f32, 2, 0.35 * now / seconds);
        const loud = at_curve(vol, now) * (0.45 + 0.55 * signal.chance(&rng));
        const start = signal.samples_in(now);
        var picks: [3]signal.Mode = @splat(.{});
        var which: [3]Mode = undefined;
        for (&which, 0..) |*one, k| one.* = modes[(rng.next() % 5 + k * 2) % modes.len];
        const long = signal.samples_in(0.07);
        for (out[start..@min(start + long, out.len)], 0..) |*sample, i| {
            const swell = @sin(std.math.pi * @as(f32, @floatFromInt(i)) / 36);
            const push = if (i < 36) swell * (0.7 + 0.3 * signal.white(&rng)) else 0;
            for (&picks, which) |*ring, mode| {
                sample.* += loud * mode[1] * 0.4 * ring.next(push, mode[0] * tight, mode[2]);
            }
        }
        now += (1 + 0.45 * signal.white(&rng)) / at_curve(rate, now);
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.003, 0.02);
    return out;
}

/// what comes off it: flakes of rust, bolts and wet earth, crumbs of concrete
pub fn sheds(gpa: Gpa, now: Cue, seconds: f32, thick: f32) !Samples {
    const low = now.of(.{ 1700, 520, 380 });
    const high = now.of(.{ 4200, 2600, 1900 });
    return crumbs(
        gpa,
        now.before * 13 + now.level,
        seconds,
        &.{ .{ 0, 70 * thick }, .{ seconds * 0.5, 26 * thick }, .{ seconds, 5 } },
        low,
        high,
        now.of(.{ 0.012, 0.03, 0.016 }),
        &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ seconds, 0.12 } },
    );
}

/// a gust: noise under a lid and the same through a narrow gap, loudest at `top`, shut off by `end`
pub fn gust(gpa: Gpa, seed: usize, top: f32, end: f32, low: f32, high: f32, thin: f32) !Samples {
    const under = try earth(
        gpa,
        seed,
        end,
        &.{ .{ 0, low }, .{ top, low * 3.2 }, .{ end, low * 1.4 } },
        &.{ .{ 0, 0 }, .{ top * 0.55, 0.22 }, .{ top, 1 }, .{ end, 0 } },
    );
    const through = try matter.rush(
        gpa,
        seed + 1,
        end,
        &.{ .{ 0, high * 0.45 }, .{ top, high }, .{ end, high * 0.4 } },
        1,
        &.{ .{ 0, 0 }, .{ top * 0.6, 0.25 }, .{ top, 1 }, .{ end, 0 } },
    );
    return matter.sum(gpa, &.{ .{ under, 0, 1 }, .{ through, 0, thin } });
}

/// iron that is stopped by a hand, a shoulder or the ground: its body only, nothing over `lid` hz
pub fn dead(gpa: Gpa, now: Cue, seed: usize, knocks: []const Knock, lid: f32) !Samples {
    const push = try pushes(gpa, seed, 0.24, knocks);
    const out = try driven(gpa, push, bodies[now.level - 1], seed + now.before, null);
    matter.muffle(out, &.{.{ 0, lid }});
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.05);
    return out;
}
