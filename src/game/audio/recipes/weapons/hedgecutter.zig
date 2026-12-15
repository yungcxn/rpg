//! chip recipes of the Hedgecutter's hedge wall: the brambles bursting up, a thorn snag, withering

const engine_audio_synth = @import("engine:audio/synth.zig");

// soil breaks, the canes whip up scratching, two tips snap taut
pub const hedge_rise: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 1400, .freq_end = 700, .vol = 0.3, .vol_end = 0.18 },
    .{
        .wave = .noise,
        .dur = 0.11,
        .freq = 2200,
        .freq_end = 5600,
        .vol = 0.12,
        .vol_end = 0.24,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.012, .freq = 9000, .vol = 0.26, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.01, .freq = 7600, .vol = 0.18, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4000, .freq_end = 2500, .vol = 0.06, .soft = 0.6 },
};

// thorns rake a mob's shell: a rasp under a tearing hiss
pub const thorn_snag: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 10000, .vol = 0.3, .attack = 0.0008 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.09,
        .freq = 190,
        .freq_end = 150,
        .vol = 0.16,
        .vol_end = 0.06,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 6200,
        .freq_end = 3000,
        .vol = 0.2,
        .vol_end = 0.03,
        .soft = 0.4,
    },
};

// the canes dry and crackle, fainter and further apart
pub const hedge_wither: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.05, .freq = 6000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 5200, .vol = 0.1, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 5200, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 4600, .vol = 0.08, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.08, .freq = 4600, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 4000, .vol = 0.06, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.11, .freq = 4000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 3400, .vol = 0.04, .soft = 0.4 },
};
