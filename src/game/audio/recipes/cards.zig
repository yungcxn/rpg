//! chip recipes of the worn cards: Slow Soul's break, Homesick's freeze, rewind and snap

const engine_audio_synth = @import("engine:audio/synth.zig");

// Slow Soul's afterimage taking the hit: a hollow knock, a glassy crack, the image breathed out
pub const soul_break: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.02, .freq = 330, .freq_end = 220, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 2600, .vol = 0.3, .vol_end = 0.12, .soft = 0.3 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 1320, .freq_end = 1180, .vol = 0.18 },
    .{ .wave = .noise, .dur = 0.18, .freq = 1800, .freq_end = 900, .vol = 0.12, .soft = 0.5 },
};
// Homesick's freeze, a tape stop: a hiss cut short, then a hum sinking away as it slows;
// lasts the freeze's beat (systems/cards/worn.zig checks)
pub const home_freeze: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3200, .freq_end = 1800, .vol = 0.14, .vol_end = 0.07 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.1,
        .freq = 330,
        .freq_end = 200,
        .vol = 0.2,
        .vol_end = 0.18,
        .detune = 14,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.12,
        .freq = 200,
        .freq_end = 45,
        .vol = 0.18,
        .vol_end = 0.03,
        .detune = 14,
    },
};
// Homesick's rewind, the tape wound back: a warbling chatter rising as the line speeds home;
// lasts the trace (systems/cards/worn.zig checks)
pub const home_rewind: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.2,
        .freq = 170,
        .freq_end = 400,
        .vol = 0.04,
        .vol_end = 0.12,
        .vibrato_hz = 20,
        .vibrato = 0.18,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.2,
        .freq = 400,
        .freq_end = 1050,
        .vol = 0.12,
        .vol_end = 0.16,
        .vibrato_hz = 30,
        .vibrato = 0.18,
    },
};
// Homesick's set down at home: the body landing, a puff of dust
pub const home_snap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.06, .freq = 1400, .vol = 0.12, .soft = 0.5 },
};
