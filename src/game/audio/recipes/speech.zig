//! chip recipes of the speakers' vowels, stops, hums and chirps

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

pub const voice_hz = 659.3;
fn vowel(
    comptime duty: f32,
    comptime duty_end: f32,
    comptime pitch_scale: f32,
    comptime volume: f32,
) engine_audio_synth.Segment {
    const pitch = voice_hz * pitch_scale;
    return .{
        .wave = .pulse,
        .duty = duty,
        .duty_end = duty_end,
        .dur = 0.028,
        .freq = pitch,
        .freq_end = pitch * 0.97,
        .vol = volume,
        .vol_end = volume * 0.6,
        .attack = 0.004,
    };
}
pub const voice_a: []const engine_audio_synth.Segment = &.{vowel(0.5, 0.25, 1, 0.18)};
pub const voice_e: []const engine_audio_synth.Segment = &.{vowel(0.25, 0.25, 1.03, 0.2)};
pub const voice_i: []const engine_audio_synth.Segment = &.{vowel(0.125, 0.125, 1.12, 0.24)};
pub const voice_o: []const engine_audio_synth.Segment = &.{
    engine_audio_segments.with(vowel(0.5, 0.5, 0.97, 0.22), .{ .soft = 0.45 }),
};
pub const voice_u: []const engine_audio_synth.Segment = &.{
    engine_audio_segments.with(vowel(0.5, 0.5, 1.06, 0.3), .{ .wave = .triangle }),
};
pub const voice_stop: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 9000, .vol = 0.16, .vol_end = 0.1, .attack = 0.001 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.01, .freq = voice_hz * 0.9, .vol = 0.1 },
};
pub const voice_hiss: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.016, .freq = 14000, .vol = 0.09, .vol_end = 0.02, .soft = 0.45 },
};
pub const voice_hum: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.018, .freq = voice_hz * 0.84, .vol = 0.22, .vol_end = 0.1 },
};
pub const chirp: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.011,
        .freq = parts.a6,
        .vol = 0.22,
        .vol_end = 0.14,
    },
};
pub const chirp_static: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.011, .freq = 16000, .vol = 0.14, .vol_end = 0.07 },
};
pub const dish_tone: []const engine_audio_synth.Segment = &.{.{
    .wave = .triangle,
    .dur = 0.03,
    .freq = parts.c6,
    .vol = 0.26,
    .vol_end = 0.12,
    .vibrato_hz = 12,
    .vibrato = 0.03,
    .attack = 0.004,
}};
pub const dish_hiss: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.07, .vol_end = 0.02, .soft = 0.35 },
};
pub const read: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 2200, .vol = 0.14, .vol_end = 0.03, .soft = 0.5 },
};
