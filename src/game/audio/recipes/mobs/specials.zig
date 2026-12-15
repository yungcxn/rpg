//! chip recipes of the mob specialties: skid, roll, slam, turn, slip, bump

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

pub const grazer_skid: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 6500,
        .freq_end = 1800,
        .vol = 0.3,
        .vol_end = 0.05,
        .soft = 0.45,
    },
    .{ .wave = .triangle, .dur = 0.12, .freq = 190, .freq_end = 120, .vol = 0.22, .vol_end = 0.02 },
};

pub const grazer_lost: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .dur = 0.07, .freq = 1500, .freq_end = 1480, .vol = 0.22, .duty = 0.25 },
    engine_audio_segments.rest(0.03),
    .{ .wave = .pulse, .dur = 0.07, .freq = 1100, .freq_end = 1080, .vol = 0.2, .duty = 0.25 },
    engine_audio_segments.rest(0.03),
    .{
        .wave = .pulse,
        .dur = 0.16,
        .freq = 720,
        .freq_end = 380,
        .vol = 0.2,
        .vol_end = 0.01,
        .duty = 0.25,
    },
};

pub const wheel_roll: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 3800, .vol = 0.3, .vol_end = 0.1, .soft = 0.5 },
    parts.ting(2300, 0.28),
    .{
        .wave = .triangle,
        .dur = 0.22,
        .freq = 140,
        .freq_end = 210,
        .vol = 0.1,
        .vol_end = 0.3,
        .soft = 0.5,
    },
};

pub const slam: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 9000, .vol = 0.45, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 2600,
        .freq_end = 900,
        .vol = 0.4,
        .vol_end = 0.08,
        .soft = 0.5,
    },
    .{ .wave = .triangle, .dur = 0.12, .freq = 150, .freq_end = 70, .vol = 0.45, .vol_end = 0.02 },
};

pub const banger_turn: []const engine_audio_synth.Segment = &.{
    parts.gust(900, 0.26, 0.1, 0.34),
    .{
        .wave = .triangle,
        .dur = 0.14,
        .freq = 95,
        .freq_end = 60,
        .vol = 0.3,
        .vol_end = 0.03,
        .attack = 0.01,
    },
};

pub const tripod_slip: []const engine_audio_synth.Segment =
    &(parts.relay(1500, 0.3) ++ [_]engine_audio_synth.Segment{
        engine_audio_segments.rest(0.03),
    } ++
        parts.relay(1150, 0.34) ++
        [_]engine_audio_synth.Segment{engine_audio_segments.rest(0.02)} ++
        [_]engine_audio_synth.Segment{
            .{
                .wave = .noise,
                .dur = 0.14,
                .freq = 5200,
                .freq_end = 1400,
                .vol = 0.2,
                .vol_end = 0.02,
                .soft = 0.5,
            },
        });

pub const collie_bump: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.004, .freq = 8000, .vol = 0.4, .attack = 0.0008 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 420, .freq_end = 260, .vol = 0.4, .vol_end = 0.02 },
    parts.gust(1800, 0.06, 0.12, 0),
};
