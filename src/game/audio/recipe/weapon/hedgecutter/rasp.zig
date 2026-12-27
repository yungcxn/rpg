//! what a hedger's blade works on: wood that strains, wire, grit on steel, leaves, turf

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const Rng = @import("engine:Rng.zig");

const Gpa = Track.Gpa;
const Curve = Throat.Curve;
const Mode = matter.Mode;
const Samples = signal.Samples;

pub fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2246822519 +% 31);
}

/// another take each time the word comes, and one a level
pub fn take(now: Cue) usize {
    return now.before * 13 + now.number * 5 + now.level * 101 + 7;
}

/// `hz` moved a little: no two blows on one note
pub fn off(seed: usize, hz: f32, share: f32) f32 {
    var rng = rng_of(seed);
    _ = rng.next();
    return hz * (1 + share * (2 * signal.chance(&rng) - 1));
}

/// the pushes through every mode, `dry` of them as they are
pub fn rung(gpa: Gpa, pushes: Samples, modes: []const Mode, dry: f32) !Samples {
    const out = try gpa.alloc(f32, pushes.len);
    for (out, pushes) |*sample, push| sample.* = push * dry;
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, pushes) |*sample, push| {
            sample.* += mode[1] * ring.next(push, mode[0], mode[2]);
        }
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.0005, 0.02);
    return out;
}

/// what grows around throws a crack back within a few ms: none stands alone, as a click does
pub fn scatter(samples: Samples) Samples {
    const back = [_]struct { f32, f32 }{ .{ 0.0011, 0.5 }, .{ 0.0024, 0.28 } };
    for (back) |leaf| {
        const late = signal.samples_in(leaf[0]);
        for (late..samples.len) |i| samples[i] += leaf[1] * samples[i - late];
    }
    signal.level(samples, 0.9);
    return samples;
}

/// wood under load: single ticks at uneven gaps, `each_second` how they crowd; they come from
/// three places of the stem, so no two neighbours sound alike
pub fn strain(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    each_second: Curve,
    modes: []const Mode,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds + 0.06);
    var rng = rng_of(seed);
    const places = [_]f32{ 0.79, 1, 1.31 };
    var pushes: [places.len]Samples = undefined;
    for (&pushes) |*push| push.* = try signal.silence(gpa, seconds + 0.06);
    var now: f32 = 0.004;
    var place: usize = 0;
    while (now < seconds) {
        const start = signal.samples_in(now);
        const fall = 0.0012 + 0.003 * signal.chance(&rng);
        const loud = Throat.at(vol, now) * (0.25 + 0.75 * signal.chance(&rng));
        for (pushes[place][start..@min(start + 130, out.len)], 0..) |*push, i| {
            const local = signal.seconds_at(i);
            // a tick, no click: it needs half a millisecond to its top
            const in = @min(local / 0.0005, 1);
            push.* += (0.6 + 0.4 * signal.white(&rng)) * loud * in * in * signal.decay(local, fall);
        }
        place = (place + 1 + @as(usize, @intFromFloat(signal.chance(&rng) * 1.99))) % places.len;
        const gap = 1 / @max(Throat.at(each_second, now), 1);
        now += gap * (0.35 + 1.3 * signal.chance(&rng));
    }
    for (pushes, places) |push, high| {
        for (modes) |mode| {
            // many low ticks in a row are a buzz, no wood
            if (mode[0] * high < 230) continue;
            var ring: signal.Mode = .{};
            for (out, push) |*sample, value| {
                sample.* += mode[1] * ring.next(value, mode[0] * high, mode[2]);
            }
        }
        for (out, push) |*sample, value| sample.* += value * 0.2;
    }
    _ = scatter(out);
    signal.ends(out, 0.0005, 0.02);
    return out;
}

/// a stone or a rod drawn along: coarse grains in a band that moves
pub fn grit(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    hz: Curve,
    each_second: f32,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var slow: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const grain: f32 = if (signal.chance(&rng) < each_second / signal.rate)
            4 * signal.white(&rng)
        else
            0;
        slow += (signal.white(&rng) - slow) * 0.004;
        const band = Throat.at(hz, now);
        const got = one.next(grain + 0.22 * signal.white(&rng), band, 1.1);
        const soft = two.next(got.band + 0.3 * got.high, band * 1.9, 0.7).low;
        sample.* = soft * Throat.at(vol, now) * (1 + 9 * slow);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.008);
    return out;
}

/// a taut wire let go: partials that spread as in a stiff thing, the high ones gone first
pub fn wire(gpa: Gpa, seconds: f32, hz: f32, stiff: f32, partials: usize, dull: f32) !Samples {
    const out = try signal.silence(gpa, seconds);
    for (1..partials + 1) |k| {
        const n = num(k);
        const at = hz * n * @sqrt(1 + stiff * n * n);
        if (at > 11000) break;
        const loud = @abs(@sin(n * 0.73)) / std.math.pow(f32, n, dull);
        const long = seconds * 1.1 / (1 + 0.16 * n);
        var phase: f32 = 0.13 * n;
        for (out, 0..) |*sample, i| {
            const fades = signal.decay(signal.seconds_at(i), long);
            sample.* += loud * signal.sine(signal.turn(&phase, at)) * fades;
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0008, 0.02);
    return out;
}

/// air a thing pushes: `body` its low half, `edge` its high one; the peak at `top` seconds
pub fn air(gpa: Gpa, seed: usize, top: f32, long: f32, body: f32, edge: f32, q: f32) !Samples {
    return matter.rush(
        gpa,
        seed,
        long,
        &.{ .{ 0, body }, .{ top, edge }, .{ long, body * 1.2 } },
        q,
        &.{
            .{ 0, 0 },
            .{ top * 0.55, 0.2 },
            .{ top, 1 },
            .{ top + (long - top) * 0.4, 0.3 },
            .{ long, 0 },
        },
    );
}

/// what is light comes down: leaves, flakes, clods, thinning out
pub fn patter(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    thick: f32,
    low: f32,
    high: f32,
    ring: f32,
) !Samples {
    return scatter(try matter.pieces(
        gpa,
        seed,
        seconds,
        &.{ .{ 0, thick }, .{ seconds * 0.4, thick * 0.55 }, .{ seconds, thick * 0.12 } },
        low,
        high,
        ring,
        &.{ .{ 0, 0.7 }, .{ seconds * 0.15, 1 }, .{ seconds, 0.25 } },
    ));
}

/// a body or a clod on turf: soft, low, no kick drum: three uneven modes and the grass under it
pub fn turf(gpa: Gpa, seed: usize, heavy: f32) !Samples {
    const low = off(seed, 128 - 52 * heavy, 0.07);
    const long = 0.09 + 0.12 * heavy;
    const push = try grist.struck(
        gpa,
        long * 1.6,
        &.{
            .{ low, 1, long },
            .{ low * 1.63, 0.7, long * 0.7 },
            .{ low * 2.9, 0.45, long * 0.35 },
        },
        0.003 + 0.003 * heavy,
    );
    const grass = try matter.rush(
        gpa,
        seed,
        0.05 + 0.07 * heavy,
        &.{ .{ 0, 900 }, .{ 0.05, 420 } },
        0.6,
        &.{ .{ 0, 1 }, .{ 0.02 + 0.02 * heavy, 0.5 }, .{ 0.05 + 0.07 * heavy, 0 } },
    );
    return matter.sum(gpa, &.{ .{ push, 0, 0.9 }, .{ grass, 0, 0.4 } });
}
