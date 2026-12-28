//! what dead hands are heard by: a body struck, a long bone, cloth clapped

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Rng = @import("engine:Rng.zig");
const wet_grain = @import("../captain/wet_grain.zig");

const Samples = signal.Samples;
const pi = 3.141592653589793;

fn after(out: Samples, at: f32) Samples {
    return out[@min(signal.samples_in(@max(at, 0)), out.len)..];
}

/// a knock on modes, `dull` seconds long: each mode comes to about its gain
pub fn strike(out: Samples, at: f32, modes: []const matter.Mode, dull: f32, gain: f32) void {
    const pushed = @max(1, 2.0 / @as(f32, pi) * dull * signal.rate);
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (after(out, at), 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            if (now > mode[2] * 1.2 + dull) break;
            const push = if (now < dull) @sin(pi * (now + 1e-5) / dull) else 0;
            sample.* += gain * mode[1] * ring.next(push, mode[0], mode[2]) / pushed;
        }
    }
}

/// a long bone, open at the marrow: a bar's modes, dry
pub fn bone(out: Samples, rng: *Rng, at: f32, hz: f32, loud: f32) void {
    strike(out, at, &.{
        .{ hz, 1, 0.034 },          .{ hz * 1.47, 0.35, 0.026 },
        .{ hz * 2.71, 0.75, 0.02 }, .{ hz * 5.15, 0.4, 0.01 },
    }, 0.00035, loud);
    wet_grain.knock(out, rng, at, hz * 3.2, 0.8, 0.0035, 0.8 * loud);
}

pub fn clap(out: Samples, rng: *Rng, at: f32, size: f32, loud: f32) void {
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var belly: signal.Filter = .{};
    const long = 0.05 + 0.09 * size;
    for (after(out, at), 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now > long * 1.6) return;
        const white = signal.white(rng);
        const cut = 380 + 2500 / @sqrt(size) * @exp(-now / (0.009 + 0.01 * size));
        const cloth = two.next(one.next(white, cut, 0.7).low, cut * 1.3, 0.7).low;
        const air = belly.next(white, 190 / @sqrt(size), 1.3).band;
        sample.* += loud * @min(1, now / (0.0014 + 0.003 * size)) *
            (cloth * signal.decay(now, long) + 1.5 * air * signal.decay(now, long * 1.3));
    }
}

test "each is heard from where it strikes, and past the end nothing is written" {
    const t = @import("std").testing;
    var out: [signal.samples_in(0.3)]f32 = @splat(0);
    var rng: Rng = .init(5);
    bone(&out, &rng, 0.05, 700, 1);
    clap(&out, &rng, 0.06, 0.5, 1);
    strike(&out, 9, &.{.{ 300, 1, 0.1 }}, 0.001, 1);
    var most: f32 = 0;
    for (out) |sample| most = @max(most, @abs(sample));
    try t.expect(most > 0.1);
    for (out[0..signal.samples_in(0.05)]) |sample| try t.expectEqual(0, sample);
}
