//! chip recipes of the banger: hiss, bang and their parts

const std = @import("std");
const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn pressure(comptime n: usize, comptime seconds: f32, comptime r: f32, comptime tick_hz: f32) [
    3 * n
]engine_audio_synth.Segment {
    var out: [3 * n]engine_audio_synth.Segment = undefined;
    var gap = seconds * (1 - r) / (1 - std.math.pow(f32, r, n));
    for (0..n) |k| {
        const from = @as(f32, @floatFromInt(k)) / n;
        const to = @as(f32, @floatFromInt(k + 1)) / n;
        const band = 1500 * std.math.pow(f32, 2, from);
        out[3 * k] = parts.gust(band, gap, 0.035 + 0.15 * from, 0.035 + 0.15 * to);
        out[3 * k + 1 ..][0..2].* = parts.relay(tick_hz, 0.3);
        gap *= r;
    }
    return out;
}
pub const banger_hiss: []const engine_audio_synth.Segment = &(pressure(
    6,
    0.854,
    0.78,
    480,
) ++ [_]engine_audio_synth.Segment{engine_audio_segments.rest(0.05)});

pub const banger_bang: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 12000, .vol = 0.5, .vol_end = 0.45, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 2800,
        .freq_end = 1100,
        .vol = 0.5,
        .vol_end = 0.14,
        .soft = 0.5,
    },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 140,
        .freq_end = 75,
        .vol = 0.5,
        .detune = 1758,
        .attack = 0.002,
    },
    .{
        .wave = .triangle,
        .dur = 0.3,
        .freq = 265,
        .freq_end = 258,
        .vol = 0.31,
        .vol_end = 0.11,
        .detune = 1758,
        .vibrato_hz = 6,
        .vibrato = 0.003,
    },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 258,
        .freq_end = 255,
        .vol = 0.11,
        .detune = 1758,
        .vibrato_hz = 6,
        .vibrato = 0.003,
    },
};

pub const banger_vent: []const engine_audio_synth.Segment = &(engine_audio_segments.tremolo(
    parts.gust(3000, 0.2, 0.13, 0.09),
    26,
    0.7,
) ++
    engine_audio_segments.tremolo(parts.gust(2400, 0.2, 0.09, 0.055), 17, 0.7) ++
    engine_audio_segments.tremolo(parts.gust(1900, 0.24, 0.055, 0.02), 9, 0.7) ++
    parts.relay(420, 0.3));

pub const banger_kick: []const engine_audio_synth.Segment =
    &(parts.relay(300, 0.38) ++ [_]engine_audio_synth.Segment{
        engine_audio_segments.rest(0.06),
    } ++ parts.relay(300, 0.38) ++
        [_]engine_audio_synth.Segment{engine_audio_segments.rest(0.05)} ++ parts.relay(
        300,
        0.42,
    ) ++ [_]engine_audio_synth.Segment{
        engine_audio_segments.rest(0.03),
        parts.gust(2000, 0.07, 0.03, 0.12),
    });
pub const banger_stomp: []const engine_audio_synth.Segment = &[_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.004, .freq = 7000, .vol = 0.42, .soft = 0.6, .attack = 0.001 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 130, .freq_end = 78, .vol = 0.5, .detune = 1758 },
    parts.ting(930, 0.11),
};

pub const banger_ring: []const engine_audio_synth.Segment = &[_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.4, .vol_end = 0.3, .attack = 0.001 },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 3500,
        .freq_end = 1200,
        .vol = 0.3,
        .vol_end = 0.1,
        .soft = 0.45,
    },
    .{ .wave = .triangle, .dur = 0.14, .freq = 120, .freq_end = 58, .vol = 0.5, .detune = 1758 },
    .{ .wave = .triangle, .dur = 0.22, .freq = 190, .vol = 0.24, .vol_end = 0.16, .detune = 1758 },
    .{ .wave = .triangle, .dur = 0.4, .freq = 188, .freq_end = 184, .vol = 0.16, .detune = 35 },
    engine_audio_segments.rest(0.02),
    parts.ting(2050, 0.05),
    parts.ting(1720, 0.035),
};
