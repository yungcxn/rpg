//! the raw parts of sounds written as code: mono samples, -1 to 1, noise, filters, modes, delays

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");
const Rng = @import("engine:Rng.zig");

pub const rate = audio_synth.rate;
pub const Samples = []f32;

pub fn silence(gpa: std.mem.Allocator, seconds: f32) !Samples {
    const out = try gpa.alloc(f32, samples_in(seconds));
    @memset(out, 0);
    return out;
}

pub fn samples_in(seconds: f32) usize {
    return @intFromFloat(@round(seconds * rate));
}

pub fn seconds_at(index: usize) f32 {
    return @as(f32, @floatFromInt(index)) / rate;
}

/// white noise, -1 to 1
pub fn white(rng: *Rng) f32 {
    return @as(f32, @floatFromInt(rng.next() >> 8)) / (1 << 23) - 1;
}

/// 0 to 1
pub fn chance(rng: *Rng) f32 {
    return @as(f32, @floatFromInt(rng.next() >> 8)) / (1 << 24);
}

/// seconds until the next event of a random row with `each_second` events on average
pub fn wait(rng: *Rng, each_second: f32) f32 {
    return -@log(1 - chance(rng)) / each_second;
}

/// loudness that falls by 60 db in `seconds`
pub fn decay(now: f32, seconds: f32) f32 {
    return if (now < 0) 0 else @exp(-6.9078 * now / seconds);
}

/// phase 0 to 1, one step on
pub fn turn(phase: *f32, hz: f32) f32 {
    phase.* = @mod(phase.* + hz / rate, 1);
    return phase.*;
}

pub fn sine(phase: f32) f32 {
    return @sin(phase * std.math.tau);
}

/// `into` gets `from` added from `at` seconds on
pub fn add(into: Samples, from: []const f32, at: f32, gain: f32) void {
    const start = samples_in(@max(at, 0));
    if (start >= into.len) return;
    for (into[start..], 0..) |*sample, i| {
        if (i >= from.len) return;
        sample.* += from[i] * gain;
    }
}

/// a state variable filter, stable at any sweep; one step gives all three
pub const Filter = struct {
    band_state: f32 = 0,
    low_state: f32 = 0,
    // the tangent of the last `hz`: kept while it stands still, the costly part of a step
    tuned_to: f32 = 0,
    tune: f32 = 0,

    pub const Out = struct { low: f32, band: f32, high: f32 };

    pub fn next(self: *Filter, value: f32, hz: f32, q: f32) Out {
        if (hz != self.tuned_to) {
            self.tuned_to = hz;
            self.tune = @tan(std.math.pi * @min(hz, 0.45 * rate) / rate);
        }
        const tune = self.tune;
        const damping = 1 / q;
        const high = (value - (damping + tune) * self.band_state - self.low_state) /
            (1 + tune * (tune + damping));
        const band = tune * high + self.band_state;
        const low = tune * band + self.low_state;
        self.band_state = tune * high + band;
        self.low_state = tune * band + low;
        return .{ .low = low, .band = band * damping, .high = high };
    }
};

/// a mode that rings at `hz` until 60 db down after `ring` seconds, driven by any signal; an
/// impulse of 1 rings it at about 1
pub const Mode = struct {
    last: f32 = 0,
    before: f32 = 0,
    // what `hz` and `ring` come to, kept while they stand still
    tuned_to: [2]f32 = @splat(0),
    push: f32 = 0,
    turned: f32 = 0,
    keep: f32 = 0,

    pub fn next(self: *Mode, force: f32, hz: f32, ring: f32) f32 {
        if (hz >= 0.48 * rate) return 0;
        if (hz != self.tuned_to[0] or ring != self.tuned_to[1]) {
            self.tuned_to = .{ hz, ring };
            self.keep = @exp(-6.9078 / (ring * rate));
            self.push = @sin(std.math.tau * hz / rate);
            self.turned = 2 * self.keep * @cos(std.math.tau * hz / rate);
        }
        const value = force * self.push + self.turned * self.last -
            self.keep * self.keep * self.before;
        self.before = self.last;
        self.last = value;
        return value;
    }
};

/// a delay read at any length, between two samples too: strings, tubes, combs, doppler
pub fn Delay(comptime most: usize) type {
    return struct {
        line: [most]f32 = @splat(0),
        at: usize = 0,

        const Self = @This();

        pub fn write(self: *Self, value: f32) void {
            self.at = (self.at + 1) % most;
            self.line[self.at] = value;
        }

        /// the value written `back` samples ago, 0 the newest
        pub fn read(self: *const Self, back: f32) f32 {
            const held = std.math.clamp(back, 0, @as(f32, most - 2));
            const whole: usize = @intFromFloat(held);
            const share = held - @as(f32, @floatFromInt(whole));
            const one = self.line[(self.at + most - whole) % most];
            const next = self.line[(self.at + most - whole - 1) % most];
            return one + (next - one) * share;
        }
    };
}

/// takes away what stands still, before a clip or a bank
pub fn no_offset(samples: Samples) void {
    var mean: f32 = 0;
    for (samples) |*sample| {
        mean += (sample.* - mean) * 0.002;
        sample.* -= mean;
    }
}

/// the loudest sample becomes `peak`
pub fn level(samples: Samples, peak: f32) void {
    var most: f32 = 1e-9;
    for (samples) |sample| most = @max(most, @abs(sample));
    for (samples) |*sample| sample.* *= peak / most;
}

/// quieter or louder in place, for a sound's level beside the others
pub fn scaled(samples: Samples, share: f32) Samples {
    for (samples) |*sample| sample.* *= share;
    return samples;
}

/// bent over in place: what lies behind its front comes up, its peak stays
pub fn bent(samples: Samples, drive: f32) Samples {
    const whole = std.math.tanh(drive);
    for (samples) |*sample| sample.* = std.math.tanh(sample.* * drive) / whole;
    return samples;
}

/// the same sound played `semitones` higher: shorter too, as the mixer bends it
pub fn pitched(gpa: std.mem.Allocator, samples: []const f32, semitones: f32) !Samples {
    const speed = std.math.pow(f32, 2, semitones / 12);
    const out = try gpa.alloc(f32, @intFromFloat(@as(f32, @floatFromInt(samples.len)) / speed));
    for (out, 0..) |*sample, i| {
        const place = @as(f32, @floatFromInt(i)) * speed;
        const whole: usize = @intFromFloat(place);
        const next = samples[@min(whole + 1, samples.len - 1)];
        const share = place - @as(f32, @floatFromInt(whole));
        sample.* = samples[whole] + (next - samples[whole]) * share;
    }
    return out;
}

/// what follows the first `lead` seconds, to be played over and over: its end fades into the lead,
/// so it runs on into its own start, and the lead as a clip of its own runs into it too
pub fn looped(samples: Samples, lead: f32) Samples {
    const head = samples_in(lead);
    const loop = samples[head..];
    for (samples[0..head], loop[loop.len - head ..], 0..) |before, *sample, i| {
        const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(head));
        const angle = share * std.math.pi / 2;
        sample.* = sample.* * @cos(angle) + before * @sin(angle);
    }
    return loop;
}

/// a loop turned to begin where it is nearest to still: it starts without a click
pub fn from_rest(loop: Samples) Samples {
    var least: f32 = std.math.inf(f32);
    var from: usize = 0;
    for (loop[0 .. loop.len - 1], loop[1..], 0..) |now, after, i| {
        const stirs = @abs(now) + @abs(after);
        if (stirs >= least) continue;
        least = stirs;
        from = i;
    }
    std.mem.rotate(f32, loop, from);
    return loop;
}

/// fades both ends, against clicks
pub fn ends(samples: Samples, seconds_in: f32, seconds_out: f32) void {
    for (samples, 0..) |*sample, i| {
        const in = seconds_at(i) / @max(seconds_in, 1e-5);
        const out = seconds_at(samples.len - 1 - i) / @max(seconds_out, 1e-5);
        sample.* *= @min(in, out, 1);
    }
}

test "a loop's last sample runs into its first, and so does the lead's" {
    var ramp: [samples_in(0.3)]f32 = undefined;
    for (&ramp, 0..) |*sample, i| sample.* = sine(seconds_at(i) * 97) * 0.8;
    const steepest = 97 * std.math.tau * 0.8 / @as(f32, rate);
    const lead = samples_in(0.05);
    const loop = looped(&ramp, 0.05);
    try std.testing.expectEqual(ramp.len - lead, loop.len);
    try std.testing.expect(@abs(loop[0] - loop[loop.len - 1]) < 2 * steepest);
    try std.testing.expect(@abs(loop[0] - ramp[lead - 1]) < 2 * steepest);
    const seam = @abs(loop[0] - loop[loop.len - 1]);
    _ = from_rest(loop);
    try std.testing.expect(@abs(loop[0]) < steepest);
    try std.testing.expect(@abs(loop[0] - loop[loop.len - 1]) < 2 * steepest + seam);
}

test "a mode rings at its hz and is 60 db down after its ring" {
    const t = std.testing;
    var ring: Mode = .{};
    var early: f32 = 0;
    var late: f32 = 0;
    for (0..rate / 4) |i| {
        const value = @abs(ring.next(if (i == 0) 1 else 0, 500, 0.2));
        if (i < rate / 100) early = @max(early, value);
        if (i > rate / 5) late = @max(late, value);
    }
    try t.expect(early > 0.8 and early < 1.1);
    try t.expect(late < 0.0011);
}

test "a delay reads what was written, between two samples their middle" {
    const t = std.testing;
    var line: Delay(8) = .{};
    for ([_]f32{ 1, 2, 4 }) |value| line.write(value);
    try t.expectEqual(4, line.read(0));
    try t.expectEqual(1, line.read(2));
    try t.expectEqual(3, line.read(0.5));
}

test "pitched an octave down a sound lasts twice as long, scaled it is as much quieter" {
    const t = std.testing;
    var samples = [_]f32{ 0, 1, 0, -1 };
    const low = try pitched(t.allocator, &samples, -12);
    defer t.allocator.free(low);
    try t.expectEqual(2 * samples.len, low.len);
    try t.expectEqual(0.5, low[1]);
    try t.expectEqual(0.5, scaled(&samples, 0.5)[1]);
}

test "bent a sound keeps its peak and its sign, what is quiet comes up" {
    const t = std.testing;
    var samples = [_]f32{ 0, 1, 0.1, -0.1, -1 };
    const over = bent(&samples, 2);
    try t.expectEqual(0, over[0]);
    try t.expectApproxEqAbs(1, over[1], 1e-6);
    try t.expect(over[2] > 0.19 and over[2] < 0.25);
    try t.expectApproxEqAbs(-over[2], over[3], 1e-6);
    try t.expectApproxEqAbs(-1, over[4], 1e-6);
}
