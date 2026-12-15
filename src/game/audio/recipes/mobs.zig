//! chip recipes of the mobs: beeps, whines and their parts

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

pub const mob_beep: []const engine_audio_synth.Segment =
    &(parts.relay(1500, 0.373) ++ [_]engine_audio_synth.Segment{
        engine_audio_segments.rest(0.025),
        .{
            .wave = .noise,
            .dur = 0.08,
            .freq = 3200,
            .freq_end = 4200,
            .vol = 0.05,
            .vol_end = 0.249,
            .soft = 0.3,
            .attack = 0.03,
        },
    } ++ parts.relay(2200, 0.348));
pub const mob_whine: []const engine_audio_synth.Segment =
    &parts.spool(8, 0.30, 0.8, .{ 170, 215 }, .{ 0.097, 0.227 }, 900, 0.276);
pub const mob_lunge: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.004, .freq = 8000, .vol = 0.277, .soft = 0.7, .attack = 0.001 },
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 5200,
        .freq_end = 3600,
        .vol = 0.203,
        .vol_end = 0.028,
        .soft = 0.35,
    },
    .{ .wave = .triangle, .dur = 0.06, .freq = 190, .freq_end = 120, .vol = 0.221, .detune = 1758 },
});
pub const clank: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 6000, .vol = 0.22, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.16,
        .freq = 900,
        .freq_end = 850,
        .vol = 0.14,
        .detune = 35,
    },
};
pub const clank_heavy: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 4000, .vol = 0.26, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.24,
        .freq = 520,
        .freq_end = 480,
        .vol = 0.16,
        .detune = 40,
    },
};
// a mob's blow lands on another: the crack of two shells, a dull body thud, two plates
// ringing against each other a little out of tune
pub const mob_clash: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 5000, .vol = 0.2, .soft = 0.55 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 150, .freq_end = 85, .vol = 0.36, .vol_end = 0.18 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.22,
        .freq = 610,
        .freq_end = 560,
        .vol = 0.115,
        .detune = 95,
    },
};
pub const sizzle_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.1, .freq = 13000, .freq_end = 7000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.12, .freq = 300, .freq_end = 180, .vol = 0.08 },
};
pub const scrap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 5000, .vol = 0.15, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.04, .freq = 5000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4000, .vol = 0.1, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.03, .freq = 3000, .vol = 0.07, .soft = 0.6 },
};
pub const mob_down: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 12000, .freq_end = 5000, .vol = 0.2, .soft = 0.6 },
    .{ .wave = .pulse, .duty = 0.5, .dur = 0.3, .freq = 900, .freq_end = 80, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.15, .freq = 2000, .freq_end = 300, .vol = 0.2, .soft = 0.25 },
};
