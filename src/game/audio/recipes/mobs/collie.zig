//! chip recipes of the collie: whistle and tell

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn reed(
    comptime hz: f32,
    comptime hz_end: f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime vol_end: f32,
    comptime attack: f32,
) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz_end,
        .vol = vol,
        .vol_end = vol_end,
        .detune = 9,
        .vibrato_hz = 5,
        .vibrato = 0.008,
        .breath = 0.3,
        .formants = .{ hz_end, hz_end * 3 },
        .formant_q = 8,
        .chest = 0.15,
        .attack = attack,
    };
}

pub const collie_whistle: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 5000, .vol = 0.06, .vol_end = 0.1, .soft = 0.5 },
    reed(1150, 1165, 0.15, 0.02, 0.22, 0.012),
    reed(1450, 1440, 0.17, 0.22, 0.16, 0.006),
    parts.gust(2800, 0.068, 0.12, 0),
};

fn shiver(comptime hz: f32, comptime vol: f32) [3]engine_audio_synth.Segment {
    return parts.relay(hz, vol) ++ [1]engine_audio_synth.Segment{engine_audio_segments.rest(0.014)};
}
pub const collie_tell: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    parts.gust(3200, 0.07, 0.08, 0.01),
} ++
    shiver(1100, 0.09) ++ shiver(1150, 0.12) ++ shiver(1200, 0.16) ++ shiver(1260, 0.19) ++
    shiver(1320, 0.23) ++ shiver(1380, 0.26) ++ [_]engine_audio_synth.Segment{
    engine_audio_segments.rest(0.03),
} ++ parts.relay(650, 0.35));

pub const collie_snap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.003, .freq = 9500, .vol = 0.45, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.045,
        .freq = 1250,
        .freq_end = 1180,
        .vol = 0.38,
        .vol_end = 0.04,
        .detune = 1758,
        .attack = 0.001,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 4200, .freq_end = 2200, .vol = 0.14, .soft = 0.4 },
};

fn chuff(comptime vol: f32, comptime hz: f32) engine_audio_synth.Segment {
    return parts.gust(hz, 0.04, vol, vol * 0.25);
}
pub const collie_gather: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    chuff(0.10, 1800),
    engine_audio_segments.rest(0.06),
    chuff(0.13, 1950),
    engine_audio_segments.rest(0.05),
    chuff(0.16, 2100),
    engine_audio_segments.rest(0.04),
    chuff(0.19, 2250),
    engine_audio_segments.rest(0.03),
    chuff(0.21, 2400),
} ++ parts.relay(750, 0.4));

fn hoof(comptime hz: f32, comptime vol: f32) [3]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = 0.004,
            .freq = 5000,
            .vol = vol * 0.6,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = 0.02,
            .freq = hz,
            .freq_end = hz * 0.7,
            .vol = vol,
            .detune = 1758,
            .attack = 0.001,
        },
        engine_audio_segments.rest(0.026),
    };
}
pub const collie_gallop: []const engine_audio_synth.Segment = &(hoof(
    200,
    0.28,
) ++ hoof(155, 0.22) ++ hoof(200, 0.28) ++
    hoof(155, 0.22) ++ hoof(200, 0.28) ++ hoof(155, 0.22) ++ [_]engine_audio_synth.Segment{
    parts.gust(2400, 0.033, 0.12, 0),
});

fn trot(comptime hz: f32) []const engine_audio_synth.Segment {
    return &.{
        .{ .wave = .noise, .dur = 0.004, .freq = 6500, .vol = 0.17, .soft = 0.7, .attack = 0.001 },
        .{
            .wave = .triangle,
            .dur = 0.024,
            .freq = hz,
            .freq_end = hz * 0.7,
            .vol = 0.23,
            .detune = 1758,
            .attack = 0.001,
        },
    };
}
pub const collie_trot = trot(220);
pub const collie_trot_b = trot(196);
