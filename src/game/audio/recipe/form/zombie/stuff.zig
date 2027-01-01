//! what the dead man's sounds are made with: chance by take, grains, pushes, bodies that ring

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");

const Samples = signal.Samples;

pub const Partial = struct { hz: f32, gain: f32, ring: f32 };

/// rung as it stands: no partial moves
pub const still: Throat.Curve = &.{.{ 0, 1 }};

/// another draw each take
pub fn by_take(ask: Maker.Ask) Rng {
    return drawn(ask, 57);
}

/// as `by_take`, what he carries draws from a row of its own
pub fn for_arms(ask: Maker.Ask) Rng {
    return drawn(ask, 83);
}

/// as `by_take`, a living man's breath in his change draws from a row of its own
pub fn for_his_change(ask: Maker.Ask) Rng {
    return drawn(ask, 91);
}

fn drawn(ask: Maker.Ask, salt: u32) Rng {
    const take: u32 = @truncate(ask.take);
    var rng: Rng = .init(ask.seed *% 2654435761 +% take *% 7919 +% salt);
    for (0..4) |_| _ = rng.next();
    return rng;
}

pub fn whole(value: f32) usize {
    return @intFromFloat(@max(value, 0));
}

/// a grain of noise in a band
pub fn grain(out: Samples, rng: *Rng, at: f32, hz: f32, q: f32, ring: f32, gain: f32) void {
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

/// a push into `push` to be rung by modes: noise `long` seconds, hard at its front
pub fn shove(push: Samples, rng: *Rng, at: f32, gain: f32, long: f32) void {
    const start = signal.samples_in(@max(at, 0));
    if (start >= push.len) return;
    const count = signal.samples_in(long * 1.2) + 2;
    for (push[start..@min(start + count, push.len)], 0..) |*force, i| {
        const fades = signal.decay(signal.seconds_at(i), long);
        force.* += (0.55 + 0.45 * signal.white(rng)) * gain * fades;
    }
}

/// the modes of a body, driven by whatever is written in `push`; `bend` moves them all
pub fn rung(
    gpa: std.mem.Allocator,
    push: []const f32,
    partials: []const Partial,
    bend: Throat.Curve,
) Maker.Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(push.len));
    for (partials) |partial| {
        var mode: signal.Mode = .{};
        for (out, push, 0..) |*sample, force, i| {
            // in small steps: a mode is dear to retune
            const now = signal.seconds_at(i - i % 64);
            const hz = partial.hz * Throat.at(bend, now);
            sample.* += partial.gain * mode.next(force, hz, partial.ring);
        }
    }
    return out;
}

/// a push of `dull` seconds feeds a low mode more than a high one: what a high one is given back
pub fn answered(hz: f32, dull: f32) f32 {
    const turns = std.math.tau * hz * dull / 6.9;
    return std.math.pow(f32, 1 + turns * turns, 0.36);
}

// a body rings longer than one writes from the ear (kb/sound.txt)
const rings_on = 1.6;
// what is over it a body does not ring at
const most_hz = 12500;

/// a thing struck: its modes, `hz` as shares of its own
pub const Struck = struct {
    hz: f32,
    modes: []const Partial,
    gain: f32,
    /// seconds of the push: short is hard
    dull: f32,
};

/// one thing struck at `at`: its modes from one push
pub fn strike(out: Samples, rng: *Rng, at: f32, thing: Struck) void {
    const start = signal.samples_in(@max(at, 0));
    if (start >= out.len) return;
    var most: f32 = 0;
    for (thing.modes) |mode| most = @max(most, mode.ring);
    const long = signal.samples_in(most * rings_on * 1.15 + thing.dull) + 2;
    var push: [512]f32 = undefined;
    const pushed = @min(signal.samples_in(thing.dull * 1.2) + 2, push.len);
    for (push[0..pushed], 0..) |*force, i| {
        const fades = signal.decay(signal.seconds_at(i), thing.dull);
        force.* = (0.55 + 0.45 * signal.white(rng)) * fades * thing.gain;
    }
    for (thing.modes) |partial| {
        var mode: signal.Mode = .{};
        const hz = @min(thing.hz * partial.hz, most_hz);
        const loud = partial.gain * answered(hz, thing.dull);
        for (out[start..@min(out.len, start + long)], 0..) |*sample, i| {
            const force = if (i < pushed) push[i] else 0;
            sample.* += loud * mode.next(force, hz, partial.ring * rings_on);
        }
    }
}

/// as `rung`, for hard pushes: modes as shares of `hz`, what is high in them given back
pub fn rung_hard(
    gpa: std.mem.Allocator,
    push: []const f32,
    hz: f32,
    modes: []const Partial,
    bend: Throat.Curve,
) Maker.Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(push.len));
    for (modes) |partial| {
        var mode: signal.Mode = .{};
        for (out, push, 0..) |*sample, force, i| {
            const now = signal.seconds_at(i - i % 64);
            const own = @min(hz * partial.hz * Throat.at(bend, now), most_hz);
            const loud = partial.gain * answered(own, 0.0018);
            sample.* += loud * mode.next(force, own, partial.ring * 1.3);
        }
    }
    return out;
}

/// a loudness that wanders about 1
pub const Gust = struct {
    slow: signal.Filter = .{},

    pub fn next(self: *Gust, rng: *Rng, hz: f32, depth: f32) f32 {
        const swing = @sqrt(signal.rate / hz) * 0.5;
        const wave = self.slow.next(signal.white(rng), hz, 0.6).low * swing;
        return @max(0.05, 1 + depth * wave);
    }
};

pub fn along(a: f32, b: f32, share: f32) f32 {
    return a + (b - a) * std.math.clamp(share, 0, 1);
}

/// a held sound lasts as long as its loop asks, another as its number says
pub fn lasts(ask: Maker.Ask, index: usize, otherwise: f32) f32 {
    return if (ask.seconds > 0) ask.seconds else ask.number(index, otherwise);
}

/// in over 1/up of it, out over 1/down of it; a held sound stays level
pub fn swells(ask: Maker.Ask, share: f32, up: f32, down: f32) f32 {
    if (ask.seconds > 0) return 1;
    return @max(0, @min(1, share * up) * @min(1, (1 - share) * down));
}
