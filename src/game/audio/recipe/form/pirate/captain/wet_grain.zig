//! what the deep's sounds are made of: gusts, bubbles, knocks, and bodies that ring

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");

const Samples = signal.Samples;
const rate: f32 = signal.rate;

/// a loudness that wanders as gusts do, about 1
pub const Gust = struct {
    slow: signal.Filter = .{},

    pub fn next(gust: *Gust, rng: *Rng, hz: f32, depth: f32) f32 {
        const wave = gust.slow.next(signal.white(rng), hz, 0.6).low * @sqrt(rate / hz) * 0.5;
        return @max(0.05, 1 + depth * wave);
    }
};

/// a bubble closing under water: minnaert's hz from its size, damped as van den doel 2005; one
/// near the surface rises as it dies
pub fn bubble(out: Samples, at: f32, hz: f32, gain: f32, rise: f32) void {
    const radius = 3.26 / hz;
    const damping = 0.13 / radius + 0.0072 * std.math.pow(f32, radius, -1.5);
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    var phase: f32 = 0;
    for (out[start..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const left = @exp(-damping * now);
        if (left < 0.002) return;
        const swept = hz * (1 + rise * @min(damping * now, 4));
        const begins = @min(1, now * hz * 1.5);
        sample.* += signal.sine(signal.turn(&phase, swept)) * left * gain * begins;
    }
}

/// a short knock of noise in a band, the grain of all that is wet or earthen
pub fn knock(out: Samples, rng: *Rng, at: f32, hz: f32, q: f32, ring: f32, gain: f32) void {
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    var body: signal.Filter = .{};
    const long = signal.samples_in(ring * 1.3 + 0.002);
    for (out[start..@min(start + long, out.len)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const push = signal.white(rng) * signal.decay(now, ring) * @min(1, now * hz * 2);
        sample.* += body.next(push, hz, q).band * gain;
    }
}

pub const Partial = struct { hz: f32, gain: f32, ring: f32 };

// a mode is dear to retune: it bends in steps of so many samples
const bends_every = 64;

/// the modes of a body driven by `push`, all of them bent by `bend` over the time
pub fn rung(
    gpa: std.mem.Allocator,
    push: []const f32,
    partials: []const Partial,
    bend: Throat.Curve,
) !Samples {
    const out = try signal.silence(gpa, signal.seconds_at(push.len));
    for (partials) |partial| {
        var mode: signal.Mode = .{};
        for (out, push, 0..) |*sample, force, i| {
            const hz = partial.hz * Throat.at(bend, signal.seconds_at(i - i % bends_every));
            sample.* += partial.gain * mode.next(force, hz, partial.ring);
        }
    }
    return out;
}

test "a bubble dies by itself, a knock ends, both leave what is before them alone" {
    const t = std.testing;
    var out: [signal.samples_in(0.2)]f32 = @splat(0);
    var rng: Rng = .init(5);
    bubble(&out, 0.05, 900, 0.5, 0.02);
    knock(&out, &rng, 0.05, 700, 1, 0.01, 1);
    var most: f32 = 0;
    for (out) |sample| most = @max(most, @abs(sample));
    try t.expect(most > 0.1);
    for (out[0..signal.samples_in(0.05)]) |sample| try t.expectEqual(0, sample);
    try t.expectEqual(0, out[out.len - 1]);
}
