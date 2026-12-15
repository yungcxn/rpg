//! chip recipes of the pigeonhole: the catch, the filing shuffle and the jam

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

// the tongs bite shut on the thing: a dry double clack, then the bell's one ding
pub const pigeon_catch: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 3800,
        .freq_end = 2200,
        .vol = 0.5,
        .vol_end = 0.01,
        .attack = 0.004,
    },
    engine_audio_segments.rest(0.04),
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 3200,
        .freq_end = 1800,
        .vol = 0.45,
        .vol_end = 0.01,
        .attack = 0.004,
    },
    .{
        .wave = .triangle,
        .dur = 0.32,
        .freq = 1760,
        .freq_end = 1740,
        .vol = 0.3,
        .vol_end = 0.005,
        .attack = 0.005,
    },
};

// paper and card slid into a slot: three soft brushes and the drum's notch clicking round
pub const pigeon_file: []const engine_audio_synth.Segment = &.{
    parts.gust(2400, 0.07, 0.18, 0.05),
    engine_audio_segments.rest(0.03),
    parts.gust(2800, 0.06, 0.16, 0.04),
    engine_audio_segments.rest(0.02),
    parts.gust(2100, 0.09, 0.2, 0.03),
    .{
        .wave = .pulse,
        .dur = 0.02,
        .freq = 900,
        .freq_end = 700,
        .vol = 0.25,
        .vol_end = 0.01,
        .attack = 0.004,
    },
    engine_audio_segments.rest(0.05),
    .{
        .wave = .pulse,
        .dur = 0.02,
        .freq = 850,
        .freq_end = 650,
        .vol = 0.22,
        .vol_end = 0.01,
        .attack = 0.004,
    },
};

// the tongs wrenched on a mob too big to file: a crunch, then a sprung rattle
pub const pigeon_jam: []const engine_audio_synth.Segment = &.{
    parts.gust(1400, 0.1, 0.5, 0.12),
    parts.gust(3200, 0.12, 0.15, 0.02),
    .{
        .wave = .triangle,
        .dur = 0.25,
        .freq = 420,
        .freq_end = 300,
        .vol = 0.22,
        .vol_end = 0.005,
        .attack = 0.005,
    },
};
