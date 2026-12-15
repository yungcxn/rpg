//! chip recipes of the Bridgebreaker's blade levels: girder rivets, the truss's lattice, the span

const engine_audio_synth = @import("engine:audio/synth.zig");

// 1 the girder: a rivet head struck, a sharp pop and a hard plate ring
pub const bridge_rivet: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.004, .freq = 10000, .vol = 0.25, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.16,
        .freq = 1180,
        .freq_end = 1170,
        .vol = 0.2,
        .detune = 1758,
        .attack = 0.001,
    },
};
// 2 the truss: air hoots through its open lattice
pub const bridge_truss_hoot: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 9000,
        .vol = 0.03,
        .vol_end = 0.4,
        .formants = .{ 900, 1350 },
        .formant_q = 6,
    },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 9000,
        .vol = 0.4,
        .formants = .{ 820, 1230 },
        .formant_q = 6,
    },
};
// the lattice takes the blow and rings hollow, its bars beating out of tune
pub const bridge_truss_ring: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.22, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.3,
        .freq = 640,
        .freq_end = 630,
        .vol = 0.24,
        .detune = 1758,
        .vibrato_hz = 5,
        .vibrato = 0.004,
        .attack = 0.001,
    },
};
// 3 the painted span: its steel groans under the weight hauled round
pub const bridge_span_groan: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.08,
        .freq = 170,
        .freq_end = 185,
        .vol = 0.088,
        .vol_end = 0.44,
        .vibrato_hz = 7,
        .vibrato = 0.03,
        .detune = 25,
        .attack = 0.02,
    },
    .{
        .wave = .triangle,
        .dur = 0.14,
        .freq = 185,
        .freq_end = 150,
        .vol = 0.44,
        .vibrato_hz = 7,
        .vibrato = 0.03,
        .detune = 25,
    },
};
// the span comes down: a crack, a deep boom, flakes of old paint ticking off after
pub const bridge_span_boom: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 4000, .vol = 0.336, .attack = 0.001 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 150, .freq_end = 95, .vol = 0.403, .detune = 20 },
    .{ .wave = .noise, .dur = 0.004, .freq = 8000, .vol = 0.157 },
    .{ .wave = .noise, .dur = 0.02, .freq = 8000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.004, .freq = 7000, .vol = 0.134 },
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.004, .freq = 8800, .vol = 0.112 },
    .{ .wave = .noise, .dur = 0.025, .freq = 8800, .vol = 0 },
    .{ .wave = .noise, .dur = 0.004, .freq = 6400, .vol = 0.078 },
};
