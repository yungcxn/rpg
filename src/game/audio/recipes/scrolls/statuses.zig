//! chip recipes of the scrolls' statuses: a burning mob's crackle, a charged mob's zap

const engine_audio_synth = @import("engine:audio/synth.zig");

// flames lick a shell: a soft roar under two dry pops
pub const burn_crackle: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 900, .freq_end = 1300, .vol = 0.03, .vol_end = 0.09 },
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.1, .vol_end = 0.11, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1200, .vol = 0.08, .vol_end = 0.07 },
    .{ .wave = .noise, .dur = 0.008, .freq = 5000, .vol = 0.08, .vol_end = 0.09, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1000, .freq_end = 700, .vol = 0.06, .vol_end = 0.01 },
};

// the arc jumps: a sharp crack, a fizzing buzz that dies fast
pub const charge_zap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 15000, .vol = 0.36, .attack = 0.0005 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.06,
        .freq = 120,
        .freq_end = 95,
        .vol = 0.2,
        .vol_end = 0.1,
        .detune = 1902,
    },
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 8000,
        .freq_end = 4000,
        .vol = 0.14,
        .vol_end = 0.02,
        .soft = 0.2,
    },
};
