//! the vampire's change in and back as layered cues (systems/forms/vampire_change.zig plays them)

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn lub(hz: f32, vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = 0.075,
        .freq = hz,
        .freq_end = hz * 0.6,
        .vol = vol,
        .detune = 30,
        .attack = 0.004,
    };
}

// two heartbeats, the second the last: it falls on the white flash, then none
pub const vamp_in_heart: []const engine_audio_synth.Segment = &.{
    lub(72, 0.5),                     engine_audio_segments.rest(0.07),
    lub(
        60,
        0.36,
    ),
    engine_audio_segments.rest(0.42), lub(72, 0.42),
    engine_audio_segments.rest(0.07), lub(58, 0.3),
};
// a cold breath drawn in through the curl and cut at the flare: no breath out
pub const vamp_in_breath: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.42,
        .freq = 1000,
        .freq_end = 3200,
        .vol = 0.02,
        .vol_end = 0.16,
        .soft = 0.35,
        .attack = 0.05,
    },
    .{ .wave = .noise, .dur = 0.025, .freq = 3200, .vol = 0.16, .soft = 0.35, .attack = 0 },
};
// sinew and cloth drawn tight in the deep curl: a low ratcheting creak
pub const vamp_in_creak: []const engine_audio_synth.Segment = &(engine_audio_segments.tremolo(.{
    .wave = .triangle,
    .dur = 0.3,
    .freq = 58,
    .freq_end = 44,
    .vol = 0.1,
    .vol_end = 0.16,
    .vibrato_hz = 31,
    .vibrato = 0.12,
    .detune = 25,
    .soft = 0.5,
}, 19, 0.7) ++ [_]engine_audio_synth.Segment{.{
    .wave = .triangle,
    .dur = 0.06,
    .freq = 44,
    .vol = 0.048,
    .detune = 25,
    .soft = 0.5,
    .attack = 0,
}});
// the white flash: a cold glassy shimmer in fifths, up and falling away
pub const vamp_in_flash: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 1760,
        .freq_end = 2640,
        .vol = 0.04,
        .vol_end = 0.14,
        .detune = 702,
        .vibrato_hz = 18,
        .vibrato = 0.02,
        .attack = 0.01,
    },
    .{
        .wave = .triangle,
        .dur = 0.32,
        .freq = 2640,
        .freq_end = 1320,
        .vol = 0.14,
        .detune = 702,
        .vibrato_hz = 9,
        .vibrato = 0.03,
        .attack = 0,
    },
};
// the coat flung open: a cloth snap, the whoosh of the wings, the tails flapping out
pub const vamp_in_flare: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.018, .freq = 3000, .vol = 0.4, .vol_end = 0.3, .attack = 0.002 },
    .{
        .wave = .noise,
        .dur = 0.3,
        .freq = 2400,
        .freq_end = 700,
        .vol = 0.3,
        .soft = 0.3,
        .attack = 0,
    },
} ++ engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.26,
    .freq = 1200,
    .vol = 0.12,
    .soft = 0.3,
    .attack = 0.01,
}, 22, 0.8));
// under the flare: a low swell on a minor third, sinking onto a tritone as it dies
pub const vamp_in_swell: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.45,
        .freq = 98,
        .vol = 0.02,
        .vol_end = 0.15,
        .detune = 300,
        .vibrato_hz = 5,
        .vibrato = 0.01,
        .soft = 0.6,
        .attack = 0.08,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.5,
        .freq = 98,
        .freq_end = 92,
        .vol = 0.15,
        .detune = 600,
        .vibrato_hz = 5,
        .vibrato = 0.015,
        .soft = 0.6,
        .attack = 0,
    },
};
// the red eyes catching: two tiny high blips, the second a semitone sour
pub const vamp_in_eyes: []const engine_audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.04, .freq = 2093, .vol = 0.06, .attack = 0.004 },
    engine_audio_segments.rest(0.03),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.08,
        .freq = 2217,
        .vol = 0.05,
        .vibrato_hz = 30,
        .vibrato = 0.01,
        .attack = 0.004,
    },
};
// settled: the hiss through the teeth, sharp in, long out
pub const vamp_in_hiss: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 6000, .vol = 0.03, .vol_end = 0.2, .attack = 0.01 },
    .{
        .wave = .noise,
        .dur = 0.3,
        .freq = 6500,
        .freq_end = 5200,
        .vol = 0.2,
        .soft = 0.7,
        .attack = 0,
    },
};

// back: the coat drawn in around the body in flaps
pub const vamp_out_fold: []const engine_audio_synth.Segment = &(engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.4,
    .freq = 1200,
    .vol = 0.05,
    .vol_end = 0.14,
    .soft = 0.3,
    .attack = 0.03,
}, 22, 0.6) ++ [_]engine_audio_synth.Segment{.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 1000,
    .vol = 0.14,
    .soft = 0.3,
    .attack = 0,
}});
// the one flash of the sink: the shimmer falling, an octave under the change in
pub const vamp_out_flash: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.35,
        .freq = 1320,
        .freq_end = 660,
        .vol = 0.12,
        .vol_end = 0.06,
        .detune = 702,
        .vibrato_hz = 8,
        .vibrato = 0.03,
        .attack = 0.005,
    },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 660,
        .freq_end = 440,
        .vol = 0.06,
        .detune = 702,
        .attack = 0,
    },
};
// the first breath out in a long while, warm and low
pub const vamp_out_sigh: []const engine_audio_synth.Segment = &.{.{
    .wave = .noise,
    .dur = 0.6,
    .freq = 2200,
    .freq_end = 900,
    .vol = 0.16,
    .soft = 0.3,
    .attack = 0.06,
}};
// the heart comes back: one beat, a wait, then two
pub const vamp_out_heart: []const engine_audio_synth.Segment = &.{
    lub(66, 0.34),
    engine_audio_segments.rest(0.38),
    lub(72, 0.5),
    engine_audio_segments.rest(0.07),
    lub(60, 0.38),
};
