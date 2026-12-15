//! chip recipes of the survey tripod: steps, spot, plant, whine, blink, crack

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn pole(comptime hz: f32, comptime rattle: f32) []const engine_audio_synth.Segment {
    return &.{
        .{
            .wave = .triangle,
            .dur = 0.028,
            .freq = hz,
            .freq_end = hz * 0.62,
            .vol = 0.2,
            .attack = 0.001,
        },
        .{ .wave = .noise, .dur = 0.012, .freq = 3500, .vol = 0.05, .soft = 0.5 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.018,
            .freq = rattle,
            .vol = 0.035,
            .detune = 30,
        },
    };
}
pub const tripod_step = pole(230, 1900);
pub const tripod_step_b = pole(205, 1720);

pub const tripod_spot: []const engine_audio_synth.Segment =
    &(parts.relay(1400, 0.423) ++ [_]engine_audio_synth.Segment{
        engine_audio_segments.rest(0.03),
    } ++
        parts.relay(1900, 0.465) ++
        [_]engine_audio_synth.Segment{
            .{
                .wave = .triangle,
                .dur = 0.09,
                .freq = 190,
                .freq_end = 225,
                .vol = 0.085,
                .vol_end = 0.211,
                .detune = 1758,
                .soft = 0.5,
                .attack = 0.01,
            },
            .{
                .wave = .triangle,
                .dur = 0.12,
                .freq = 1560,
                .freq_end = 1550,
                .vol = 0.127,
                .detune = 1758,
            },
        });

const foot_set: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = 0.022,
    .freq = 170,
    .freq_end = 115,
    .vol = 0.2,
    .attack = 0.001,
};
const foot_gap: engine_audio_synth.Segment =
    .{ .wave = .triangle, .dur = 0.02, .freq = 115, .vol = 0 };
pub const tripod_plant: []const engine_audio_synth.Segment = &.{
    foot_set,
    foot_gap,
    engine_audio_segments.with(foot_set, .{ .freq = 185, .vol = 0.17 }),
    foot_gap,
    engine_audio_segments.with(foot_set, .{ .freq = 160, .vol = 0.19 }),
    foot_gap,
    bob_ting,
};
const bob_ting: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = 0.16,
    .freq = 2640,
    .freq_end = 2630,
    .vol = 0.045,
    .detune = 7,
    .vibrato_hz = 6,
    .vibrato = 0.004,
};

pub const tripod_tick: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.004,
        .freq = 4200,
        .vol = 0.422,
        .vol_end = 0.211,
        .soft = 0.6,
        .attack = 0.001,
    },
    .{
        .wave = .triangle,
        .dur = 0.03,
        .freq = 1560,
        .freq_end = 1540,
        .vol = 0.299,
        .detune = 1758,
        .attack = 0.001,
    },
};

pub const tripod_whine_rise = 9.0 / 60.0;
pub const tripod_blink = 2.0 / 60.0;
pub const tripod_whine_last = 12.0 / 60.0;
const whine_hum: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = tripod_whine_rise,
    .freq = 220,
    .freq_end = 262,
    .vol = 0.111,
    .vol_end = 0.185,
    .detune = 1758,
    .soft = 0.6,
    .attack = 0.01,
};
pub const tripod_whine: []const engine_audio_synth.Segment = &[_]engine_audio_synth.Segment{
    whine_hum,
    .{ .wave = .triangle, .dur = tripod_blink, .freq = 262, .vol = 0 },
    .{ .wave = .noise, .dur = 0.004, .freq = 6000, .vol = 0.25, .soft = 0.7, .attack = 0.001 },
    engine_audio_segments.with(whine_hum, .{
        .dur = tripod_whine_last - 0.004,
        .freq = 275,
        .freq_end = 345,
        .vol = 0.2,
        .vol_end = 0.3,
        .attack = 0.004,
    }),
};

pub const tripod_crack: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 14000, .vol = 0.42, .vol_end = 0.3, .attack = 0.0008 },
    .{
        .wave = .noise,
        .dur = 0.055,
        .freq = 5200,
        .freq_end = 1600,
        .vol = 0.26,
        .vol_end = 0.08,
        .soft = 0.55,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 3200,
        .freq_end = 380,
        .vol = 0.12,
        .detune = 20,
    },
    .{ .wave = .triangle, .dur = 0.11, .freq = 95, .freq_end = 48, .vol = 0.3 },
};

pub const tripod_lost: []const engine_audio_synth.Segment =
    &(parts.relay(900, 0.24) ++ [_]engine_audio_synth.Segment{
        .{
            .wave = .triangle,
            .dur = 0.14,
            .freq = 300,
            .freq_end = 238,
            .vol = 0.187,
            .detune = 1758,
            .soft = 0.6,
            .attack = 0.005,
        },
        engine_audio_segments.rest(0.03),
    } ++ parts.relay(600, 0.133));

const steam: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 0.12,
    .freq = 6500,
    .freq_end = 4500,
    .vol = 0.07,
    .vol_end = 0.05,
    .soft = 0.35,
};
pub const tripod_cool: []const engine_audio_synth.Segment = &[_]engine_audio_synth.Segment{
    engine_audio_segments.with(steam, .{ .vol = 0.023, .vol_end = 0.088, .attack = 0.03 }),
    parts.ting(2100, 0.059),
    engine_audio_segments.with(steam, .{ .vol = 0.059, .vol_end = 0.047 }),
    parts.ting(1750, 0.047),
    engine_audio_segments.with(steam, .{
        .dur = 0.16,
        .freq = 4500,
        .freq_end = 3000,
        .vol = 0.041,
    }),
    parts.ting(2450, 0.035),
    .{ .wave = .triangle, .dur = 0.07, .freq = 150, .freq_end = 105, .vol = 0.117, .detune = 1758 },
};
pub const tripod_wake: []const engine_audio_synth.Segment =
    &(parts.relay(520, 0.578) ++ [_]engine_audio_synth.Segment{
        .{
            .wave = .triangle,
            .dur = 0.07,
            .freq = 130,
            .freq_end = 95,
            .vol = 0.578,
            .detune = 1758,
            .attack = 0.004,
        },
    } ++ parts.spool(
        9,
        0.70,
        0.78,
        .{ 112, 142 },
        .{ 0.096, 0.289 },
        700,
        0.386,
    ) ++ [_]engine_audio_synth.Segment{
        .{
            .wave = .triangle,
            .dur = 0.15,
            .freq = 142,
            .freq_end = 150,
            .vol = 0.289,
            .vol_end = 0.386,
            .detune = 1758,
            .soft = 0.6,
            .attack = 0.004,
        },
        .{
            .wave = .noise,
            .dur = 0.2,
            .freq = 6500,
            .freq_end = 4500,
            .vol = 0.193,
            .soft = 0.35,
            .attack = 0.02,
        },
    });

fn ratchet(comptime hz: f32) [2]engine_audio_synth.Segment {
    return .{
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.014, .freq = hz, .vol = 0.24, .attack = 0.001 },
        .{ .wave = .pulse, .dur = 0.041, .freq = hz, .vol = 0 },
    };
}
pub const tripod_cock: []const engine_audio_synth.Segment =
    &(ratchet(900) ++ ratchet(1010) ++ ratchet(1130) ++ ratchet(1270));
pub const tripod_stab: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 8000, .freq_end = 2400, .vol = 0.26, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.035, .freq = 1800, .freq_end = 900, .vol = 0.15 },
};

fn pole_click(comptime hz: f32) [2]engine_audio_synth.Segment {
    return .{
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.012, .freq = hz, .vol = 0.08, .attack = 0.001 },
        .{ .wave = .pulse, .dur = 0.05, .freq = hz, .vol = 0 },
    };
}
const lens_power: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.15,
    .freq = 900,
    .freq_end = 200,
    .vol = 0.045,
    .soft = 0.6,
};
pub const tripod_fold: []const engine_audio_synth.Segment = &(pole_click(
    1400,
) ++ pole_click(1100) ++ pole_click(850) ++
    [_]engine_audio_synth.Segment{
        .{ .wave = .triangle, .dur = 0.08, .freq = 140, .freq_end = 90, .vol = 0.13 },
        lens_power,
    });
pub const tripod_unfold: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    engine_audio_segments.with(lens_power, .{
        .freq = 200,
        .freq_end = 1200,
        .vol = 0.02,
        .vol_end = 0.06,
        .attack = 0.02,
    }),
} ++ pole_click(850) ++ pole_click(1100) ++ pole_click(1400));

pub const tripod_death: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 12500, .vol = 0.18, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 3150,
        .freq_end = 3050,
        .vol = 0.077,
        .detune = 1600,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.6,
        .freq = 2400,
        .freq_end = 150,
        .vol = 0.07,
        .vibrato_hz = 9,
        .vibrato = 0.03,
    },
};
