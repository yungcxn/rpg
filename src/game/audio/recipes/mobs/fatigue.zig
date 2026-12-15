//! chip recipes of metal fatigue: a plate's crack and its snap, a broken frame's collapse

const engine_audio_synth = @import("engine:audio/synth.zig");

// a detune of 1758 cents puts the second voice at 2.76x, a plate's partial
const plate_partial = 1758;

pub const plate_crack: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 11000, .vol = 0.3, .vol_end = 0.2, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 1420,
        .freq_end = 1400,
        .vol = 0.13,
        .vol_end = 0.04,
        .detune = plate_partial,
    },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 3000,
        .freq_end = 2400,
        .vol = 0.07,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

pub const plate_snap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 14000, .vol = 0.42, .vol_end = 0.3, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 5200,
        .freq_end = 2200,
        .vol = 0.3,
        .vol_end = 0.12,
        .soft = 0.5,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.2,
        .freq = 640,
        .freq_end = 610,
        .vol = 0.15,
        .vol_end = 0.05,
        .detune = plate_partial,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 4500, .vol = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.02, .freq = 3600, .vol = 0.08, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3600, .vol = 0 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2800, .vol = 0.05, .soft = 0.6 },
};

// Long collapse: the broken guard's frame creaks, groans low as it sags, its grit trickles down
pub const long_collapse: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.09,
        .freq = 330,
        .freq_end = 255,
        .vol = 0.05,
        .vol_end = 0.18,
        .attack = 0.004,
    },
    .{
        .wave = .triangle,
        .dur = 0.22,
        .freq = 118,
        .freq_end = 62,
        .vol = 0.42,
        .vol_end = 0.1,
        .detune = plate_partial,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 2400, .vol = 0.1, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 2400, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 1800, .vol = 0.07, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 1800, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 1300, .vol = 0.04, .soft = 0.6 },
};
