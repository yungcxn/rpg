//! chip recipes of the crab: skitters and clamps

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn skitter(comptime hz: f32, comptime gap: f32) []const engine_audio_synth.Segment {
    const tap: engine_audio_synth.Segment = .{
        .wave = .noise,
        .dur = 0.006,
        .freq = hz,
        .vol = 0.16,
        .vol_end = 0.04,
        .soft = 0.7,
        .attack = 0.002,
    };
    return &.{
        tap,
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.008, .freq = hz / 3, .vol = 0.05 },
        .{ .wave = .noise, .dur = gap, .freq = hz, .vol = 0 },
        engine_audio_segments.with(tap, .{ .freq = hz * 0.85, .vol = 0.12, .vol_end = 0.03 }),
    };
}
pub const crab_skitter = skitter(9000, 0.018);
pub const crab_skitter_b = skitter(8300, 0.021);

fn clack(comptime pitch_scale: f32, comptime volume_scale: f32) []const engine_audio_synth.Segment {
    return &.{
        .{
            .wave = .noise,
            .dur = 0.006,
            .freq = 11000,
            .vol = 0.3 * volume_scale,
            .vol_end = 0.22 * volume_scale,
            .attack = 0.0015,
        },
        .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = 0.05,
            .freq = 1150 * pitch_scale,
            .freq_end = 760 * pitch_scale,
            .vol = 0.24 * volume_scale,
            .vol_end = 0.05 * volume_scale,
            .detune = 40,
            .attack = 0.002,
        },
        .{ .wave = .noise, .dur = 0.03, .freq = 3200, .freq_end = 1600, .vol = 0.05, .soft = 0.5 },
    };
}
pub const crab_clack = clack(1, 0.86);
pub const crab_clack_b = clack(1.19, 0.97);

pub const crab_spin_windup = 14.0 / 60.0;
pub const crab_spin_active = 16.0 / 60.0;
const whirr_up: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.125,
    .duty_end = 0.25,
    .dur = crab_spin_windup,
    .freq = 110,
    .freq_end = 250,
    .vol = 0.04,
    .vol_end = 0.11,
    .detune = 30,
    .soft = 0.5,
    .attack = 0.04,
};
const whirr_spin: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = crab_spin_active,
    .freq = 2600,
    .freq_end = 3000,
    .vol = 0.145,
    .vol_end = 0.145,
    .soft = 0.4,
};
const whirr_down: engine_audio_synth.Segment = engine_audio_segments.with(
    whirr_spin,
    .{ .dur = 0.25, .freq = 3000, .freq_end = 1200 },
);
pub const crab_whirr: []const engine_audio_synth.Segment =
    &(engine_audio_segments.tremolo(whirr_up, 12, 0.5) ++ engine_audio_segments.tremolo(
        whirr_spin,
        30,
        0.6,
    ) ++
        engine_audio_segments.tremolo(
            engine_audio_segments.with(whirr_down, .{ .vol = 0.13, .vol_end = 0 }),
            20,
            0.5,
        ));

const shell: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = 0.2,
    .freq = 1180,
    .vol = 0.16,
    .detune = 1758,
};
pub const crab_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 9000, .vol = 0.16, .soft = 0.7 },
    engine_audio_segments.with(shell, .{ .freq_end = 1170, .vibrato_hz = 7, .vibrato = 0.003 }),
};
pub const crab_cap_lands = 20.0 / 60.0;
const cap_pop = [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.01, .freq = 5000, .vol = 0.17, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 600, .freq_end = 1180, .vol = 0.1 },
};
fn wobble(comptime dur: f32, comptime hz: f32, comptime vol: f32, comptime vol_end: f32) [
    engine_audio_segments.pieces_of(engine_audio_segments.with(shell, .{ .dur = dur }), hz)
]engine_audio_synth.Segment {
    return engine_audio_segments.tremolo(
        engine_audio_segments.with(shell, .{ .dur = dur, .vol = vol, .vol_end = vol_end }),
        hz,
        0.7,
    );
}
pub const crab_ring: []const engine_audio_synth.Segment =
    &(cap_pop ++ [_]engine_audio_synth.Segment{
        .{ .wave = .triangle, .dur = crab_cap_lands - 0.04, .freq = 1180, .vol = 0 },
        .{ .wave = .noise, .dur = 0.012, .freq = 9000, .vol = 0.19, .soft = 0.7 },
    } ++ wobble(0.16, 9, 0.135, 0.1) ++ wobble(0.14, 13, 0.1, 0.075) ++
        wobble(
            0.12,
            19,
            0.075,
            0.05,
        ) ++ wobble(0.1, 27, 0.05, 0.03) ++ wobble(0.08, 38, 0.03, 0.0));
