//! the Moon Sword as matter: the air it cuts, its cold chime, basalt on a body, a night round it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;

pub fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 41);
}

/// another take each time a word comes again
pub fn take(now: Cue) usize {
    return 7 * now.before + now.level + 31 * now.number;
}

/// a broad stone drawn through the air: noise in steps, `low` hz to `top` at `peak` seconds, then
/// gone within `gone`. `edge`: the thin cold line of its rim over it
pub const Air = struct {
    peak: f32,
    gone: f32,
    low: f32,
    top: f32,
    edge: f32 = 0,
    steep: f32 = 2.4,
};

pub fn air(gpa: Gpa, seed: usize, way: Air) !Samples {
    const out = try signal.silence(gpa, way.peak + way.gone);
    var rng = rng_of(seed);
    var phase: f32 = 1;
    var step: f32 = 0;
    var body: signal.Filter = .{};
    var rim: signal.Filter = .{};
    var floor: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const up = @min(now / way.peak, 1);
        const down = std.math.clamp((now - way.peak) / way.gone, 0, 1);
        const open = if (now < way.peak) up * up else (1 - down) * (1 - down);
        const hz = way.low + (way.top - way.low) * open;
        phase += hz * 2.6 / signal.rate;
        if (phase >= 1) {
            phase -= 1;
            step = signal.white(&rng);
        }
        const broad = body.next(step, hz, 0.75);
        const thin = rim.next(signal.white(&rng), 2300 + hz * 1.5, 2.2).band;
        const vol = if (now < way.peak) std.math.pow(
            f32,
            up,
            way.steep,
        ) else @exp(-4.2 * down) * (1 - down);
        sample.* = floor.next(broad.band + 0.55 * broad.low + way.edge * thin, 110, 0.7).high * vol;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.012);
    return out;
}

/// the chime of its lit edge: today's thin pulse at `hz` with a second one beside it, each partial
/// dying by itself; `glass` how much of a struck thing's own partials is in it
pub fn chime(gpa: Gpa, seconds: f32, hz: f32, glass: f32) !Samples {
    const out = try signal.silence(gpa, seconds);
    for (1..8) |k| {
        const n = num(k);
        const loud = @sin(std.math.pi * n * 0.125) / n;
        const long = seconds * 1.25 / std.math.pow(f32, n, 0.7);
        for ([_]f32{ 1, 1.007 }) |beside| partial(out, hz * n * beside, loud * 0.5, long);
    }
    partial(out, hz * 2.756, glass * 0.4, seconds * 0.5);
    partial(out, hz * 5.404, glass * 0.25, seconds * 0.2);
    signal.level(out, 0.9);
    signal.ends(out, 0.0015, 0.02);
    return out;
}

fn partial(out: Samples, hz: f32, loud: f32, long: f32) void {
    if (hz > 13000) return;
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const sway = 1 + 0.004 * @sin(std.math.tau * 6 * now);
        sample.* += signal.sine(signal.turn(&phase, hz * sway)) * loud * signal.decay(now, long);
    }
}

/// basalt on a body: the crack, the stone's own dull modes, its weight
pub const Knock = struct { low: f32, weight: f32, crack: f32, long: f32 = 0.16 };

pub fn knock(gpa: Gpa, seed: usize, how: Knock) !Samples {
    const l = how.low * (1 + 0.03 * num(seed % 3));
    const stone = try grist.struck(gpa, how.long * 1.3 + 0.1, &.{
        .{ l, 1, how.long * 1.3 },
        .{ l * 1.83, 1, how.long * 1.1 },
        .{ l * 2.94, 1, how.long * 0.8 },
        .{ l * 5.17, 0.9, how.long * 0.4 },
        .{ l * 8.3, 0.7, how.long * 0.2 },
    }, 0.0004);
    return grist.press(try matter.sum(gpa, &.{
        .{ stone, 0, 1 },
        .{ try matter.weight(gpa, 160, 82, 0.17 + how.long * 0.7), 0, how.weight * 0.9 },
        .{ try grist.bite(gpa, seed + 3, 3200, 0.016), 0, how.crack },
        .{ try grit(gpa, seed, 0.16, 300, 30, 900, 3800), 0.008, how.crack * 0.6 },
    }), 1.7);
}

/// dust, sand, chips: dry grains, `first` a second thinning to `last`, sizes `low` to `high` hz
fn grit(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    first: f32,
    last: f32,
    low: f32,
    high: f32,
) !Samples {
    return matter.pieces(
        gpa,
        seed,
        seconds,
        &.{ .{ 0, first }, .{ seconds, last } },
        low,
        high,
        0.005,
        &.{ .{ 0, 1 }, .{ seconds * 0.5, 0.45 }, .{ seconds, 0.06 } },
    );
}

/// cold mist runs down: air without grain, `seconds` long, loudest at `peak`
pub fn mist(gpa: Gpa, seed: usize, seconds: f32, peak: f32, hz: f32) !Samples {
    return matter.rush(
        gpa,
        seed,
        seconds,
        &.{ .{ 0, hz * 1.7 }, .{ peak, hz * 1.25 }, .{ seconds, hz * 0.6 } },
        0.6,
        &.{ .{ 0, 0 }, .{ peak, 1 }, .{ peak + (seconds - peak) * 0.4, 0.4 }, .{ seconds, 0 } },
    );
}

/// the night round it: the blow as it is, then what comes back from `size` metres, `wet` of it
pub fn hall(gpa: Gpa, samples: Samples, size: f32, wet: f32) !Samples {
    const all = try matter.hollow(gpa, samples, size, 0.5, size * 0.07);
    for (samples, all[0..samples.len]) |dry, *sample| sample.* -= dry;
    for (all) |*sample| sample.* *= wet / 0.4;
    signal.add(all, samples, 0, 1);
    signal.level(all, 0.9);
    return all;
}

/// the whole word as loud as `lu` over the 0.4 s it is loudest in, whichever stones a take got;
/// heard as the meter hears: less low, more high
pub fn weigh(track: *Track, lu: f32) !void {
    try throw_back(track);
    var low: signal.Filter = .{};
    var high: signal.Filter = .{};
    const quarter = signal.samples_in(0.1);
    var quarters: [4]f32 = @splat(0);
    var most: f32 = 1e-9;
    for (track.out, 0..) |sample, i| {
        const heard = low.next(sample, 50, 0.5).high + 0.58 * high.next(sample, 1700, 0.7).high;
        const now = i / quarter % quarters.len;
        if (i % quarter == 0) quarters[now] = 0;
        quarters[now] += heard * heard;
        most = @max(most, @reduce(.Add, @as(@Vector(4, f32), quarters)));
    }
    const gain = std.math.pow(f32, 10, (lu + 0.7) / 20) / @sqrt(most / num(4 * quarter));
    for (track.out) |*sample| sample.* *= gain;
}

// what is hard in it comes back twice within a few ms, else a lone crack is a click; its weight
// stays as it is, it would only grow
fn throw_back(track: *Track) !void {
    const hard = try track.gpa.dupe(f32, track.out);
    var over: signal.Filter = .{};
    for (hard) |*sample| sample.* = over.next(sample.*, 900, 0.7).high;
    signal.add(track.out, hard, 0.0011, 0.5);
    signal.add(track.out, hard, 0.0024, 0.28);
}
