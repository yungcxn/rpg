//! Fallow's field: the reap's blade, stalks of three kinds, poison that squirts, turf, heels

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const grist = @import("../../form/wolf/grist.zig");

const Gpa = std.mem.Allocator;
const Curve = Throat.Curve;
const Samples = signal.Samples;

pub fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2246822519 +% 71);
}

/// another take each time the word comes, and one a level; `word`: its own
pub fn take(now: Cue, word: usize) usize {
    return now.before * 17 + now.number * 5 + now.level * 103 + word * 7;
}

// dry straw is small and crisp, a green reed a wet hollow stem, a dead purple stalk is wood
const stalks = [3][5]matter.Mode{
    .{
        .{ 1750, 1, 0.014 },
        .{ 2330, 0.7, 0.01 },
        .{ 3300, 0.9, 0.008 },
        .{ 4700, 0.5, 0.005 },
        .{ 640, 0.5, 0.014 },
    },
    .{
        .{ 610, 1, 0.022 },
        .{ 890, 0.9, 0.018 },
        .{ 1430, 0.8, 0.013 },
        .{ 2750, 0.4, 0.007 },
        .{ 3900, 0.2, 0.004 },
    },
    .{
        .{ 262, 1, 0.034 },
        .{ 415, 0.9, 0.028 },
        .{ 720, 0.9, 0.022 },
        .{ 1610, 0.6, 0.012 },
        .{ 2900, 0.3, 0.006 },
    },
};

const places = [_]f32{ 0.71, 0.86, 1, 1.21, 1.47 };

/// one stalk struck or snapped: `at` seconds, loudness, 0 to 4 how small it is
pub const Knock = struct { f32, f32, usize };

/// single stalks, each where it is told
pub fn knocks(gpa: Gpa, seed: usize, level: usize, seconds: f32, each: []const Knock) !Samples {
    var rng = rng_of(seed);
    var pushes: [places.len]Samples = undefined;
    for (&pushes) |*push| push.* = try signal.silence(gpa, seconds);
    for (each) |one| push_in(pushes[one[2]], &rng, one[0], one[1]);
    return ring(gpa, &pushes, level);
}

/// a whole row of stalks: how many a second, how loud, at uneven gaps
pub fn row(
    gpa: Gpa,
    seed: usize,
    level: usize,
    seconds: f32,
    each_second: Curve,
    vol: Curve,
) !Samples {
    var rng = rng_of(seed);
    var pushes: [places.len]Samples = undefined;
    for (&pushes) |*push| push.* = try signal.silence(gpa, seconds + 0.08);
    var now: f32 = 0.002;
    var place: usize = seed % places.len;
    while (now < seconds) {
        const loud = Throat.at(vol, now) * (0.2 + 0.8 * signal.chance(&rng) * signal.chance(&rng));
        push_in(pushes[place], &rng, now, loud);
        place = (place + 1 + @as(usize, @intFromFloat(signal.chance(&rng) * 3.99))) % places.len;
        now += signal.wait(&rng, @max(Throat.at(each_second, now), 1));
    }
    return ring(gpa, &pushes, level);
}

fn push_in(push: Samples, rng: *Rng, at: f32, loud: f32) void {
    const start = @min(signal.samples_in(at), push.len);
    const fall = 0.0015 + 0.003 * signal.chance(rng);
    for (push[start..@min(start + 160, push.len)], 0..) |*sample, i| {
        const local = signal.seconds_at(i);
        const in = @min(local / 0.0004, 1);
        const grain = 0.5 + 0.5 * signal.white(rng);
        sample.* += grain * loud * in * in * signal.decay(local, fall * 2);
    }
}

fn ring(gpa: Gpa, pushes: []const Samples, level: usize) !Samples {
    const out = try signal.silence(gpa, signal.seconds_at(pushes[0].len));
    const dry: f32 = ([3]f32{ 0.5, 0.25, 0.22 })[level - 1];
    for (pushes, places) |push, small| {
        for (stalks[level - 1]) |mode| {
            var one: signal.Mode = .{};
            for (out, push) |*sample, value| {
                sample.* += mode[1] * one.next(value, mode[0] * small, mode[2]);
            }
        }
        for (out, push) |*sample, value| sample.* += value * dry;
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.0005, 0.02);
    return out;
}

/// the loved reap: coarse noise up through the stalks and down again, its top at `top` seconds
pub fn reap(gpa: Gpa, seed: usize, top: f32, long: f32, pitch: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var rng = rng_of(seed);
    var held: f32 = 0;
    var left: f32 = 0;
    var soft: signal.Filter = .{};
    var thick: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hz = pitch * Throat.at(&.{ .{ 0, 700 }, .{ top, 2600 }, .{ long, 650 } }, now);
        left -= 1;
        if (left <= 0) {
            held = signal.white(&rng);
            left += signal.rate / (hz * 2);
        }
        thick += (signal.white(&rng) - thick) * 0.003;
        const loud = Throat.at(
            &.{
                .{ 0, 0 },
                .{ top * 0.5, 0.22 },
                .{ top, 1 },
                .{ (top + long) / 2, 0.35 },
                .{ long, 0 },
            },
            now,
        );
        sample.* = soft.next(held, hz * 1.5, 0.7).low * loud * (1 + 8 * thick);
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.012);
    return out;
}

/// poison under pressure: two to four spurts, then its drops land, wide and uneven; `size` 0 to 1
pub fn squirt(gpa: Gpa, seed: usize, size: f32) !Samples {
    const seconds = 0.2 + 0.4 * size;
    const out = try signal.silence(gpa, seconds + 0.06);
    var rng = rng_of(seed);
    var from: f32 = 0;
    const spurts: usize = 1 + @as(usize, @intFromFloat(size * 3));
    for (0..spurts) |k| {
        const long = (0.035 + 0.05 * size) * (0.7 + 0.6 * signal.chance(&rng));
        const high = (2700 - 1200 * size) * (0.8 + 0.4 * signal.chance(&rng));
        const jet = try matter.rush(
            gpa,
            seed + k * 31,
            long,
            &.{ .{ 0, high * 0.45 }, .{ long * 0.3, high }, .{ long, high * 0.6 } },
            1.3,
            &.{ .{ 0, 0 }, .{ long * 0.12, 1 }, .{ long * 0.5, 0.5 }, .{ long, 0 } },
        );
        signal.add(out, jet, from, 0.62 - 0.12 * num(k));
        from += long * (0.8 + 0.7 * signal.chance(&rng));
    }
    const drops: usize = 3 + @as(usize, @intFromFloat(size * 11));
    for (0..drops) |k| {
        const share = (num(k) + signal.chance(&rng)) / num(drops);
        const at = 0.03 + (seconds - 0.05) * share * (0.4 + 0.6 * share);
        const loud = (0.5 - 0.3 * share) * (0.4 + 0.6 * signal.chance(&rng));
        drop(out, &rng, at, loud, 1 - 0.45 * size);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0005, 0.02);
    return out;
}

// a drop lands: a splat and the bubble it shuts in, gone in 20 ms, too short to be a note
fn drop(out: Samples, rng: *Rng, at: f32, loud: f32, small: f32) void {
    const start = @min(signal.samples_in(at), out.len);
    const hz = small * (420 + 900 * signal.chance(rng));
    var phase: f32 = 0;
    var wet: signal.Filter = .{};
    for (out[start..@min(start + 900, out.len)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const in = @min(now / 0.0015, 1);
        const tone = signal.sine(signal.turn(&phase, hz * (1 + 9 * now)));
        const bubble = tone * signal.decay(now, 0.028);
        const splat = wet.next(signal.white(rng), hz * 2.6, 0.9).band * signal.decay(now, 0.016);
        sample.* += loud * in * (0.2 * bubble + 1.3 * splat);
    }
}

/// something heavy on turf, `heavy` 0 to 1: three uneven modes and the grass it presses
pub fn turf(gpa: Gpa, seed: usize, heavy: f32) !Samples {
    var rng = rng_of(seed);
    const low = (152 - 62 * heavy) * (0.94 + 0.12 * signal.chance(&rng));
    const long = 0.08 + 0.12 * heavy;
    const push = try grist.struck(
        gpa,
        long * 1.5,
        &.{
            .{ low, 1, long },
            .{ low * 1.67, 0.8, long * 0.7 },
            .{ low * 3.1, 0.5, long * 0.4 },
        },
        0.0035,
    );
    const grass = try matter.rush(
        gpa,
        seed,
        0.07 + 0.09 * heavy,
        &.{ .{ 0, 1300 }, .{ 0.07, 520 } },
        0.5,
        &.{ .{ 0, 1 }, .{ 0.025, 0.5 }, .{ 0.07 + 0.09 * heavy, 0 } },
    );
    return matter.sum(gpa, &.{ .{ push, 0, 0.85 }, .{ grass, 0, 0.5 } });
}

/// what is dragged over the ground: it sticks and gives at uneven gaps, never under 55 ms
pub fn scrape(gpa: Gpa, seed: usize, seconds: f32, hz: f32, vol: Curve) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    var low: signal.Filter = .{};
    var high: signal.Filter = .{};
    var dull: signal.Filter = .{};
    var next: f32 = 0;
    var since: f32 = 0;
    var strong: f32 = 0.7;
    var long: f32 = 0.1;
    var loud: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now >= next) {
            since = now;
            strong = 0.3 + 0.7 * signal.chance(&rng);
            long = 0.06 + 0.1 * signal.chance(&rng);
            next = now + long;
        }
        const goal = strong * (1 - 0.93 * @sqrt((now - since) / long));
        loud += (goal - loud) * 0.009;
        const thick: f32 = if (signal.chance(&rng) < 0.04) 3.5 else 0.3;
        const grain = thick * signal.white(&rng);
        const body = low.next(grain, hz * (0.85 + 0.3 * strong), 1).band;
        const grit = high.next(grain, hz * 4.1, 0.8).band;
        sample.* = (body + 0.4 * dull.next(grit, 2600, 0.7).low) * loud * Throat.at(vol, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.006, 0.02);
    return out;
}
