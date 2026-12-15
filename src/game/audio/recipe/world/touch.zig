//! chip recipes of particles touching down: a leaf on the ground, a drop, a spark's bounce

const engine_audio_synth = @import("engine:audio/synth.zig");

// a dry leaf settling: a papery tick with body under it, then a smaller crinkle
pub const leaf_land: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.018, .freq = 6500, .vol = 0.25, .vol_end = 0.08, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.016, .freq = 8000, .vol = 0.12, .soft = 0.45 },
};

// a drop hitting the ground: a wet tick, then a short plip rising as its bubble rings
pub const drop_land: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.004, .freq = 12000, .vol = 0.09, .vol_end = 0.045 },
    .{ .wave = .triangle, .dur = 0.025, .freq = 1300, .freq_end = 2300, .vol = 0.22 },
};

// a spark bouncing off the ground: a thin hot tick with a metal ring under it
pub const spark_land: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.003, .freq = 16000, .vol = 0.19, .vol_end = 0.11 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.012, .freq = 5200, .vol = 0.19, .detune = 40 },
};
