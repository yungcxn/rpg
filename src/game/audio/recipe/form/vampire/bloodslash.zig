//! the vampire's Bloodslash, its sounds: blood drawn out into steel, the forge, the whirl

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

// a stack paid: a drop leaving the shield
pub const vamp_blood_paid: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.035, .freq = 420, .freq_end = 900, .vol = 0.064 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 700, .freq_end = 1150, .vol = 0.04 },
};

// the flying swords' swings, singing blood: a glass rim stroked, gliding up a fifth, hardly any
// air in it (each cut at a pitch of its own); the thrust: short, straight, brighter
pub const vamp_blade_over: []const audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.09,
        .freq = 880,
        .freq_end = 1320,
        .vol = 0.026,
        .vol_end = 0.13,
        .detune = 14,
        .vibrato_hz = 26,
        .vibrato = 0.015,
        .attack = 0.015,
    },
    .{
        .wave = .triangle,
        .dur = 0.17,
        .freq = 1320,
        .vol = 0.13,
        .detune = 14,
        .vibrato_hz = 18,
        .vibrato = 0.012,
        .attack = 0,
    },
};
pub const vamp_blade_thrust: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 5200, .vol = 0.104, .vol_end = 0.064, .soft = 0.6 },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 3600,
        .freq_end = 1700,
        .vol = 0.08,
        .soft = 0.5,
        .attack = 0,
    },
    .{ .wave = .triangle, .dur = 0.14, .freq = 2640, .vol = 0.036, .detune = 498 },
};
// the cut: the edge through the plate, a wet tear after it
pub const vamp_blade_cut: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.014, .freq = 8800, .vol = 0.152, .vol_end = 0.096 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.03, .freq = 1650, .freq_end = 980, .vol = 0.056 },
    .{
        .wave = .noise,
        .dur = 0.11,
        .freq = 1300,
        .freq_end = 480,
        .vol = 0.112,
        .soft = 0.4,
        .vibrato_hz = 24,
        .vibrato = 0.3,
    },
};

// the forge: the circle torn open, the blade fed (a beat and a hammer's ring, a step up each
// time), whole: the bling
pub const vamp_forge_open: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 5200,
        .vol = 0.016,
        .vol_end = 0.128,
        .soft = 0.5,
        .attack = 0.03,
        .formants = .{ 300, 760 },
        .formant_q = 5,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 5200,
        .vol = 0.128,
        .soft = 0.5,
        .attack = 0,
        .formants = .{ 300, 760 },
        .formant_q = 5,
    },
    .{
        .wave = .triangle,
        .dur = 0.18,
        .freq = 98,
        .freq_end = 147,
        .vol = 0.128,
        .detune = 702,
        .attack = 0.02,
    },
};
pub const vamp_forge_grow: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 165, .freq_end = 110, .vol = 0.112 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 1480, .vol = 0.036, .detune = 1758 },
};
pub const vamp_forge_full: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 1760,
        .vol = 0.096,
        .vol_end = 0.064,
        .detune = 702,
    },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 2349,
        .vol = 0.096,
        .vol_end = 0.064,
        .detune = 702,
    },
} ++ segment.ring(.{
    .wave = .triangle,
    .dur = 0.55,
    .freq = 3520,
    .vol = 0.104,
    .detune = 702,
    .attack = 0.002,
}, 13, 0.35));

// the great sword let fly, a dam: a held breath, then a flood let out, low and wet, bubbling away
pub const vamp_forge_shot: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 1200,
        .freq_end = 600,
        .vol = 0.032,
        .vol_end = 0.192,
        .soft = 0.4,
        .attack = 0.01,
    },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.42,
    .freq = 5200,
    .vol = 0.4,
    .vol_end = 0.016,
    .soft = 0.5,
    .attack = 0,
    .formants = .{ 340, 900 },
    .formant_q = 4,
}, 16.7, 0.45));
// it goes through a body: a deep plate caved in, the blade grinding on; it comes apart: glass
// going to drops
pub const vamp_forge_hit: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.016, .freq = 6200, .vol = 0.192, .vol_end = 0.128 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 190, .freq_end = 70, .vol = 0.224 },
    .{ .wave = .noise, .dur = 0.13, .freq = 1700, .freq_end = 500, .vol = 0.12, .soft = 0.4 },
};
pub const vamp_forge_apart: []const audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 2637, .vol = 0.056, .detune = 498 },
    .{ .wave = .triangle, .dur = 0.045, .freq = 2093, .vol = 0.048, .detune = 498 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 1568, .vol = 0.044, .detune = 498 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 1175, .freq_end = 1400, .vol = 0.04 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 780, .freq_end = 1000, .vol = 0.036 },
};

// the whirl: the blades drawn out of the body, one after the other
pub const vamp_whirl_open: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 3800, .freq_end = 6200, .vol = 0.072, .soft = 0.7 },
    .{ .wave = .triangle, .dur = 0.035, .freq = 1760, .vol = 0.04, .detune = 702 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4300, .freq_end = 7000, .vol = 0.072, .soft = 0.7 },
    .{ .wave = .triangle, .dur = 0.035, .freq = 1976, .vol = 0.04, .detune = 702 },
    .{ .wave = .noise, .dur = 0.03, .freq = 4900, .freq_end = 7800, .vol = 0.072, .soft = 0.7 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 2349, .vol = 0.04, .detune = 702 },
};
// a third of a turn, the thin blades: a slim swish past the ear
pub const vamp_whirl_turn: []const audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.045,
        .freq = 2100,
        .freq_end = 3900,
        .vol = 0.018,
        .vol_end = 0.092,
        .soft = 0.55,
        .attack = 0.01,
    },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 3900,
        .freq_end = 2000,
        .vol = 0.092,
        .soft = 0.55,
        .attack = 0,
    },
};
pub const vamp_whirl_cut: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 9400, .vol = 0.136, .vol_end = 0.064 },
    .{ .wave = .noise, .dur = 0.06, .freq = 1900, .freq_end = 900, .vol = 0.088, .soft = 0.45 },
};
// gone at once: the ring falls apart into drops
pub const vamp_whirl_gone: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.07, .freq = 3400, .freq_end = 1100, .vol = 0.088, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 760, .freq_end = 1100, .vol = 0.04 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 620, .freq_end = 940, .vol = 0.036 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 500, .freq_end = 800, .vol = 0.032 },
};
// the hold full: a chord closing round him
pub const vamp_whirl_full: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{
        .wave = .triangle,
        .dur = 0.045,
        .freq = 1175,
        .vol = 0.096,
        .vol_end = 0.064,
        .detune = 498,
    },
} ++ segment.ring(.{
    .wave = .triangle,
    .dur = 0.4,
    .freq = 1760,
    .vol = 0.112,
    .detune = 498,
    .attack = 0.002,
}, 17, 0.4));
// all of them let fly: a fan of blades leaving at once
pub const vamp_whirl_shot: []const audio_synth.Segment = &([_]audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.012,
        .freq = 8600,
        .vol = 0.208,
        .vol_end = 0.128,
        .attack = 0.001,
    },
    .{ .wave = .triangle, .dur = 0.05, .freq = 320, .freq_end = 120, .vol = 0.192 },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.24,
    .freq = 6400,
    .freq_end = 2200,
    .vol = 0.144,
    .vol_end = 0.016,
    .soft = 0.6,
    .attack = 0.004,
}, 29, 0.55));
pub const vamp_whirl_stick: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 7800, .vol = 0.16, .vol_end = 0.08 },
    .{ .wave = .triangle, .dur = 0.05, .freq = 260, .freq_end = 120, .vol = 0.16 },
    .{
        .wave = .triangle,
        .dur = 0.09,
        .freq = 1560,
        .freq_end = 1500,
        .vol = 0.04,
        .detune = 1758,
    },
};
