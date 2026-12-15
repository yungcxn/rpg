//! chip recipes of things in the world: the buzz, a splash, a pot shattering, rustle, bucket

const engine_audio_synth = @import("engine:audio/synth.zig");

pub const buzz: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.3,
        .dur = 0.4,
        .freq = 120,
        .vol = 0,
        .vol_end = 0.07,
        .detune = 1200,
        .soft = 0.2,
        .attack = 0.05,
    },
};
pub const splash: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 2600, .freq_end = 1200, .vol = 0.14 },
};
pub const shatter: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.35, .vol_end = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1800, .freq_end = 600, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.1, .freq = 6000, .freq_end = 3000, .vol = 0.18 },
};
pub const rustle: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 3500, .vol = 0.1, .vol_end = 0.2 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2800, .freq_end = 1500, .vol = 0.2 },
};
pub const bucket: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 260,
        .freq_end = 330,
        .vol = 0.15,
        .vol_end = 0.15,
    },
    .{ .wave = .noise, .dur = 0.2, .freq = 2200, .freq_end = 900, .vol = 0.22 },
};
