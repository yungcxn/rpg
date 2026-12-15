//! chip recipes of places: sparks, water, creaks, drips, thunder

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

pub const spark: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 12000, .vol = 0.16 },
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 11000, .vol = 0.12 },
};
pub const water: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 900,
        .freq_end = 500,
        .vol = 0.02,
        .vol_end = 0.07,
        .soft = 0.08,
        .attack = 0.05,
    },
    .{ .wave = .triangle, .dur = 0.08, .freq = 260, .freq_end = 180, .vol = 0.06, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.2, .freq = 500, .freq_end = 300, .vol = 0.05, .soft = 0.06 },
};

pub const creak: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.45,
        .freq = 190,
        .freq_end = 150,
        .vol = 0.05,
        .vol_end = 0.02,
        .vibrato_hz = 9,
        .vibrato = 0.05,
        .soft = 0.35,
        .attack = 0.06,
    },
};
pub const ping: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 2350, .freq_end = 2300, .vol = 0.05 },
};

pub const drip: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 2600, .freq_end = 1800, .vol = 0.06 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 3000, .vol = 0.03 },
};
const rumble: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 2.2,
    .freq = 400,
    .freq_end = 80,
    .vol = 0.22,
    .soft = 0.1,
    .attack = 0.15,
};
pub const thunder: []const engine_audio_synth.Segment = &engine_audio_segments.tremolo(
    engine_audio_segments.with(rumble, .{ .vol = 0.16, .soft = 0.07 }),
    4,
    0.5,
);
pub const thunder_near: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.08, .freq = 3000, .freq_end = 1200, .vol = 0.3, .soft = 0.5 },
} ++ engine_audio_segments.tremolo(rumble, 5, 0.5));
