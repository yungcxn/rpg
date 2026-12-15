//! chip recipes of the wolf: claws, howl, morph, paws and roar

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

pub const claw: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 11000,
        .vol = 0.05,
        .vol_end = 0.16,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 11000, .freq_end = 3000, .vol = 0.16, .soft = 0.5 },
};
pub const rake: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 9000, .vol = 0.16, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1500, .vol = 0.08 },
    .{ .wave = .noise, .dur = 0.025, .freq = 8000, .vol = 0.12, .soft = 0.7 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1350, .vol = 0.06 },
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .vol = 0.08, .soft = 0.7 },
};
pub const howl: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.18,
        .freq = 330,
        .freq_end = 520,
        .vol = 0.04,
        .vol_end = 0.16,
        .detune = 20,
        .vibrato_hz = 6,
        .vibrato = 0.02,
        .attack = 0.05,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.45,
        .freq = 520,
        .freq_end = 470,
        .vol = 0.16,
        .vol_end = 0.1,
        .detune = 20,
        .vibrato_hz = 7,
        .vibrato = 0.025,
    },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.3, .freq = 470, .freq_end = 300, .vol = 0.1 },
};
pub const morph_in: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.35,
        .freq = 300,
        .freq_end = 600,
        .vol = 0.05,
        .vol_end = 0.2,
        .soft = 0.3,
        .attack = 0.05,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.25,
        .freq = 110,
        .freq_end = 180,
        .vol = 0.14,
        .detune = 40,
        .vibrato_hz = 25,
        .vibrato = 0.08,
    },
};
pub const morph_out: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.4,
        .freq = 1500,
        .freq_end = 500,
        .vol = 0.12,
        .soft = 0.35,
        .attack = 0.04,
    },
};
const pad: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = 0.05,
    .freq = 78,
    .freq_end = 40,
    .vol = 0.3,
    .detune = 45,
    .attack = 0.002,
};
const heavy = 1.45;
const crack: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 0.008,
    .freq = 2600,
    .vol = 0.16,
    .soft = 0.7,
    .attack = 0.001,
};
fn paw(
    comptime thump: engine_audio_synth.Segment,
    comptime over: []const engine_audio_synth.Segment,
) []const engine_audio_synth.Segment {
    const front = engine_audio_segments.with(thump, .{ .vol = @min(thump.vol * heavy, 1) });
    return &([_]engine_audio_synth.Segment{ crack, front } ++ over[0..over.len].*);
}
fn silent(comptime dur: f32) engine_audio_synth.Segment {
    return .{ .wave = .noise, .dur = dur, .freq = 1000, .vol = 0 };
}
fn click(comptime hz: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{ .wave = .noise, .dur = 0.006, .freq = hz, .vol = vol, .soft = 0.8, .attack = 0.001 };
}
const brush: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 0.03,
    .freq = 3000,
    .vol = 0.042,
    .soft = 0.3,
};
pub const wolf_paw_grass = paw(engine_audio_segments.with(pad, .{ .vol = 0.185 }), &.{brush});
pub const wolf_paw_path = paw(engine_audio_segments.with(pad, .{ .vol = 0.22 }), &.{
    click(8500, 0.1),
    silent(0.014),
    click(7600, 0.076),
});
pub const wolf_paw_sand = paw(engine_audio_segments.with(pad, .{ .vol = 0.11 }), &.{.{
    .wave = .noise,
    .dur = 0.09,
    .freq = 8000,
    .freq_end = 5500,
    .vol = 0.03,
    .soft = 0.35,
}});
pub const wolf_paw_wood = paw(
    engine_audio_segments.with(pad, .{ .freq = 190, .freq_end = 130, .vol = 0.17 }),
    &.{
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.005,
            .freq = 2600,
            .vol = 0.077,
            .attack = 0.001,
        },
        silent(0.02),
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.005,
            .freq = 2400,
            .vol = 0.06,
            .attack = 0.001,
        },
    },
);
pub const wolf_paw_wet = paw(engine_audio_segments.with(pad, .{ .vol = 0.08 }), &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 1400, .freq_end = 900, .vol = 0.054, .soft = 0.3 },
});
const scuff: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 0.025,
    .freq = 3500,
    .vol = 0.3,
    .soft = 0.5,
};
pub const wolf_scrabble: []const engine_audio_synth.Segment = &.{
    click(8000, 0.1),
    scuff,
    silent(0.02),
    engine_audio_segments.with(scuff, .{ .freq = 3100, .vol = 0.22 }),
    silent(0.02),
    engine_audio_segments.with(scuff, .{ .freq = 2800, .vol = 0.15 }),
};
const roar_mouth = [2]f32{ 280, 750 };
const roar_burst: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.07,
    .freq = 70,
    .freq_end = 95,
    .vol = 0.1,
    .vol_end = 0.41,
    .detune = -1200,
    .breath = 0.6,
    .formants = roar_mouth,
    .formant_q = 3.5,
    .chest = 0.35,
    .attack = 0.008,
};
const roar_body: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.32,
    .freq = 95,
    .freq_end = 74,
    .vol = 0.41,
    .vol_end = 0.34,
    .detune = -1200,
    .vibrato_hz = 13,
    .vibrato = 0.05,
    .breath = 0.45,
    .formants = roar_mouth,
    .formant_q = 3.5,
    .chest = 0.35,
};
const roar_close: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.2,
    .dur = 0.21,
    .freq = 74,
    .freq_end = 52,
    .vol = 0.34,
    .vol_end = 0,
    .detune = -1200,
    .vibrato_hz = 9,
    .vibrato = 0.04,
    .breath = 0.7,
    .formants = .{ 240, 640 },
    .formant_q = 3.5,
    .chest = 0.3,
};
pub const wolf_roar: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{roar_burst} ++ engine_audio_segments.tremolo(
        roar_body,
        41,
        0.42,
    ) ++
        engine_audio_segments.tremolo(roar_close, 33, 0.38));

const growl_build: engine_audio_synth.Segment = .{
    .wave = .triangle,
    .dur = 0.2,
    .freq = 92,
    .freq_end = 112,
    .vol = 0.07,
    .vol_end = 0.21,
    .detune = 35,
    .vibrato_hz = 4,
    .vibrato = 0.02,
    .attack = 0.04,
};
pub const wolf_growl: []const engine_audio_synth.Segment = &(engine_audio_segments.tremolo(
    growl_build,
    19,
    0.6,
) ++ engine_audio_segments.tremolo(.{
    .wave = .triangle,
    .dur = 0.12,
    .freq = 112,
    .freq_end = 100,
    .vol = 0.21,
    .detune = 35,
}, 19, 0.6));

pub const wolf_scrape: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    click(10000, 0.17),
} ++ engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 5000,
    .freq_end = 7000,
    .vol = 0.155,
    .soft = 0.6,
}, 40, 0.6));
pub const wolf_rip: []const engine_audio_synth.Segment = &engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.08,
    .freq = 4000,
    .vol = 0.178,
    .vol_end = 0.053,
    .soft = 0.5,
}, 25, 0.8);
pub const wolf_yelp: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.09,
        .freq = 720,
        .freq_end = 420,
        .vol = 0.26,
        .vol_end = 0.16,
        .soft = 0.6,
        .attack = 0.004,
    },
    .{ .wave = .noise, .dur = 0.15, .freq = 500, .vol = 0.2, .soft = 0.3 },
};
const whine: engine_audio_synth.Segment = .{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.22,
    .freq = 640,
    .freq_end = 470,
    .vol = 0.3,
    .vibrato_hz = 9,
    .vibrato = 0.03,
    .soft = 0.45,
    .attack = 0.03,
};
pub const wolf_whine: []const engine_audio_synth.Segment = &.{whine};
const huff: engine_audio_synth.Segment = .{
    .wave = .noise,
    .dur = 0.09,
    .freq = 1600,
    .freq_end = 1200,
    .vol = 0.057,
    .soft = 0.3,
    .attack = 0.015,
};
pub const wolf_pant: []const engine_audio_synth.Segment =
    &.{ huff, silent(0.06), engine_audio_segments.with(huff, .{
        .dur = 0.07,
        .freq = 1300,
        .freq_end = 1000,
        .vol = 0.045,
    }) };
pub const wolf_breath_in: []const engine_audio_synth.Segment = &.{.{
    .wave = .noise,
    .dur = 0.35,
    .freq = 500,
    .freq_end = 800,
    .vol = 0,
    .vol_end = 0.017,
    .soft = 0.18,
}};
pub const wolf_breath_out: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.45, .freq = 800, .freq_end = 450, .vol = 0.0145, .soft = 0.18 },
};
pub const wolf_torn: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{engine_audio_segments.with(whine, .{
        .dur = 0.18,
        .freq = 600,
        .freq_end = 420,
        .vol = 0.107,
        .vol_end = 0.064,
    })} ++ engine_audio_segments.tremolo(.{
        .wave = .noise,
        .dur = 0.35,
        .freq = 1500,
        .freq_end = 500,
        .vol = 0.118,
        .soft = 0.35,
    }, 11, 0.6));
