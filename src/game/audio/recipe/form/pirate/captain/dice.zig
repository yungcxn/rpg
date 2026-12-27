//! what the captain's sounds are drawn with: chance by a seed, values between two, a clean end

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");

/// small seeds look alike in their first draws: `skipped` of them are left out
pub fn rng_of(seed: u32, skipped: usize) Rng {
    var rng: Rng = .init(seed *% 2654435761 +% 97);
    for (0..skipped) |_| _ = rng.next();
    return rng;
}

/// another draw each take
pub fn by_take(ask: Maker.Ask) Rng {
    const take: u32 = @truncate(ask.take);
    var rng: Rng = .init(ask.seed *% 2654435761 +% take *% 7919 +% 31);
    for (0..4) |_| _ = rng.next();
    return rng;
}

pub fn between(rng: *Rng, low: f32, high: f32) f32 {
    return low + (high - low) * signal.chance(rng);
}

/// low to high, each octave as likely as the next
pub fn spread(rng: *Rng, low: f32, high: f32) f32 {
    return low * std.math.pow(f32, high / low, signal.chance(rng));
}

/// at full level, both ends faded over their seconds
pub fn finished(out: signal.Samples, in: f32, fade: f32) signal.Samples {
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, in, fade);
    return out;
}

test "values fall between their two, finished a sound starts and ends at rest" {
    const t = std.testing;
    var rng = rng_of(3, 4);
    for (0..200) |_| {
        const even = between(&rng, 2, 5);
        const tone = spread(&rng, 100, 800);
        try t.expect(even >= 2 and even <= 5);
        try t.expect(tone >= 100 and tone <= 801);
    }
    var out: [800]f32 = @splat(0);
    for (&out, 0..) |*sample, i| sample.* = signal.sine(signal.seconds_at(i) * 300) + 0.2;
    const done = finished(&out, 0.002, 0.002);
    try t.expect(@abs(done[0]) < 0.01 and @abs(done[done.len - 1]) < 0.01);
}
