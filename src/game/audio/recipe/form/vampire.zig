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

// Slash&Drink's rake: a breathy hiss over a low swish, the hit a sharp slice and a gush
pub const vamp_rake: []const audio_synth.Segment = &.{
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
pub const vamp_rake_hit: []const audio_synth.Segment = &.{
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
// the crunch of fangs punching metal, a chew of its own each time the head sinks in again, a
// swallow as it lifts, the kick off's thump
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
pub const vamp_bite_crunch: []const audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1800, .freq_end = 900, .vol = 0.1 },
    .{ .wave = .noise, .dur = 0.02, .freq = 7000, .vol = 0.16, .vol_end = 0.1 },
    .{ .wave = .noise, .dur = 0.06, .freq = 2500, .freq_end = 800, .vol = 0.12, .soft = 0.5 },
};
// both fangs through the plate a hair apart, then a creak as it bends
pub const vamp_bite_chew_a: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.014, .freq = 7600, .vol = 0.14, .vol_end = 0.05 },
    .{ .wave = .noise, .dur = 0.014, .freq = 6200, .vol = 0.13, .vol_end = 0.05 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1350, .freq_end = 720, .vol = 0.08 },
    .{ .wave = .noise, .dur = 0.04, .freq = 1900, .freq_end = 900, .vol = 0.1, .soft = 0.5 },
};
// the bite goes deeper: a dull dent, the ring choked low, a long scrape
pub const vamp_bite_chew_b: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 300, .freq_end = 150, .vol = 0.15 },
    .{ .wave = .noise, .dur = 0.018, .freq = 5400, .vol = 0.14, .vol_end = 0.08, .soft = 0.7 },
    .{ .wave = .noise, .dur = 0.075, .freq = 2100, .freq_end = 600, .vol = 0.12, .soft = 0.45 },
};
// the plate tears: a high ring, a snap, a rattle of splinters
pub const vamp_bite_chew_c: []const audio_synth.Segment = &.{
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.02, .freq = 2300, .freq_end = 1500, .vol = 0.07 },
    .{ .wave = .noise, .dur = 0.02, .freq = 8400, .vol = 0.13, .vol_end = 0.08 },
    .{
        .wave = .noise,
        .dur = 0.075,
        .freq = 3200,
        .freq_end = 1300,
        .vol = 0.1,
        .soft = 0.55,
        .vibrato_hz = 40,
        .vibrato = 0.25,
    },
};
pub const vamp_bite_gulp: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 190, .freq_end = 120, .vol = 0.09 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 150, .freq_end = 100, .vol = 0.05 },
};
pub const vamp_bite_shove: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 120, .freq_end = 60, .vol = 0.14 },
    .{ .wave = .noise, .dur = 0.07, .freq = 600, .freq_end = 1500, .vol = 0.08, .soft = 0.5 },
};

// the drain, three ideas for the page (vampire-drain-sound), one slow pull each while it holds:
// a thick blood sucked up a narrow throat, gurgling, swallowed at the top; b a vein drawn taut, a
// low groan straining up; c an undertow, a wave dragged back off the ground, swelling to its end
const pull_pieces = 18;

pub const vamp_pull_a: []const audio_synth.Segment = &(blk: {
    var out: [pull_pieces]audio_synth.Segment = undefined;
    // the gurgle: each piece's share of the swell, uneven as bubbles are
    const gurgle = [pull_pieces]f32{
        1, 0.5, 0.9, 0.4, 0.8, 1, 0.45, 0.7, 1, 0.5, 0.85, 0.4, 1, 0.6, 0.9, 0.5, 1, 0.7,
    };
    var last: f32 = 0;
    for (&out, gurgle, 0..) |*piece, wet, k| {
        const share = @as(f32, @floatFromInt(k + 1)) / pull_pieces;
        const mouth = 260 + 560 * share * share;
        const loud = 0.22 * @sqrt(share) * wet;
        piece.* = .{
            .wave = .noise,
            .dur = 0.042,
            .freq = 5200,
            .vol = last,
            .vol_end = loud,
            .soft = 0.5,
            .attack = if (k == 0) 0.01 else 0,
            .formants = .{ mouth, mouth * 2.3 },
            .formant_q = 6,
        };
        last = loud;
    }
    break :blk out;
} ++ [_]audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.07, .freq = 210, .freq_end = 105, .vol = 0.09, .attack = 0.01 },
});
pub const vamp_pull_b: []const audio_synth.Segment = &(segment.tremolo(.{
    .wave = .triangle,
    .dur = 0.62,
    .freq = 74,
    .freq_end = 139,
    .vol = 0.05,
    .vol_end = 0.24,
    .detune = 35,
    .vibrato_hz = 6,
    .vibrato = 0.02,
    .attack = 0.03,
}, 13, 0.45) ++ [_]audio_synth.Segment{.{
    .wave = .triangle,
    .dur = 0.2,
    .freq = 139,
    .freq_end = 82,
    .vol = 0.24,
    .detune = 35,
    .attack = 0,
}});
pub const vamp_pull_c: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.42,
        .freq = 700,
        .freq_end = 1100,
        .vol = 0.004,
        .vol_end = 0.045,
        .soft = 0.18,
        .attack = 0.1,
    },
    .{
        .wave = .noise,
        .dur = 0.3,
        .freq = 1100,
        .freq_end = 2600,
        .vol = 0.045,
        .vol_end = 0.11,
        .soft = 0.24,
        .attack = 0,
    },
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 2600,
        .freq_end = 900,
        .vol = 0.11,
        .soft = 0.2,
        .attack = 0,
    },
};

// the drain's level 3 grip: the threads creak as they come taut; then three ideas for the fists
// shutting and each wound's burst: a the crush, a fist cracking shut and wet pops; b the strings,
// the threads twang loose and each wound snaps a lower one; c the last beat, a gasp cut off and
// the mob's heart bursting, thud by thud
pub const vamp_grip_taut: []const audio_synth.Segment = &(segment.tremolo(.{
    .wave = .triangle,
    .dur = 0.3,
    .freq = 170,
    .freq_end = 320,
    .vol = 0.04,
    .vol_end = 0.15,
    .detune = 40,
    .attack = 0.02,
}, 27, 0.6) ++ [_]audio_synth.Segment{.{
    .wave = .triangle,
    .dur = 0.05,
    .freq = 320,
    .vol = 0.15,
    .detune = 40,
    .attack = 0,
}});
pub const vamp_grip_snap_a: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 6500, .vol = 0.198, .vol_end = 0.122 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1900, .freq_end = 700, .vol = 0.167, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.13, .freq = 150, .freq_end = 58, .vol = 0.228, .attack = 0.004 },
};
pub const vamp_grip_burst_a: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 420, .freq_end = 130, .vol = 0.182 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2600, .freq_end = 900, .vol = 0.152, .soft = 0.34 },
};
pub const vamp_grip_snap_b: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.01, .freq = 7200, .vol = 0.18, .vol_end = 0.08 },
} ++ segment.ring(.{
    .wave = .triangle,
    .dur = 0.34,
    .freq = 392,
    .freq_end = 370,
    .vol = 0.26,
    .detune = 45,
}, 0, 0));
pub const vamp_grip_burst_b: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.012, .freq = 4800, .vol = 0.16, .vol_end = 0.08 },
} ++ segment.ring(.{
    .wave = .triangle,
    .dur = 0.22,
    .freq = 262,
    .freq_end = 233,
    .vol = 0.26,
    .detune = 60,
}, 0, 0));
pub const vamp_grip_snap_c: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 1200,
        .freq_end = 4800,
        .vol = 0.023,
        .vol_end = 0.167,
        .soft = 0.45,
        .attack = 0.02,
    },
    lub(98, 0.30),
};
pub const vamp_grip_burst_c: []const audio_synth.Segment = &.{
    lub(118, 0.32),
    .{ .wave = .noise, .dur = 0.1, .freq = 3000, .freq_end = 1400, .vol = 0.053, .soft = 0.35 },
};
