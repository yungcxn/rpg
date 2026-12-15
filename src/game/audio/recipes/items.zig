//! chip recipes of the bag's items: Scare 'em's flare, Slowheal's cork, Ragebait's drop and swat

const engine_audio_synth = @import("engine:audio/synth.zig");

// Scare 'em struck: a scratch of the cap, the flare catching with a burst, a short sizzle
// settling (kept short: the user finds fire sounds overused)
pub const flare_strike: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.28, .vol_end = 0.1 },
    .{ .wave = .noise, .dur = 0.025, .freq = 5200, .vol = 0.1, .vol_end = 0.05 },
    .{ .wave = .noise, .dur = 0.07, .freq = 3000, .freq_end = 4800, .vol = 0.4, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.3, .freq = 4200, .vol = 0.22, .soft = 0.55 },
};
// Slowheal uncorked: a pop, a gulp, then a soft open fifth that lingers
pub const slowheal: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.02, .freq = 900, .freq_end = 500, .vol = 0.3 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 220, .vol = 0 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 220, .freq_end = 330, .vol = 0.35, .vol_end = 0.2 },
    .{
        .wave = .triangle,
        .dur = 0.26,
        .freq = 1320,
        .vol = 0.13,
        .detune = 702,
        .vibrato_hz = 6,
        .vibrato = 0.006,
        .attack = 0.03,
    },
};
// Ragebait set down: a wet thud, a squelch, a slick tail
pub const bait_drop: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 160, .freq_end = 90, .vol = 0.45, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.07, .freq = 2600, .freq_end = 1400, .vol = 0.2, .soft = 0.35 },
    .{ .wave = .noise, .dur = 0.12, .freq = 2000, .vol = 0.09, .soft = 0.25 },
};
// a mob's blow slaps the bait: a wet smack, a short squelch, quieter than its drop
pub const bait_swat: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3800, .freq_end = 2200, .vol = 0.29, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 130, .freq_end = 80, .vol = 0.36, .vol_end = 0.18 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .freq_end = 1100, .vol = 0.1, .soft = 0.25 },
};
