//! chip recipes of the moon sword: a broad stone blade, a cold chime, a sleepy mist

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");

// a minor third under a5: the mist's drowsy dip
const f_sharp5 = 740.0;

// the broad stone drawn slowly through the air, then the lit limb's cold chime
pub const moon_swing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 1000,
        .freq_end = 3800,
        .vol = 0.05,
        .vol_end = 0.2,
        .soft = 0.4,
    },
    .{ .wave = .noise, .dur = 0.16, .freq = 3800, .freq_end = 900, .vol = 0.2, .soft = 0.35 },
    chime(0.18, 0.05),
};

// the long lunge: the back foot plants, the coil, the drive, the chime
pub const moon_lunge: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 130, .freq_end = 80, .vol = 0.22, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 500,
        .freq_end = 1300,
        .vol = 0.04,
        .vol_end = 0.08,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 1300,
        .freq_end = 4800,
        .vol = 0.08,
        .vol_end = 0.22,
        .soft = 0.4,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 4800, .freq_end = 900, .vol = 0.22, .soft = 0.35 },
    chime(0.12, 0.05),
};

// stone on metal: a crack, the blade's weight, grit falling, a low cold ring
pub const moon_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 6000, .freq_end = 2500, .vol = 0.3, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.09, .freq = 120, .freq_end = 60, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.1, .freq = 2200, .freq_end = 600, .vol = 0.12, .soft = 0.35 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.12,
        .freq = 660,
        .freq_end = 640,
        .vol = 0.06,
        .detune = 20,
    },
};

// a blow a guard turns: the stone glances off, glassier and lower than the steel's clink
pub const moon_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 9000, .vol = 0.15, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.16,
        .freq = 1760,
        .freq_end = 1700,
        .vol = 0.1,
        .detune = 15,
        .vibrato_hz = 30,
        .vibrato = 0.004,
    },
};

// the mist settles on a mob and slows it: a cold hiss swelling and sinking into a
// drowsy falling third (purple: sleep)
pub const mist_hiss: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 9000,
        .freq_end = 6000,
        .vol = 0,
        .vol_end = 0.1,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.22, .freq = 6000, .freq_end = 2500, .vol = 0.1, .soft = 0.5 },
    .{
        .wave = .triangle,
        .dur = 0.14,
        .freq = parts.a5,
        .freq_end = f_sharp5,
        .vol = 0.05,
        .vibrato_hz = 5,
        .vibrato = 0.02,
    },
};

// the level 3 crescent leaves the blade: a snap, the crescent opening, its slow glide away
pub const moon_shot: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 10000, .vol = 0.18, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.1,
        .freq = 440,
        .freq_end = 880,
        .vol = 0.16,
        .detune = 15,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.3,
        .freq = 880,
        .freq_end = 520,
        .vol = 0.14,
        .vibrato_hz = 7,
        .vibrato = 0.015,
        .detune = 20,
    },
};

// the crescent passes through a body: a cut, a thud, the mist's hiss behind it
pub const moon_shot_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .freq_end = 3000, .vol = 0.22, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.07, .freq = 200, .freq_end = 90, .vol = 0.3, .detune = 25 },
    .{ .wave = .noise, .dur = 0.18, .freq = 7000, .freq_end = 2500, .vol = 0.09, .soft = 0.5 },
};

fn chime(comptime dur: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = dur,
        .freq = parts.e6,
        .freq_end = parts.e6 * 0.95,
        .vol = vol,
        .vibrato_hz = 6,
        .vibrato = 0.01,
        .detune = 12,
    };
}
