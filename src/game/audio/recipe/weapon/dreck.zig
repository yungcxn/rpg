//! chip recipes of Dreck, the never washed knife: short dry cuts, wet stabs, grime in the joints

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the shiv: a short thin flick, the quickest swing in the game
pub const dreck_shiv: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 9000,
        .vol = 0.04,
        .vol_end = 0.14,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.05, .freq = 9000, .freq_end = 3500, .vol = 0.14, .soft = 0.5 },
};

// the low shiv: the same flick, lower and a hair longer
pub const dreck_shiv_low: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.035,
        .freq = 2500,
        .freq_end = 6000,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.45,
    },
    .{ .wave = .noise, .dur = 0.07, .freq = 6000, .freq_end = 2000, .vol = 0.15, .soft = 0.4 },
};

// the backhand rip: cloth tearing, a ragged wobble in the noise
pub const dreck_rip: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 1800,
        .freq_end = 5200,
        .vol = 0.05,
        .vol_end = 0.18,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 5200,
        .freq_end = 1500,
        .vol = 0.18,
        .vol_end = 0.02,
        .soft = 0.4,
        .vibrato_hz = 38,
        .vibrato = 0.35,
    },
};

// the twist: driven in with the weight behind it, then a gritty turn of the wrist
pub const dreck_twist: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.03, .freq = 170, .freq_end = 110, .vol = 0.18, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 2400,
        .freq_end = 6500,
        .vol = 0.06,
        .vol_end = 0.16,
        .soft = 0.45,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.14,
        .freq = 210,
        .freq_end = 150,
        .vol = 0.08,
        .vol_end = 0.02,
        .vibrato_hz = 24,
        .vibrato = 0.12,
        .detune = 30,
    },
};

// the smear: the edge dragged slow, a long scrape that thins out
pub const dreck_drag: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 900,
        .freq_end = 2600,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.35,
    },
    .{
        .wave = .noise,
        .dur = 0.24,
        .freq = 2600,
        .freq_end = 1100,
        .vol = 0.15,
        .vol_end = 0.03,
        .soft = 0.3,
        .vibrato_hz = 14,
        .vibrato = 0.2,
    },
};

// a dirty stab landing: a short thick thud, then a wet give
pub const dreck_hit: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.015,
        .freq = 4200,
        .freq_end = 1800,
        .vol = 0.2,
        .vol_end = 0.12,
        .soft = 0.45,
    },
    .{
        .wave = .triangle,
        .dur = 0.06,
        .freq = 190,
        .freq_end = 95,
        .vol = 0.28,
        .detune = 25,
        .attack = 0.006,
    },
    .{ .wave = .noise, .dur = 0.09, .freq = 1300, .freq_end = 450, .vol = 0.1, .soft = 0.25 },
};

// a blow a guard turns: a small pitted blade, a dull short tick
pub const dreck_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 7500, .vol = 0.12, .soft = 0.55 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.08,
        .freq = 1600,
        .freq_end = 1450,
        .vol = 0.08,
        .detune = 20,
    },
};

// the gunk takes: a thick clot, a low gloopy blorp sinking into the joint
pub const gunk_take: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.05, .freq = 2000, .vol = 0, .soft = 0.3 },
    .{
        .wave = .triangle,
        .dur = 0.16,
        .freq = 240,
        .freq_end = 120,
        .vol = 0.1,
        .vol_end = 0.02,
        .vibrato_hz = 12,
        .vibrato = 0.1,
        .detune = 20,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 900, .freq_end = 400, .vol = 0.03, .soft = 0.2 },
};

// a gunked attack misfires: the joints seize with a grinding stall, then a crackle of sparks
pub const gunk_misfire: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 140,
        .freq_end = 70,
        .vol = 0.22,
        .vol_end = 0.01,
        .vibrato_hz = 30,
        .vibrato = 0.18,
        .detune = 35,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 9000, .vol = 0.12, .soft = 0.7, .attack = 0.006 },
    .{ .wave = .noise, .dur = 0.02, .freq = 6000, .vol = 0.01, .soft = 0.6, .attack = 0.006 },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 8000,
        .freq_end = 4000,
        .vol = 0.09,
        .soft = 0.6,
        .attack = 0.006,
    },
};

// the blade levels' layers (fight/weapon/dreck.zig sounds.levels): rust to rot
// 2 rust eaten through: the air whistles through the holes
pub const dreck_hole_whistle: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 9000,
        .vol = 0.022,
        .vol_end = 0.22,
        .formants = .{ 1900, 2900 },
        .formant_q = 14,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 9000,
        .vol = 0.22,
        .formants = .{ 1750, 2650 },
        .formant_q = 14,
    },
};
// rust crumbles off the blade on the plate: a gritty crumble, flakes ticking after
pub const dreck_rust_crumble: []const engine_audio_synth.Segment =
    &(engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.08,
        .freq = 6000,
        .freq_end = 3000,
        .vol = 0.2,
        .vol_end = 0.06,
        .soft = 0.5,
    }, 70, 0.8) ++ [_]engine_audio_synth.Segment{
        engine_audio_segment.rest(0.02),
        .{ .wave = .noise, .dur = 0.005, .freq = 7000, .vol = 0.14 },
        engine_audio_segment.rest(0.03),
        .{ .wave = .noise, .dur = 0.005, .freq = 6000, .vol = 0.1 },
    });
// 3 the rotten stub: two ragged holes whistle low and wobbling
pub const dreck_rot_whistle: []const engine_audio_synth.Segment =
    &(engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.05,
        .freq = 9000,
        .vol = 0.033,
        .vol_end = 0.365,
        .formants = .{ 1300, 1950 },
        .formant_q = 12,
    }, 18, 0.5) ++ engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.1,
        .freq = 9000,
        .vol = 0.365,
        .formants = .{ 1200, 1800 },
        .formant_q = 12,
    }, 18, 0.5));
// the serrated stub tears through: a ragged rasp sinking into a wet give
pub const dreck_rot_tear: []const engine_audio_synth.Segment = &(engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.12,
    .freq = 3200,
    .freq_end = 1500,
    .vol = 0.26,
    .vol_end = 0.03,
    .soft = 0.45,
}, 34, 0.85) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.05, .freq = 260, .freq_end = 140, .vol = 0.15, .attack = 0.004 },
});

// the plunge: both hands drive the knife in, a glint of the grip, the thrust home
pub const dreck_plunge: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 3000,
        .freq_end = 10000,
        .vol = 0.05,
        .vol_end = 0.17,
        .soft = 0.55,
    },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = 2600, .freq_end = 2300, .vol = 0.06 },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 9000,
        .freq_end = 3500,
        .vol = 0.16,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

// the plunge lands: the knife skids down the plate like a nail on a chalkboard, a thin squeal
// that catches and jumps up a step as it sticks, then dies (the user 2026-12-17)
pub const dreck_screech: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.05,
        .freq = 1800,
        .freq_end = 2300,
        .vol = 0.026,
        .vol_end = 0.084,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.16,
        .freq = 2300,
        .freq_end = 2550,
        .vol = 0.084,
        .vol_end = 0.089,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.1,
        .freq = 2950,
        .freq_end = 2800,
        .vol = 0.089,
        .vol_end = 0.079,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.16,
        .freq = 2800,
        .freq_end = 2400,
        .vol = 0.079,
        .vol_end = 0.0,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
};

// option b: the stick and slip chatter, short catches stuttering up, then the long squeal
pub const dreck_screech_b: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2100,
        .freq_end = 2220,
        .vol = 0.084,
        .vol_end = 0.084,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2350,
        .freq_end = 2470,
        .vol = 0.09,
        .vol_end = 0.09,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2200,
        .freq_end = 2320,
        .vol = 0.09,
        .vol_end = 0.09,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2500,
        .freq_end = 2620,
        .vol = 0.096,
        .vol_end = 0.096,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2300,
        .freq_end = 2420,
        .vol = 0.096,
        .vol_end = 0.096,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 2650,
        .freq_end = 2770,
        .vol = 0.096,
        .vol_end = 0.096,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
    engine_audio_segment.rest(0.008),
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.22,
        .freq = 2700,
        .freq_end = 2450,
        .vol = 0.096,
        .vol_end = 0.0,
        .vibrato_hz = 38,
        .vibrato = 0.025,
        .detune = 40,
        .attack = 0.004,
    },
};

// option c: the blade dragged across the plate, a gritty squeal rising the whole way
pub const dreck_screech_c: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.08,
        .freq = 1500,
        .freq_end = 2000,
        .vol = 0.025,
        .vol_end = 0.075,
        .vibrato_hz = 24,
        .vibrato = 0.04,
        .detune = 30,
        .attack = 0.004,
        .formants = .{ 2600, 3800 },
        .breath = 0.3,
        .chest = 0.4,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.3,
        .freq = 2000,
        .freq_end = 3100,
        .vol = 0.075,
        .vol_end = 0.08,
        .vibrato_hz = 24,
        .vibrato = 0.04,
        .detune = 30,
        .attack = 0.004,
        .formants = .{ 2600, 3800 },
        .breath = 0.3,
        .chest = 0.4,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.14,
        .freq = 3100,
        .freq_end = 2900,
        .vol = 0.08,
        .vol_end = 0.0,
        .vibrato_hz = 24,
        .vibrato = 0.04,
        .detune = 30,
        .attack = 0.004,
        .formants = .{ 2600, 3800 },
        .breath = 0.3,
        .chest = 0.4,
    },
};

// the clinch: a step driven in low, the body behind the knife
pub const dreck_clinch: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 120, .freq_end = 170, .vol = 0.14, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 1500,
        .freq_end = 4500,
        .vol = 0.05,
        .vol_end = 0.15,
        .soft = 0.4,
    },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 4500,
        .freq_end = 1800,
        .vol = 0.15,
        .vol_end = 0.02,
        .soft = 0.4,
    },
};

// the off hand clamps on the mob: a dull slap on the plating, a thud, the held frame creaking
pub const dreck_grab: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 1100, .freq_end = 600, .vol = 0.22, .soft = 0.3 },
    .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = 230,
        .freq_end = 190,
        .vol = 0.2,
        .detune = 25,
        .attack = 0.004,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.14,
        .freq = 150,
        .freq_end = 125,
        .vol = 0.075,
        .vol_end = 0.01,
        .vibrato_hz = 18,
        .vibrato = 0.15,
        .detune = 35,
    },
};

// the hamstring: a low slice behind the knee, the heel scuffing back out of reach
pub const dreck_hamstring: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 2000,
        .freq_end = 5500,
        .vol = 0.04,
        .vol_end = 0.14,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 5500,
        .freq_end = 1600,
        .vol = 0.14,
        .vol_end = 0.03,
        .soft = 0.35,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 800, .freq_end = 450, .vol = 0.06, .soft = 0.25 },
};

// the cut leg's cable parts: a crack and a taut twang falling slack
pub const dreck_snap: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.2, .soft = 0.55 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.14,
        .freq = 720,
        .freq_end = 260,
        .vol = 0.17,
        .vol_end = 0.01,
        .vibrato_hz = 30,
        .vibrato = 0.08,
        .detune = 15,
    },
};

// the rise out of the roll: the shiv drawn up from the ground in one long climbing flick
pub const dreck_rise: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 1500,
        .freq_end = 8000,
        .vol = 0.03,
        .vol_end = 0.15,
        .soft = 0.5,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 8000,
        .freq_end = 4500,
        .vol = 0.15,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

// the stab off the sprint: the foot planted mid stride, the shiv driven on by the run, its tail
// carried long
pub const dreck_run: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 900, .freq_end = 500, .vol = 0.07, .soft = 0.3 },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 3000,
        .freq_end = 10000,
        .vol = 0.045,
        .vol_end = 0.14,
        .soft = 0.6,
    },
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 10000,
        .freq_end = 4000,
        .vol = 0.14,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

// the riposte: a shoulder shoved into the opened mob, the stab right behind it
pub const dreck_shove: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 150, .freq_end = 90, .vol = 0.2, .detune = 25 },
    .{ .wave = .noise, .dur = 0.02, .freq = 600, .freq_end = 400, .vol = 0.05, .soft = 0.25 },
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 9000,
        .vol = 0.05,
        .vol_end = 0.15,
        .soft = 0.55,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 9000,
        .freq_end = 3000,
        .vol = 0.15,
        .vol_end = 0.02,
        .soft = 0.5,
    },
};

// a fill gunks the mob full: the clot slapped home deeper than a take, then the spatter of what
// it throws off
pub const gunk_full: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 1400, .freq_end = 700, .vol = 0.16, .soft = 0.3 },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 200,
        .freq_end = 85,
        .vol = 0.12,
        .vol_end = 0.02,
        .vibrato_hz = 10,
        .vibrato = 0.14,
        .detune = 25,
    },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 950,
        .vol = 0.05,
        .vol_end = 0.01,
        .soft = 0.35,
        .vibrato_hz = 26,
        .vibrato = 0.25,
    },
};
