//! the black pond's own sounds as code: the old fish under its water

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");
const Gpa = std.mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;

pub const pond_mud_1: Made = .of(0.4, mud, .{ 11, 310 });
pub const pond_mud_2: Made = .of(0.4, mud, .{ 12, 395 });
pub const pond_mud_3: Made = .of(0.4, mud, .{ 13, 262 });
pub const pond_back_1: Made = .of(2.1, back, .{21});
pub const pond_back_2: Made = .of(2.1, back, .{22});
pub const pond_sinks_1: Made = .of(1.4, sinks, .{31});
pub const pond_sinks_2: Made = .of(1.4, sinks, .{32});
pub const pond_slap: Made = .of(2.2, slap, .{41});

// the black pond's water is heard this much softer than other water, what it does with it
const still = 0.5;

fn done(out: Samples, rise: f32, fall: f32) void {
    for (out) |*sample| sample.* *= still;
    signal.ends(out, rise, fall);
}

// a bubble rings by its size and climbs as it nears the air
fn bubble(out: Samples, at: f32, hz: f32, ring: f32, loud: f32) void {
    const start = signal.samples_in(at);
    if (start >= out.len) return;
    const until = @min(out.len, start + signal.samples_in(ring * 1.4));
    var phase: f32 = 0;
    for (out[start..until], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const rises = 1 + 0.38 * now / ring;
        const opens = @min(1, now / 0.004);
        const wave = signal.sine(signal.turn(&phase, hz * rises));
        sample.* += loud * opens * signal.decay(now, ring) * wave;
    }
}

// water that runs off or falls back: small bubbles, thick at first, then single ones
fn drops(out: Samples, rng: *Rng, from: f32, seconds: f32, first: f32, loud: f32) void {
    var now: f32 = 0;
    while (true) {
        const gone = now / seconds;
        now += signal.wait(rng, first * (1 - 0.85 * @min(gone, 1)));
        if (now >= seconds) return;
        const hz = 620 + 1500 * signal.chance(rng) * signal.chance(rng);
        const near = 0.35 + 0.65 * signal.chance(rng);
        bubble(out, from + now, hz, 0.03 + 0.05 * signal.chance(rng), loud * near * (1 - gone));
    }
}

// noise with a rise and a fall through a band that slides
const Wash = struct {
    at: f32,
    rise: f32,
    fall: f32,
    hz: [2]f32,
    q: f32 = 0.8,
    loud: f32,
};

fn wash(out: Samples, rng: *Rng, of: Wash) void {
    var filter: signal.Filter = .{};
    const start = signal.samples_in(of.at);
    const seconds = of.rise + of.fall;
    const until = @min(out.len, start + signal.samples_in(seconds));
    for (out[start..until], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / seconds;
        const up = @min(1, now / of.rise);
        const down = std.math.clamp((seconds - now) / of.fall, 0, 1);
        const env = up * up * (3 - 2 * up) * down * down;
        const hz = of.hz[0] * std.math.pow(f32, of.hz[1] / of.hz[0], share);
        sample.* += of.loud * env * filter.next(signal.white(rng), hz, of.q).band;
    }
}

// gas out of the mud: one slow round blub, its skin breaks
fn mud(gpa: Gpa, seed: u32, hz: f32) !Samples {
    const out = try signal.silence(gpa, 0.4);
    var rng: Rng = .init(seed);
    bubble(out, 0.01, hz, 0.15, 0.8);
    bubble(out, 0.075, hz * 1.62, 0.07, 0.3);
    const skin: Wash = .{
        .at = 0.1,
        .rise = 0.004,
        .fall = 0.03,
        .hz = .{ 1500, 1100 },
        .loud = 0.12,
    };
    wash(out, &rng, skin);
    signal.level(out, 1.25);
    done(out, 0.002, 0.02);
    return out;
}

// the back comes through: water heaped up and parted, slow and heavy, then it runs off him
fn back(gpa: Gpa, seed: u32) !Samples {
    const out = try signal.silence(gpa, 2.1);
    var rng: Rng = .init(seed);
    wash(out, &rng, .{ .at = 0, .rise = 0.42, .fall = 1.3, .hz = .{ 150, 260 }, .loud = 0.85 });
    wash(out, &rng, .{ .at = 0.2, .rise = 0.25, .fall = 0.9, .hz = .{ 520, 340 }, .loud = 0.55 });
    wash(out, &rng, .{ .at = 0.5, .rise = 0.3, .fall = 1.1, .hz = .{ 1300, 900 }, .loud = 0.2 });
    drops(out, &rng, 0.42, 1.5, 13, 0.22);
    signal.no_offset(out);
    signal.level(out, 1.65);
    done(out, 0.01, 0.1);
    return out;
}

// the water shuts over him: a deep swallow, what is left gurgles after
fn sinks(gpa: Gpa, seed: u32) !Samples {
    const out = try signal.silence(gpa, 1.4);
    var rng: Rng = .init(seed);
    const deep = 148 + 24 * signal.chance(&rng);
    wash(out, &rng, .{ .at = 0, .rise = 0.16, .fall = 0.1, .hz = .{ 700, 260 }, .loud = 0.35 });
    bubble(out, 0.19, deep, 0.26, 0.5);
    bubble(out, 0.3, deep * 1.9, 0.12, 0.15);
    var at: f32 = 0.5;
    for (0..4) |i| {
        const low = 270 + 190 * signal.chance(&rng);
        bubble(out, at, low, 0.11, 0.17 - 0.035 * @as(f32, @floatFromInt(i)));
        at += 0.1 + 0.16 * signal.chance(&rng);
    }
    wash(out, &rng, .{ .at = 0.2, .rise = 0.2, .fall = 0.9, .hz = .{ 240, 170 }, .loud = 0.3 });
    signal.level(out, 1.15);
    done(out, 0.005, 0.1);
    return out;
}

// his tail on the water, far out at night: flat and heavy, spray, the other shore gives it back
fn slap(gpa: Gpa, seed: u32) !Samples {
    const seconds = 2.2;
    const near = try signal.silence(gpa, seconds);
    var rng: Rng = .init(seed);
    var phase: f32 = 0;
    for (near[0..signal.samples_in(0.35)], 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const hz = 72 + 70 * signal.decay(now, 0.12);
        const push = signal.sine(signal.turn(&phase, hz));
        sample.* += 0.62 * @min(1, now / 0.004) * signal.decay(now, 0.3) * push;
    }
    wash(near, &rng, .{ .at = 0, .rise = 0.006, .fall = 0.12, .hz = .{ 900, 500 }, .loud = 1 });
    wash(near, &rng, .{ .at = 0.05, .rise = 0.05, .fall = 0.7, .hz = .{ 1500, 800 }, .loud = 0.3 });
    drops(near, &rng, 0.25, 1.2, 22, 0.13);
    const out = try signal.silence(gpa, seconds);
    signal.add(out, near, 0, 1);
    signal.add(out, near, 0.41, 0.2);
    var dull: signal.Filter = .{};
    for (out) |*sample| sample.* = 0.8 * dull.next(sample.*, 1500, 0.7).low;
    signal.no_offset(out);
    done(out, 0.002, 0.2);
    return out;
}
