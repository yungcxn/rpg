//! chip recipes of the interface: pages, the bag, refusals, hearts, level ups, skill tree, cards

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("parts.zig");

pub const page: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 660, .freq_end = 990, .vol = 0.4 },
};
pub const bag_open: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = parts.a5, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = parts.e6, .vol = 0.22 },
};
pub const bag_close: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.04, .freq = parts.e6, .vol = 0.22, .vol_end = 0.22 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.07, .freq = parts.a5, .vol = 0.22 },
};
pub const switch_item: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = parts.a6, .vol = 0.2, .vol_end = 0.2 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1320, .vol = 0.2 },
};
pub const clunk: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 70, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .vol = 0.12 },
};
pub const heart_piece: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.07, .freq = parts.c6, .vol = 0.4, .vol_end = 0.3 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.07,
        .freq = parts.c6 * 1.26,
        .vol = 0.4,
        .vol_end = 0.3,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.07,
        .freq = parts.c6 * 1.5,
        .vol = 0.4,
        .vol_end = 0.3,
    },
    .{ .wave = .triangle, .dur = 0.3, .freq = parts.c6 * 2, .vol = 0.35 },
};
pub const level_up: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.3,
        .freq = 1800,
        .freq_end = 4800,
        .vol = 0.08,
        .vol_end = 0.3,
        .soft = 0.5,
    },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 180,
        .freq_end = 330,
        .vol = 0.3,
        .vol_end = 0.4,
        .detune = 12,
    },
    .{ .wave = .noise, .dur = 0.012, .freq = 4500, .vol = 0.45, .soft = 0.8 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.025,
        .freq = 620,
        .freq_end = 300,
        .vol = 0.45,
        .vol_end = 0.35,
    },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 1318.5,
        .freq_end = 2637,
        .vol = 0.45,
        .vol_end = 0.42,
        .detune = 10,
    },
    .{
        .wave = .triangle,
        .dur = 0.24,
        .freq = 2637,
        .freq_end = 4186,
        .vol = 0.42,
        .vibrato_hz = 14,
        .vibrato = 0.008,
        .detune = 14,
    },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.18, .freq = 3136, .vol = 0.16 },
};
pub const skilltree_knock: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 170, .freq_end = 110, .vol = 0.45 },
    .{ .wave = .noise, .dur = 0.03, .freq = 1400, .vol = 0.3, .soft = 0.5 },
};
pub const skilltree_rise: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.4,
        .freq = 130,
        .freq_end = 260,
        .vol = 0.3,
        .vol_end = 0.36,
        .detune = 8,
    },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.1, .freq = 523, .vol = 0.11 },
};
pub const skilltree_breath: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 600,
        .freq_end = 1100,
        .vol = 0.03,
        .vol_end = 0.2,
        .soft = 0.25,
        .attack = 0.02,
    },
    .{ .wave = .noise, .dur = 0.2, .freq = 1100, .freq_end = 700, .vol = 0.2, .soft = 0.25 },
};
pub const sleeve_crinkle: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.018, .freq = 5200, .vol = 0.2, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.012, .freq = 3400, .vol = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.022, .freq = 6100, .vol = 0.24, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.014, .freq = 2900, .vol = 0.1, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4700, .vol = 0.18, .vol_end = 0.02, .soft = 0.4 },
};
pub const card_snap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.012, .freq = 2400, .freq_end = 1500, .vol = 0.4 },
    .{ .wave = .noise, .dur = 0.025, .freq = 3000, .vol = 0.3, .vol_end = 0.02, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 260, .freq_end = 180, .vol = 0.3, .vol_end = 0.02 },
};
