//! the vampire's Veinleash, its sounds

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

// the whip coming round: a thin rope of air, low to high, gone where it cracks
pub const vamp_lash: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.075,
        .freq = 700,
        .freq_end = 2600,
        .vol = 0.02,
        .vol_end = 0.12,
        .soft = 0.45,
        .attack = 0.02,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 2600, .vol = 0.12, .soft = 0.45, .attack = 0 },
};

// the crack, a wet whip: a snap, then a slap of blood
pub const vamp_lash_crack: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 9500, .vol = 0.23, .vol_end = 0.11, .attack = 0.001 },
    .{ .wave = .noise, .dur = 0.024, .freq = 3400, .freq_end = 1500, .vol = 0.143, .soft = 0.6 },
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 1100,
        .freq_end = 480,
        .vol = 0.125,
        .soft = 0.35,
        .vibrato_hz = 34,
        .vibrato = 0.3,
    },
};
// the vein: the root driven in (a wet prick), a slow beat for each pulse that reaches him, the
// cold one flushing with blood, the two ways it ends: snapped taut, or let go and dried up
pub const vamp_vein_root: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 2200, .freq_end = 1000, .vol = 0.09, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 260, .freq_end = 390, .vol = 0.09 },
};
pub const vamp_vein_pump: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 130, .freq_end = 82, .vol = 0.206, .attack = 0.008 },
    segment.rest(0.04),
    .{ .wave = .triangle, .dur = 0.05, .freq = 108, .freq_end = 74, .vol = 0.127, .attack = 0.008 },
};
pub const vamp_vein_wake: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 5200,
        .vol = 0.02,
        .vol_end = 0.17,
        .soft = 0.5,
        .attack = 0.03,
        .formants = .{ 320, 780 },
        .formant_q = 5,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 5200,
        .vol = 0.17,
        .soft = 0.5,
        .attack = 0,
        .formants = .{ 320, 780 },
        .formant_q = 5,
    },
    .{ .wave = .triangle, .dur = 0.08, .freq = 150, .freq_end = 92, .vol = 0.13, .attack = 0.01 },
};
pub const vamp_vein_snap: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 8000, .vol = 0.2, .vol_end = 0.1 },
    .{
        .wave = .triangle,
        .dur = 0.13,
        .freq = 760,
        .freq_end = 240,
        .vol = 0.15,
        .detune = 35,
        .vibrato_hz = 30,
        .vibrato = 0.08,
    },
};
pub const vamp_vein_dry: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.09, .freq = 2200, .freq_end = 1300, .vol = 0.09, .soft = 0.25 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 1100, .vol = 0.06, .soft = 0.25 },
};

// the haul: the vein yanked taut, a body torn off its feet
pub const vamp_haul_yank: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 210, .freq_end = 430, .vol = 0.17, .detune = 40 },
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 700,
        .freq_end = 1900,
        .vol = 0.13,
        .soft = 0.4,
        .attack = 0.02,
    },
};
// the slam, a wet sack: a slap, a gush
pub const vamp_haul_slam: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 2600, .freq_end = 1100, .vol = 0.391, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 230, .freq_end = 80, .vol = 0.391 },
    .{
        .wave = .noise,
        .dur = 0.26,
        .freq = 5200,
        .vol = 0.313,
        .soft = 0.5,
        .formants = .{ 380, 900 },
        .formant_q = 4,
    },
};
// the tear: the strain on a vein that will not come (twice, the second higher)
pub const vamp_tear_strain: []const audio_synth.Segment = &(segment.tremolo(.{
    .wave = .triangle,
    .dur = 0.26,
    .freq = 120,
    .freq_end = 215,
    .vol = 0.05,
    .vol_end = 0.17,
    .detune = 40,
    .attack = 0.02,
}, 25, 0.6) ++ [_]audio_synth.Segment{.{
    .wave = .triangle,
    .dur = 0.06,
    .freq = 215,
    .vol = 0.15,
    .detune = 40,
    .attack = 0.015,
}});
// the rip, a root out of wet earth and a cable in one: fibres going one by one, the snap, a slack
// twang whipping down with the wet in its throat, a spurt
pub const vamp_tear_rip: []const audio_synth.Segment = &(segment.tremolo(.{
    .wave = .noise,
    .dur = 0.13,
    .freq = 1500,
    .freq_end = 3600,
    .vol = 0.0912,
    .vol_end = 0.182,
    .soft = 0.55,
    .attack = 0.003,
}, 46, 0.7) ++ [_]audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.012, .freq = 8600, .vol = 0.258, .vol_end = 0.152 },
    .{
        .wave = .triangle,
        .dur = 0.2,
        .freq = 540,
        .freq_end = 130,
        .vol = 0.304,
        .vol_end = 0.122,
        .detune = 60,
        .vibrato_hz = 21,
        .vibrato = 0.12,
        .attack = 0.002,
        .formants = .{ 420, 1300 },
        .formant_q = 2,
        .breath = 0.5,
        .chest = 0.7,
    },
    .{ .wave = .noise, .dur = 0.16, .freq = 1900, .freq_end = 600, .vol = 0.129, .soft = 0.35 },
});

// the crimson reel: a turn of the loop overhead, a stage of its charge reached, the full charge's
// swell, the ring thrown out, the loop let go too early
pub const vamp_reel_spin: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 900,
        .freq_end = 1700,
        .vol = 0.02,
        .vol_end = 0.1,
        .soft = 0.4,
        .attack = 0.02,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 1700,
        .freq_end = 800,
        .vol = 0.1,
        .soft = 0.4,
        .attack = 0,
    },
};
pub const vamp_reel_stage: []const audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 294,
        .freq_end = 311,
        .vol = 0.15,
        .vol_end = 0.12,
        .detune = 700,
    },
    .{ .wave = .triangle, .dur = 0.12, .freq = 311, .vol = 0.12, .detune = 700, .attack = 0 },
};
pub const vamp_reel_full: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 5000, .vol = 0.109, .vol_end = 0.0421, .soft = 0.6 },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 415,
        .freq_end = 622,
        .vol = 0.0841,
        .vol_end = 0.16,
        .detune = 700,
        .attack = 0.004,
    },
    .{
        .wave = .triangle,
        .dur = 0.32,
        .freq = 622,
        .freq_end = 587,
        .vol = 0.16,
        .detune = 700,
        .vibrato_hz = 9,
        .vibrato = 0.02,
        .attack = 0,
    },
};
pub const vamp_reel_sweep: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 7000, .vol = 0.168, .vol_end = 0.118 },
    .{
        .wave = .noise,
        .dur = 0.11,
        .freq = 3000,
        .freq_end = 1000,
        .vol = 0.202,
        .vol_end = 0.101,
        .soft = 0.5,
        .attack = 0,
    },
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 1000,
        .freq_end = 480,
        .vol = 0.101,
        .soft = 0.35,
        .attack = 0,
    },
};
pub const vamp_reel_slack: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.16,
        .freq = 1500,
        .freq_end = 520,
        .vol = 0.1,
        .soft = 0.35,
        .attack = 0.015,
    },
    .{ .wave = .triangle, .dur = 0.09, .freq = 190, .freq_end = 95, .vol = 0.09 },
};
