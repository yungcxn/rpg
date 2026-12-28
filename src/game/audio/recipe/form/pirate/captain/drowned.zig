//! voices with the sea on top of them: dull, swaying, a blob of air out of a mouth now and then

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const Samples = signal.Samples;
const blobs_a_second = 30;

pub fn under_water(gpa: std.mem.Allocator, samples: Samples, seed: u32) error{OutOfMemory}!void {
    var rng: Rng = .init(seed *% 31337 +% 11);
    for (0..4) |_| _ = rng.next();
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var swell: f32 = 0;
    var aim: f32 = 0;
    const dry = try gpa.dupe(f32, samples);
    for (samples, 0..) |*sample, i| {
        if (i % 900 == 0) aim = signal.white(&rng);
        swell += (aim - swell) * 0.0016;
        const top = 1250 * std.math.pow(f32, 2, 0.9 * swell);
        const under = two.next(one.next(sample.*, top, 1.5).low, top * 1.5, 0.8).low;
        sample.* = under * 1.6 + sample.* * 0.13;
    }
    var now: f32 = signal.wait(&rng, blobs_a_second);
    while (signal.samples_in(now) + 2000 < samples.len) : (now +=
        signal.wait(&rng, blobs_a_second))
    {
        const from = signal.samples_in(now);
        var loudest: f32 = 0;
        for (dry[from -| 400 .. from + 1]) |sample| loudest = @max(loudest, @abs(sample));
        blob(samples[from..], &rng, 0.3 * loudest);
    }
}

fn blob(into: Samples, rng: *Rng, loud: f32) void {
    const hz = 260 * std.math.pow(f32, 2, 2.1 * signal.chance(rng));
    const long = 0.012 + 9 / hz;
    const up = 1.5 + 3 * signal.chance(rng);
    var phase: f32 = 0;
    for (into[0..@min(into.len, signal.samples_in(long))], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const front = @min(now / 0.0015, 1);
        const wave = signal.sine(signal.turn(&phase, hz * (1 + up * now / long * 0.4)));
        sample.* += loud * front * signal.decay(now, long) * wave * (1 - now / long);
    }
}

test "what is bright gets dull under water, silence stays silent" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const quiet = try signal.silence(arena.allocator(), 0.3);
    try under_water(arena.allocator(), quiet, 3);
    for (quiet) |sample| try t.expectEqual(0, sample);
    const bright = try signal.silence(arena.allocator(), 0.05);
    for (bright, 0..) |*sample, i| sample.* = signal.sine(signal.seconds_at(i) * 9000);
    try under_water(arena.allocator(), bright, 3);
    for (bright[bright.len / 2 ..]) |sample| try t.expect(@abs(sample) < 0.3);
}
