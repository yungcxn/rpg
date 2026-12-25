//! what his weapons strike, tear and grind: harder and drier than the engine's, `seed` a take

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");

const Gpa = std.mem.Allocator;
const Curve = Throat.Curve;
const Samples = signal.Samples;
const Modes = []const matter.Mode;

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 97);
}

/// one push at the start rings them; `dull` seconds the push lasts: long on soft ground
pub fn struck(gpa: Gpa, seconds: f32, modes: Modes, dull: f32) !Samples {
    const out = try signal.silence(gpa, seconds);
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        const share = mode[1] / @max(@sqrt(dull * mode[0]), 1);
        for (out, 0..) |*sample, i| {
            const now = signal.seconds_at(i) / dull;
            const push = if (now < 1) @sin(std.math.pi * now) else 0;
            sample.* += share * ring.next(push, mode[0], mode[2]);
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.01);
    return out;
}

/// fibres part: `cracks` in `seconds`, crowding to the break at its end
pub fn tear(gpa: Gpa, seed: usize, seconds: f32, cracks: usize, modes: Modes) !Samples {
    const pushes = try signal.silence(gpa, seconds + 0.12);
    var rng = rng_of(seed);
    for (0..cracks) |k| {
        const share = @as(f32, @floatFromInt(k + 1)) / @as(f32, @floatFromInt(cracks));
        const off = (signal.chance(&rng) - 0.5) * 0.12;
        const start = signal.samples_in(std.math.clamp(@sqrt(share) + off, 0, 1) * seconds);
        const loud = 0.15 + 0.85 * share * share * (0.4 + 0.6 * signal.chance(&rng));
        for (pushes[start..@min(start + 90, pushes.len)], 0..) |*push, i| {
            push.* += signal.white(&rng) * loud * signal.decay(signal.seconds_at(i), 0.004);
        }
    }
    const out = try rung(gpa, pushes, modes, 0.6);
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
    modes: Modes,
    vol: Curve,
) !Samples {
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
        // under 150 slips a second it is a motor, no creak
        const gap = 1 / (110 + 0.75 * Throat.at(hz, now));
        now += gap * (1 + uneven * 1.4 * (signal.chance(&rng) - 0.45));
    }
    const out = try rung(gpa, pushes, modes, 0.5);
    for (out, 0..) |*sample, i| sample.* *= Throat.at(vol, signal.seconds_at(i));
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.01);
    return out;
}

// the pushes through every mode, `dry` of them as they are
fn rung(gpa: Gpa, pushes: Samples, modes: Modes, dry: f32) !Samples {
    const out = try gpa.alloc(f32, pushes.len);
    for (out, pushes) |*sample, push| sample.* = push * dry;
    for (modes) |mode| {
        var ring: signal.Mode = .{};
        for (out, pushes) |*sample, push| {
            sample.* += mode[1] * ring.next(push, mode[0], mode[2]);
        }
    }
    return out;
}

/// the bite of a contact: a few ms of bright grit around `hz`, tells the matter
pub fn bite(gpa: Gpa, seed: usize, hz: f32, seconds: f32) !Samples {
    const out = try signal.silence(gpa, seconds + 0.01);
    var rng = rng_of(seed);
    var one: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const got = one.next(signal.white(&rng), hz, 1.1);
        sample.* = (got.band + 0.25 * got.high) * signal.decay(signal.seconds_at(i), seconds);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.0003, 0.002);
    return out;
}

/// a great blow is dense: its peaks bend over instead of standing alone
pub fn press(samples: Samples, amount: f32) Samples {
    signal.level(samples, 1);
    const full = std.math.tanh(amount) / 0.95;
    for (samples) |*sample| sample.* = std.math.tanh(sample.* * amount) / full;
    return samples;
}

/// what was struck last is heard first
pub fn backwards(samples: Samples) Samples {
    std.mem.reverse(f32, samples);
    signal.ends(samples, 0.004, 0.006);
    return samples;
}
