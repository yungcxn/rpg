//! chip recipes of the player's body: footsteps by ground, roll and hop, hurt, eat, lift and throw

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("parts.zig");

pub const step: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 5200, .freq_end = 2600, .vol = 0.22, .soft = 0.25 },
};
pub const step_b: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.045, .freq = 4700, .freq_end = 2350, .vol = 0.22, .soft = 0.25 },
};
pub const step_path: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0.12, .soft = 0.4 },
};
pub const step_path_b: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 6200, .vol = 0.2, .vol_end = 0.12, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3100, .vol = 0.12, .soft = 0.4 },
};
pub const step_sand: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .freq_end = 6000, .vol = 0.1, .soft = 0.35 },
};
pub const step_sand_b: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 8200, .freq_end = 5500, .vol = 0.1, .soft = 0.35 },
};
pub const step_wood: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 2000, .vol = 0.06, .soft = 0.3 },
};
pub const step_wood_b: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 140, .vol = 0.4, .detune = 30 },
    .{ .wave = .noise, .dur = 0.02, .freq = 1800, .vol = 0.06, .soft = 0.3 },
};
pub const roll: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.07, .freq = 900, .freq_end = 2400, .vol = 0.05, .vol_end = 0.3 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2400, .freq_end = 600, .vol = 0.3 },
};
pub const hop: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.08, .freq = 400, .freq_end = 700, .vol = 0.3, .vol_end = 0.3 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 700, .freq_end = 300, .vol = 0.3 },
};
pub const step_wet: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 900, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 200, .freq_end = 150, .vol = 0.06, .soft = 0.5 },
};
pub const step_wet_b: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 1300, .freq_end = 800, .vol = 0.12, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 180, .freq_end = 140, .vol = 0.06, .soft = 0.5 },
};
pub const pickup: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = parts.c6, .vol = 0.45, .vol_end = 0.32 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.24, .freq = parts.c6 * 1.335, .vol = 0.32 },
};
pub const hurt: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.03,
        .freq = 900,
        .freq_end = 300,
        .vol = 0.35,
        .vol_end = 0.3,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 2000, .freq_end = 200, .vol = 0.3 },
};
pub const eat: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 3500, .vol = 0.2 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3500, .vol = 0 },
    .{ .wave = .noise, .dur = 0.04, .freq = 3000, .vol = 0.2 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.12, .freq = 660, .freq_end = 1320, .vol = 0.25 },
};
pub const respawn: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 440, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.08, .freq = 660, .vol = 0.25, .vol_end = 0.25 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.2, .freq = 880, .vol = 0.25 },
};
pub const lift: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 330, .freq_end = 520, .vol = 0.25 },
};
pub const throw: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.09, .freq = 1200, .freq_end = 3000, .vol = 0.05, .vol_end = 0.18 },
};
pub const thud: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.1, .freq = 110, .freq_end = 55, .vol = 0.5 },
    .{ .wave = .noise, .dur = 0.05, .freq = 900, .vol = 0.15 },
};
pub const tired: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 700,
        .vol = 0.08,
        .soft = 0.15,
        .attack = 0.02,
    },
};
