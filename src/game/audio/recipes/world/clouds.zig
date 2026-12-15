//! chip recipes of the clouds: chaff thrown off a cut, a nose catching scent, a lock in chaff

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

// dry stalks giving way under the blade: a papery whisk, two small snaps in it
pub const chaff_whisk: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .vol = 0.02, .vol_end = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 8200, .freq_end = 7000, .vol = 0.12, .vol_end = 0.06 },
    .{ .wave = .noise, .dur = 0.012, .freq = 11000, .vol = 0.06, .vol_end = 0.1, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 7000, .freq_end = 5200, .vol = 0.1, .vol_end = 0.04 },
    .{ .wave = .noise, .dur = 0.06, .freq = 5200, .vol = 0.04, .vol_end = 0, .soft = 0.5 },
};

// an intake drawing twice through its grille: a mob's sniff, the second draw shorter
pub const sniff: []const engine_audio_synth.Segment = &.{
    parts.gust(1900, 0.07, 0.01, 0.1),
    parts.gust(2100, 0.02, 0.1, 0.02),
    engine_audio_segments.rest(0.045),
    parts.gust(2000, 0.05, 0.01, 0.08),
    parts.gust(2200, 0.03, 0.08, 0),
};

// a rangefinder's lock losing its echo in chaff: a soft burst of static, ticking apart
pub const lock_scatter: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 12000, .vol = 0.01, .vol_end = 0.09, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.02, .freq = 12000, .vol = 0.09, .vol_end = 0.02, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.008, .freq = 10000, .vol = 0.02, .vol_end = 0.08, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.03, .freq = 10000, .vol = 0.08, .vol_end = 0.01, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.01, .freq = 8000, .vol = 0.01, .vol_end = 0.06, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 8000, .vol = 0.06, .vol_end = 0, .soft = 0.5 },
};
