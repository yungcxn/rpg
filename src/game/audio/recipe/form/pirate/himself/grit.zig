//! the grain of his ways: a bubble in mud or in a crowd, a puff of what is thrown up

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const Samples = signal.Samples;

/// its size is its hz (minnaert), a small one is gone sooner, near the air it rises; `thick` 1 is
/// clear water, more is mud or a crowd that takes its ring away: 1 alone reads cute
pub fn bubble(out: Samples, at: f32, hz: f32, gain: f32, rise: f32, thick: f32) void {
    const radius = 3.26 / hz;
    const damping = thick * (0.13 / radius + 0.0072 * std.math.pow(f32, radius, -1.5));
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    var phase: f32 = 0;
    for (out[start..], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const left = @exp(-damping * now);
        if (left < 0.003) return;
        const swept = hz * (1 + rise * @min(damping * now, 4));
        const wave = signal.sine(signal.turn(&phase, swept));
        sample.* += wave * left * gain * @min(1, now * hz * 1.5);
    }
}

/// noise in a band that goes from one hz to the other, in `front` seconds up, in `long` gone
pub const Puff = struct {
    at: f32 = 0,
    hz: [2]f32,
    q: f32,
    front: f32,
    long: f32,
    gain: f32,
};

pub fn puff(out: Samples, rng: *Rng, is: Puff) void {
    const start = signal.samples_in(@max(is.at, 0));
    if (start >= out.len) return;
    const whole = is.front + is.long;
    var body: signal.Filter = .{};
    for (out[start..@min(start + signal.samples_in(whole), out.len)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const band = is.hz[0] * std.math.pow(f32, is.hz[1] / is.hz[0], now / whole);
        const loud = @min(1, now / is.front) * signal.decay(@max(0, now - is.front), is.long);
        sample.* += body.next(signal.white(rng), band, is.q).band * loud * is.gain;
    }
}

test "both end by themselves and leave what is before them alone" {
    const t = std.testing;
    var out: [signal.samples_in(0.3)]f32 = @splat(0);
    var rng: Rng = .init(5);
    bubble(&out, 0.05, 900, 0.5, 0.02, 2);
    puff(&out, &rng, .{
        .at = 0.05,
        .hz = .{ 1500, 400 },
        .q = 0.6,
        .front = 0.001,
        .long = 0.05,
        .gain = 1,
    });
    var most: f32 = 0;
    for (out) |sample| most = @max(most, @abs(sample));
    try t.expect(most > 0.1);
    for (out[0..signal.samples_in(0.05)]) |sample| try t.expectEqual(0, sample);
    try t.expectEqual(0, out[out.len - 1]);
}
