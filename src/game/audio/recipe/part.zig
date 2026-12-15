//! the game's chip timbres the recipes share: relay, ting, spool, gust and the note pitches

const std = @import("std");
const engine_audio_synth = @import("engine:audio/synth.zig");

pub const a5 = 880.0;
pub const c6 = 1046.5;
pub const a6 = 1760.0;
pub const e6 = 1318.5;

pub fn relay(comptime hz: f32, comptime vol: f32) [2]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = 0.004,
            .freq = 5000,
            .vol = vol,
            .vol_end = vol * 0.5,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = 0.012,
            .freq = hz,
            .vol = vol * 0.7,
            .detune = 1758,
            .attack = 0.001,
        },
    };
}
pub fn ting(comptime hz: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = hz,
        .freq_end = hz * 0.99,
        .vol = vol,
        .detune = 1758,
        .attack = 0.001,
    };
}
pub fn spool(
    comptime taps: usize,
    comptime gaps: f32,
    comptime ratio: f32,
    comptime hum: [2]f32,
    comptime vol: [2]f32,
    comptime tap_hz: f32,
    comptime tap_vol: f32,
) [3 * taps]engine_audio_synth.Segment {
    @setEvalBranchQuota(100_000);
    var out: [3 * taps]engine_audio_synth.Segment = undefined;
    var sum: f32 = 0;
    var weight: f32 = 1;
    for (0..taps) |_| {
        sum += weight;
        weight *= ratio;
    }
    var gap = gaps / sum;
    for (0..taps) |k| {
        const start_share = @as(f32, @floatFromInt(k)) / taps;
        const end_share = @as(f32, @floatFromInt(k + 1)) / taps;
        const tap = relay(tap_hz * std.math.pow(f32, 2, start_share * 0.25), tap_vol);
        out[3 * k] = tap[0];
        out[3 * k + 1] = tap[1];
        out[3 * k + 2] = .{
            .wave = .triangle,
            .dur = gap,
            .freq = hum[0] * std.math.pow(f32, hum[1] / hum[0], start_share),
            .freq_end = hum[0] * std.math.pow(f32, hum[1] / hum[0], end_share),
            .vol = vol[0] + (vol[1] - vol[0]) * start_share,
            .vol_end = vol[0] + (vol[1] - vol[0]) * end_share,
            .detune = 1758,
            .soft = 0.5,
            .attack = 0.004,
        };
        gap *= ratio;
    }
    return out;
}

pub fn gust(
    comptime hz: f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime vol_end: f32,
) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = 100,
        .vol = vol,
        .vol_end = vol_end,
        .breath = 1,
        .formants = .{ hz, hz * 1.6 },
        .formant_q = 2.5,
        .attack = 0.004,
    };
}
