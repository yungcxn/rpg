//! the vampire's change in and back as layered cues (system/form/vampire.zig plays them)

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

fn lub(hz: f32, vol: f32) audio_synth.Segment {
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
pub const vamp_in_heart: []const audio_synth.Segment = &.{
    lub(72, 0.5),       segment.rest(0.07),
    lub(
        60,
        0.36,
    ),
    segment.rest(0.42), lub(72, 0.42),
    segment.rest(0.07), lub(58, 0.3),
};
// a cold breath drawn in through the curl and cut at the flare: no breath out
pub const vamp_in_breath: []const audio_synth.Segment = &.{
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
pub const vamp_in_creak: []const audio_synth.Segment = &(segment.tremolo(.{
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
}, 19, 0.7) ++ [_]audio_synth.Segment{.{
    .wave = .triangle,
    .dur = 0.06,
    .freq = 44,
    .vol = 0.048,
    .detune = 25,
    .soft = 0.5,
    .attack = 0,
}});
// the white flash: a cold glassy shimmer in fifths, up and falling away
pub const vamp_in_flash: []const audio_synth.Segment = &.{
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
pub const vamp_in_flare: []const audio_synth.Segment = &([_]audio_synth.Segment{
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
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.26,
    .freq = 1200,
    .vol = 0.12,
    .soft = 0.3,
    .attack = 0.01,
}, 22, 0.8));
// under the flare: a low swell on a minor third, sinking onto a tritone as it dies
pub const vamp_in_swell: []const audio_synth.Segment = &.{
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
pub const vamp_in_eyes: []const audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.04, .freq = 2093, .vol = 0.06, .attack = 0.004 },
    segment.rest(0.03),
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
pub const vamp_in_hiss: []const audio_synth.Segment = &.{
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
pub const vamp_out_fold: []const audio_synth.Segment = &(segment.tremolo(.{
    .wave = .noise,
    .dur = 0.4,
    .freq = 1200,
    .vol = 0.05,
    .vol_end = 0.14,
    .soft = 0.3,
    .attack = 0.03,
}, 22, 0.6) ++ [_]audio_synth.Segment{.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 1000,
    .vol = 0.14,
    .soft = 0.3,
    .attack = 0,
}});
// the one flash of the sink: the shimmer falling, an octave under the change in
pub const vamp_out_flash: []const audio_synth.Segment = &.{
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
pub const vamp_out_sigh: []const audio_synth.Segment = &.{.{
    .wave = .noise,
    .dur = 0.6,
    .freq = 2200,
    .freq_end = 900,
    .vol = 0.16,
    .soft = 0.3,
    .attack = 0.06,
}};
// the heart comes back: one beat, a wait, then two
pub const vamp_out_heart: []const audio_synth.Segment = &.{
    lub(66, 0.34),
    segment.rest(0.38),
    lub(72, 0.5),
    segment.rest(0.07),
    lub(60, 0.38),
};

// Slash&Drink's rake, three ideas for the page (vampire-rake): a the coat's whoosh and a thin
// talon whistle, the hit a wet tear with a low squelch; b glass talons, two dry ticks and an
// airy tail, the hit four talons ripping down in turn; c a breathy hiss over a low swish, the
// hit a sharp slice and a gush
pub const vamp_rake_a: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 700,
        .freq_end = 1900,
        .vol = 0.05,
        .vol_end = 0.13,
        .soft = 0.55,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.045,
        .freq = 2600,
        .freq_end = 1700,
        .vol = 0.05,
        .vol_end = 0.01,
    },
};
pub const vamp_rake_hit_a: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 6000,
        .freq_end = 2500,
        .vol = 0.17,
        .vol_end = 0.12,
        .soft = 0.6,
    },
    .{ .wave = .noise, .dur = 0.07, .freq = 1400, .freq_end = 500, .vol = 0.12, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 210, .freq_end = 95, .vol = 0.1 },
};
pub const vamp_rake_b: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 10000, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.018, .freq = 3000, .vol = 0.02, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.012, .freq = 11000, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.06, .freq = 5000, .freq_end = 2000, .vol = 0.07, .soft = 0.6 },
};
pub const vamp_rake_hit_b: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 7500, .vol = 0.16, .vol_end = 0.08, .soft = 0.75 },
    .{ .wave = .noise, .dur = 0.02, .freq = 6200, .vol = 0.15, .vol_end = 0.07, .soft = 0.75 },
    .{ .wave = .noise, .dur = 0.02, .freq = 5000, .vol = 0.14, .vol_end = 0.06, .soft = 0.75 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4000, .vol = 0.13, .soft = 0.7 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 160, .freq_end = 100, .vol = 0.07 },
};
pub const vamp_rake_c: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 450,
        .freq_end = 900,
        .vol = 0.04,
        .vol_end = 0.09,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 3200,
        .freq_end = 6500,
        .vol = 0.09,
        .soft = 0.8,
        .attack = 0.02,
    },
};
pub const vamp_rake_hit_c: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 9000, .vol = 0.19, .vol_end = 0.1 },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 900,
        .freq_end = 450,
        .vol = 0.12,
        .soft = 0.35,
        .vibrato_hz = 28,
        .vibrato = 0.3,
    },
};

// the bite: a breath drawn in with the coat gathered (the coil), the cloth's whoosh on the leap,
// the crunch (three ideas for the page: a teeth through bone, a fangs punching metal, c a wet
// chomp), a swallow while it clings, the kick off's thump
pub const vamp_bite_coil: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.16,
        .freq = 1000,
        .freq_end = 1400,
        .vol = 0.02,
        .vol_end = 0.08,
        .soft = 0.4,
        .attack = 0.05,
    },
};
pub const vamp_bite_leap: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.1, .freq = 500, .freq_end = 1600, .vol = 0.12, .soft = 0.5 },
};
pub const vamp_bite_crunch_a: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 3000, .vol = 0.2, .vol_end = 0.14 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1200, .freq_end = 600, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 150, .freq_end = 70, .vol = 0.12 },
};
pub const vamp_bite_crunch_b: []const audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1800, .freq_end = 900, .vol = 0.1 },
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.16, .vol_end = 0.1 },
    .{ .wave = .noise, .dur = 0.06, .freq = 2500, .freq_end = 800, .vol = 0.12, .soft = 0.5 },
};
pub const vamp_bite_crunch_c: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 260, .freq_end = 120, .vol = 0.16 },
    .{ .wave = .noise, .dur = 0.09, .freq = 800, .freq_end = 300, .vol = 0.13, .soft = 0.35 },
};
pub const vamp_bite_gulp: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 190, .freq_end = 120, .vol = 0.09 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 150, .freq_end = 100, .vol = 0.05 },
};
pub const vamp_bite_shove: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 120, .freq_end = 60, .vol = 0.14 },
    .{ .wave = .noise, .dur = 0.07, .freq = 600, .freq_end = 1500, .vol = 0.08, .soft = 0.5 },
};
