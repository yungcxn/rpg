//! chip recipes of A Billion Volt, the thunder scroll: the strike called, the charge full

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

// the strike is called: the air crackles and hums rising toward the beat it comes down
pub const strike_call: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.22,
        .freq = 180,
        .freq_end = 420,
        .vol = 0.03,
        .vol_end = 0.12,
        .detune = 1902,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 7000, .freq_end = 9000, .vol = 0.1, .vol_end = 0.02 },
};

// the charge is full: a quick electric whine up to a bright tick
pub const thunder_ready: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.07,
        .freq = 600,
        .freq_end = 1500,
        .vol = 0.04,
        .vol_end = 0.12,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 11000, .vol = 0.12, .vol_end = 0.02, .soft = 0.2 },
};

// the called strike lands right there: a ripping crack, a slam of a boom, then the thunder rolls
// away low for a long while, swelling and fading as real thunder does (the user 2026-12-09: "way
// more exaggerated and a thunder sound")
pub const lightning_strike: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.004,
        .freq = 16000,
        .vol = 0.45,
        .vol_end = 0.42,
        .attack = 0.0005,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 9000, .freq_end = 2500, .vol = 0.42, .vol_end = 0.05 },
    .{ .wave = .triangle, .dur = 0.02, .freq = 70, .vol = 0.05, .vol_end = 0.45 },
    .{ .wave = .triangle, .dur = 0.22, .freq = 70, .freq_end = 42, .vol = 0.45, .vol_end = 0.2 },
} ++ engine_audio_segments.tremolo(.{
    .wave = .triangle,
    .dur = 0.7,
    .freq = 46,
    .freq_end = 34,
    .vol = 0.2,
    .vol_end = 0.16,
}, 7, 0.6) ++ engine_audio_segments.tremolo(.{
    .wave = .triangle,
    .dur = 0.8,
    .freq = 38,
    .freq_end = 30,
    .vol = 0.16,
    .vol_end = 0,
}, 4, 0.5));

// a forked bolt leaves the hands: a sharp crackle with a buzzing tail
pub const fork_crackle: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.004, .freq = 14000, .vol = 0.3, .vol_end = 0.26, .attack = 0.0005 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.08,
        .freq = 220,
        .freq_end = 180,
        .vol = 0.18,
        .vol_end = 0.06,
        .detune = 1902,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .freq_end = 5000, .vol = 0.1, .vol_end = 0.01 },
};
