//! things struck, torn, ground and dropped: turf, wood, stone, bone, air. `seed` picks the take

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");

const Curve = Throat.Curve;
const Samples = signal.Samples;
const Gpa = std.mem.Allocator;

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 97);
}

/// a mode of a struck thing: its hz, how loud, seconds to silence
pub const Mode = struct { f32, f32, f32 };

/// one push at the start rings them; `dull` seconds the push lasts: long on soft ground
pub fn struck(gpa: Gpa, seconds: f32, modes: []const Mode, dull: f32) !Samples {
    const out = try signal.silence(gpa, seconds);
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, 0..) |*sample, i| {
            const now = signal.seconds_at(i) / dull;
            const push = if (now < 1) @sin(std.math.pi * now) else 0;
            sample.* += mode[1] * ring.next(push, mode[0], mode[2]) / @max(dull * mode[0], 1);
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.01);
    return out;
}

/// weight on the ground: a push that sinks from `hz` to `down`, for `long` seconds
pub fn weight(gpa: Gpa, hz: f32, down: f32, long: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var phase: f32 = 0.0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const swept = down + (hz - down) * @exp(-now / (long * 0.13));
        const value = signal.sine(signal.turn(&phase, swept));
        // a little bent: heard on a small speaker too
        sample.* = std.math.tanh(value * 1.7) * signal.decay(now, long * 1.15);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0015, 0.02);
    return out;
}

/// noise through a moving band: earth, cloth, air
pub fn rush(gpa: Gpa, seed: usize, seconds: f32, hz: Curve, q: f32, vol: Curve) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const band = Throat.at(hz, now);
        const value = one.next(signal.white(&rng), band, q).band;
        sample.* = two.next(value, band * 1.6, 0.7).low * Throat.at(vol, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0015, 0.01);
    return out;
}

/// many small bodies strike one after another: `each_second` how thick they fall, their size from
/// `low` to `high` hz, each rings `ring` seconds
pub fn pieces(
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
    var rng = rng_of(seed);
    var now: f32 = signal.wait(&rng, @max(Throat.at(each_second, 0), 1));
    while (now < seconds - 0.01) {
        const small = signal.chance(&rng);
        const hz = low * std.math.pow(f32, high / low, small);
        const loud = Throat.at(vol, now) * (1.15 - small) * (0.3 + 0.7 * signal.chance(&rng));
        const ratio = 1.5 + 0.7 * signal.chance(&rng);
        var modes: [2]signal.Mode = @splat(.{});
        var dirt: signal.Filter = .{};
        const start = signal.samples_in(now);
        const long = signal.samples_in(ring * 1.2 + 0.004);
        for (out[start..@min(start + long, out.len)], 0..) |*sample, i| {
            const local = signal.seconds_at(i);
            const dust = dirt.next(signal.white(&rng), hz * 2.2, 0.9).band;
            const grit = dust * signal.decay(local, 0.006 + 1.2 / hz);
            const push = grit * 0.7 + @as(f32, if (i == 0) 1 else 0);
            const body = modes[0].next(push, hz, ring) +
                0.5 * modes[1].next(push, hz * ratio, ring * 0.6);
            sample.* += body * loud * 0.5 + grit * loud * 0.5;
        }
        now += signal.wait(&rng, @max(Throat.at(each_second, now), 1));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.01);
    return out;
}

/// fibres part: `cracks` in `seconds`, crowding to the break at its end, through the wood's modes
pub fn tear(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    cracks: usize,
    modes: []const Mode,
) !Samples {
    const out = try signal.silence(gpa, seconds + 0.12);
    const pushes = try signal.silence(gpa, seconds + 0.12);
    var rng = rng_of(seed);
    for (0..cracks) |k| {
        const share = @as(f32, @floatFromInt(k + 1)) / @as(f32, @floatFromInt(cracks));
        const place = std.math.clamp(@sqrt(share) + (signal.chance(&rng) - 0.5) * 0.12, 0, 1);
        const start = signal.samples_in(place * seconds);
        const loud = 0.15 + 0.85 * share * share * (0.4 + 0.6 * signal.chance(&rng));
        for (pushes[start..@min(start + 90, pushes.len)], 0..) |*push, i| {
            push.* += signal.white(&rng) * loud * signal.decay(signal.seconds_at(i), 0.004);
        }
    }
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, pushes) |*sample, push| sample.* += mode[1] * ring.next(push, mode[0], mode[2]);
    }
    for (out, pushes) |*sample, push| sample.* += push * 0.35;
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.01);
    return out;
}

/// two things that stick and slip on each other: `hz` how often, `uneven` 0 a hinge, 1 rock
pub fn grind(
    gpa: Gpa,
    seed: usize,
    seconds: f32,
    hz: Curve,
    uneven: f32,
    modes: []const Mode,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, seconds);
    const pushes = try signal.silence(gpa, seconds);
    var rng = rng_of(seed);
    var now: f32 = 0;
    while (now < seconds - 0.004) {
        const start = signal.samples_in(now);
        const loud = 1 - uneven * signal.chance(&rng) * 0.9;
        for (pushes[start..@min(start + 60, pushes.len)], 0..) |*push, i| {
            const fades = signal.decay(signal.seconds_at(i), 0.0022);
            push.* += (0.6 + 0.4 * signal.white(&rng)) * loud * fades;
        }
        const gap = 1 / Throat.at(hz, now);
        now += gap * (1 + uneven * 1.4 * (signal.chance(&rng) - 0.45));
    }
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, pushes) |*sample, push| sample.* += mode[1] * ring.next(push, mode[0], mode[2]);
    }
    for (out, 0..) |*sample, i| sample.* *= Throat.at(vol, signal.seconds_at(i));
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.01);
    return out;
}

/// a wide burst: white, a front of a millisecond, its top falls from `from` to `to` hz; `knee` the
/// share of it that hangs on behind the front
pub fn blast(gpa: Gpa, seed: u32, long: f32, from: f32, to: f32, knee: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 26171 +% 11);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const top = to + (from - to) * @exp(-now / (long * 0.16));
        const loud = signal.decay(now, long * 0.35) * (1 - knee) +
            knee * signal.decay(now, long * 1.1) * @min(now / 0.004, 1);
        const low = one.next(signal.white(&rng), top, 0.6).low;
        sample.* = two.next(low, top * 1.3, 0.6).low * loud;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0006, long * 0.2);
    return out;
}

/// earth or a hand over it: what is above `hz` goes
pub fn muffle(samples: Samples, hz: Curve) void {
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    for (samples, 0..) |*sample, i| {
        const band = Throat.at(hz, signal.seconds_at(i));
        sample.* = two.next(one.next(sample.*, band, 0.7).low, band, 0.7).low;
    }
}

/// its loudness follows `vol`, in place
pub fn shaped(samples: Samples, vol: Curve) Samples {
    for (samples, 0..) |*sample, i| sample.* *= Throat.at(vol, signal.seconds_at(i));
    return samples;
}

/// the hollow it happens in: `size` metres across, `back` how much of it comes back
pub fn hollow(gpa: Gpa, samples: Samples, size: f32, back: f32, tail: f32) !Samples {
    const out = try signal.silence(gpa, signal.seconds_at(samples.len) + tail);
    const ways = [_]f32{ 1, 1.37, 1.71, 2.23 };
    var lines: [ways.len]signal.Delay(8192) = @splat(.{});
    var dull: [ways.len]f32 = @splat(0);
    for (out, 0..) |*sample, i| {
        const dry = if (i < samples.len) samples[i] else 0;
        var heard: [ways.len]f32 = undefined;
        var total: f32 = 0;
        for (&heard, &lines, ways, &dull) |*one, *line, way, *soft| {
            soft.* += (line.read(size * way * 2 / 350 * signal.rate) - soft.*) * 0.35;
            one.* = soft.*;
            total += soft.*;
        }
        for (heard, &lines) |one, *line| line.write(dry + (one - total * 0.5) * back);
        sample.* = dry + total * 0.4;
    }
    signal.ends(out, 0, 0.03);
    return out;
}

/// one sound out of several: samples, second it starts, loudness
pub const Part = struct { Samples, f32, f32 };

pub fn sum(gpa: Gpa, parts: []const Part) !Samples {
    var most: f32 = 0;
    for (parts) |part| most = @max(most, signal.seconds_at(part[0].len) + part[1]);
    const out = try signal.silence(gpa, most);
    for (parts) |part| signal.add(out, part[0], part[1], part[2]);
    var peak: f32 = 0;
    for (out) |sample| peak = @max(peak, @abs(sample));
    if (peak > 0.95) signal.level(out, 0.95);
    return out;
}

fn mean_of(samples: []const f32) f32 {
    var total: f32 = 0;
    for (samples) |sample| total += sample * sample;
    return total / @as(f32, @floatFromInt(samples.len));
}

test "a take is the same every time, another seed another one, both end in silence" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const falls: Curve = &.{ .{ 0, 1 }, .{ 0.1, 0 } };
    const once = try pieces(gpa, 3, 0.1, &.{.{ 0, 90 }}, 300, 900, 0.01, falls);
    const again = try pieces(gpa, 3, 0.1, &.{.{ 0, 90 }}, 300, 900, 0.01, falls);
    const other = try pieces(gpa, 4, 0.1, &.{.{ 0, 90 }}, 300, 900, 0.01, falls);
    try t.expectEqualSlices(f32, once, again);
    try t.expect(!std.mem.eql(f32, once, other));
    for ([_]Samples{ once, other }) |take| try t.expectEqual(0, take[take.len - 1]);
}

test "a struck thing dies away, muffled it loses what lies above, a hollow answers after it" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const high = try struck(gpa, 0.2, &.{.{ 3000, 1, 0.1 }}, 0.0001);
    try t.expect(mean_of(high[0 .. high.len / 4]) > 100 * mean_of(high[high.len / 2 ..]));
    const inside = try hollow(gpa, high, 1, 0.6, 0.3);
    try t.expectEqual(high.len + signal.samples_in(0.3), inside.len);
    try t.expect(mean_of(inside[high.len..][0 .. high.len / 2]) > 0);
    const before = mean_of(high);
    muffle(high, &.{.{ 0, 400 }});
    try t.expect(mean_of(high) * 20 < before);
}

test "a blast is all front and falls dull, its knee is what hangs on behind it" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const front = try blast(gpa, 1, 0.3, 6000, 300, 0);
    const hangs = try blast(gpa, 1, 0.3, 6000, 300, 0.8);
    const half = front.len / 2;
    const quarter = front.len / 4;
    try t.expect(mean_of(front[0..quarter]) > 10 * mean_of(front[half..]));
    try t.expect(mean_of(hangs[half..]) > 4 * mean_of(front[half..]));
    try t.expectEqual(0, front[front.len - 1]);
}

test "a sum lasts to the end of its last part and never passes full scale" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const one = try weight(gpa, 90, 40, 0.1);
    const all = try sum(gpa, &.{ .{ one, 0, 1 }, .{ one, 0, 1 }, .{ one, 0.05, 0.5 } });
    try t.expectEqual(signal.samples_in(0.15), all.len);
    for (all) |sample| try t.expect(@abs(sample) <= 0.951);
}
