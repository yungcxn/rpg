//! the vampire's Shadow, its sounds: night dragged over the ground, cloth, the beast

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

const Segment = audio_synth.Segment;

// his shadow racing off: a low hush drawn along the ground, rising as it closes
pub const vamp_shadow_run: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.13,
        .freq = 700,
        .freq_end = 2200,
        .vol = 0.03,
        .vol_end = 0.12,
        .soft = 0.35,
        .attack = 0.03,
    },
    .{ .wave = .noise, .dur = 0.05, .freq = 2200, .freq_end = 900, .vol = 0.12, .soft = 0.35 },
};

// the jaw, a pit: air swallowed down, a hollow lid shut on it
pub const vamp_shadow_jaw: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 3800,
        .freq_end = 700,
        .vol = 0.034,
        .vol_end = 0.117,
        .soft = 0.35,
        .attack = 0.01,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 700, .vol = 0.117, .soft = 0.35, .attack = 0 },
    .{
        .wave = .triangle,
        .dur = 0.13,
        .freq = 108,
        .freq_end = 84,
        .vol = 0.206,
        .detune = 700,
        .soft = 0.4,
        .attack = 0.012,
    },
};
// what it bites gives: a dent and a wet scrape, under the snap
pub const vamp_shadow_bite: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 3900, .vol = 0.1, .vol_end = 0.07, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1500, .freq_end = 500, .vol = 0.09, .soft = 0.35 },
};

// the palm down: the pool swallowing its way out over the ground
pub const vamp_shadow_sink: []const Segment = &(segment.tremolo(.{
    .wave = .noise,
    .dur = 0.34,
    .freq = 1500,
    .freq_end = 520,
    .vol = 0.13,
    .vol_end = 0.06,
    .soft = 0.35,
    .attack = 0.03,
}, 17, 0.45) ++ [_]Segment{
    .{ .wave = .triangle, .dur = 0.14, .freq = 130, .freq_end = 66, .vol = 0.14, .attack = 0.01 },
});
// let go: the ground closing with a suck, a low pop
pub const vamp_shadow_free: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 600,
        .freq_end = 2400,
        .vol = 0.04,
        .vol_end = 0.11,
        .soft = 0.35,
        .attack = 0.02,
    },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 150,
        .freq_end = 320,
        .vol = 0.13,
        .soft = 0.4,
        .attack = 0.008,
    },
};

// the coat lashed into a rope (a whoosh), its end cracking, the cloth unrolling in four flaps
pub const vamp_shadow_unfurl: []const Segment = &([_]Segment{
    .{
        .wave = .noise,
        .dur = 0.085,
        .freq = 600,
        .freq_end = 1900,
        .vol = 0.03,
        .vol_end = 0.12,
        .soft = 0.35,
        .attack = 0.02,
    },
    .{ .wave = .noise, .dur = 0.012, .freq = 6800, .vol = 0.2, .vol_end = 0.09 },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.24,
    .freq = 1500,
    .freq_end = 800,
    .vol = 0.12,
    .vol_end = 0.05,
    .soft = 0.3,
    .attack = 0,
}, 17, 0.75));
// a stage of the charge reached: two low bells of night a fifth apart, the second left ringing
pub const vamp_shadow_stage: []const Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 392, .vol = 0.1, .detune = 12, .attack = 0.004 },
    .{ .wave = .triangle, .dur = 0.2, .freq = 587, .vol = 0.12, .detune = 12, .attack = 0.002 },
};
// the abyss ready: the same bells falling open, a deep breath under them
pub const vamp_shadow_full: []const Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 784, .vol = 0.1, .detune = 702, .attack = 0.004 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 523, .vol = 0.12, .detune = 702, .attack = 0.002 },
    .{
        .wave = .triangle,
        .dur = 0.42,
        .freq = 196,
        .freq_end = 98,
        .vol = 0.2,
        .detune = 600,
        .vibrato_hz = 6,
        .vibrato = 0.02,
        .attack = 0.004,
    },
};
// the held wings murmur: night gathering in the cloth
pub const vamp_shadow_murmur: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.26,
        .freq = 2600,
        .vol = 0.015,
        .vol_end = 0.07,
        .soft = 0.35,
        .attack = 0.08,
        .formants = .{ 320, 760 },
        .formant_q = 5,
    },
    .{
        .wave = .noise,
        .dur = 0.26,
        .freq = 2600,
        .vol = 0.07,
        .soft = 0.35,
        .attack = 0,
        .formants = .{ 260, 640 },
        .formant_q = 5,
    },
};

// the stroke, a flock: the shards leaving one after the other, fluttering away
pub const vamp_shadow_crescent: []const Segment = &([_]Segment{
    .{ .wave = .triangle, .dur = 0.05, .freq = 190, .freq_end = 90, .vol = 0.26 },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.36,
    .freq = 3400,
    .freq_end = 1100,
    .vol = 0.271,
    .vol_end = 0.059,
    .soft = 0.45,
    .attack = 0.004,
}, 24, 0.85));
// it cuts through a body: a short tear, an ink blot bursting
pub const vamp_shadow_cut: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.014, .freq = 8200, .vol = 0.17, .vol_end = 0.1 },
    .{ .wave = .noise, .dur = 0.11, .freq = 2100, .freq_end = 600, .vol = 0.14, .soft = 0.4 },
};
// it falls apart: a soft scatter
pub const vamp_shadow_apart: []const Segment = &segment.tremolo(.{
    .wave = .noise,
    .dur = 0.2,
    .freq = 1900,
    .freq_end = 900,
    .vol = 0.08,
    .vol_end = 0.02,
    .soft = 0.35,
    .attack = 0.01,
}, 21, 0.7);
// the coat tossed over his head: up, a flap at the top, the fall onto his back
pub const vamp_shadow_toss: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 700,
        .freq_end = 1700,
        .vol = 0.03,
        .vol_end = 0.1,
        .soft = 0.3,
        .attack = 0.03,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 1500, .freq_end = 700, .vol = 0.1, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 520, .freq_end = 340, .vol = 0.1, .soft = 0.35 },
};

// the dive: the stroke springing him off, the air rushing by, the ground splashing over him
pub const vamp_shadow_dive: []const Segment = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 140, .freq_end = 60, .vol = 0.24, .soft = 0.5 },
    .{
        .wave = .noise,
        .dur = 0.15,
        .freq = 900,
        .freq_end = 3000,
        .vol = 0.04,
        .vol_end = 0.16,
        .soft = 0.35,
        .attack = 0.02,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 4200, .vol = 0.22, .vol_end = 0.14, .soft = 0.6 },
    .{ .wave = .noise, .dur = 0.2, .freq = 1300, .freq_end = 420, .vol = 0.16, .soft = 0.35 },
};
// the beast bursts out: a throat opening wide and low, cut as it leaves the ground
pub const vamp_shadow_leap: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3400, .vol = 0.22, .vol_end = 0.16, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.13,
        .freq = 118,
        .freq_end = 152,
        .vol = 0.16,
        .vol_end = 0.3,
        .detune = 90,
        .soft = 0.5,
        .attack = 0.004,
        .formants = .{ 380, 900 },
        .formant_q = 3,
        .breath = 0.4,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.2,
        .freq = 152,
        .freq_end = 84,
        .vol = 0.3,
        .detune = 90,
        .soft = 0.5,
        .attack = 0,
        .formants = .{ 520, 1050 },
        .formant_q = 3,
        .breath = 0.4,
    },
};

// the clap, a flood: a wave of night thrown up, breaking, raining down
pub const vamp_shadow_clap: []const Segment = &([_]Segment{
    .{ .wave = .triangle, .dur = 0.06, .freq = 120, .freq_end = 70, .vol = 0.216 },
    .{
        .wave = .noise,
        .dur = 0.16,
        .freq = 800,
        .freq_end = 3600,
        .vol = 0.245,
        .vol_end = 0.158,
        .soft = 0.35,
        .attack = 0.004,
    },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.42,
    .freq = 3600,
    .freq_end = 900,
    .vol = 0.158,
    .vol_end = 0.029,
    .soft = 0.35,
    .attack = 0,
}, 19, 0.5));
// each body the slap throws: a dull thump
pub const vamp_shadow_slap: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 2400, .vol = 0.16, .vol_end = 0.09, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.09, .freq = 180, .freq_end = 80, .vol = 0.18 },
};
// he rises out of the hole: night running off the coat, a breath
pub const vamp_shadow_rise: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 500,
        .freq_end = 1500,
        .vol = 0.03,
        .vol_end = 0.12,
        .soft = 0.3,
        .attack = 0.04,
    },
    .{ .wave = .noise, .dur = 0.22, .freq = 1500, .freq_end = 900, .vol = 0.12, .soft = 0.3 },
};
