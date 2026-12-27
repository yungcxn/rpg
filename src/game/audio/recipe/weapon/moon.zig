//! chip recipes of the Moon Sword: a guard turns the stone, the cold settles on a mob

const audio_synth = @import("engine:audio/synth.zig");
const part = @import("../part.zig");

// a minor third under a5: the mist's drowsy dip
const f_sharp5 = 740.0;

// a blow a guard turns: the stone glances off, glassier and lower than the steel's clink
pub const moon_clink: []const audio_synth.Segment = &.{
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
pub const mist_hiss: []const audio_synth.Segment = &.{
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
        .freq = part.a5,
        .freq_end = f_sharp5,
        .vol = 0.05,
        .vibrato_hz = 5,
        .vibrato = 0.02,
    },
};
