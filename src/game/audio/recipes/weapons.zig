//! chip recipes of the weapons: swings, hits, bolts, nova and parry

const engine_audio_synth = @import("engine:audio/synth.zig");

// a blade's held charge comes full: a small bright ting, a fifth up rung on
pub const blade_ready: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.035, .freq = 2637, .vol = 0.11, .vol_end = 0.08, .detune = 7 },
    .{ .wave = .triangle, .dur = 0.2, .freq = 3951, .vol = 0.09, .detune = 7 },
};

pub const swing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 2500,
        .freq_end = 9000,
        .vol = 0.05,
        .vol_end = 0.16,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.09, .freq = 9000, .freq_end = 2000, .vol = 0.16, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 1900, .freq_end = 1750, .vol = 0.03, .soft = 0.8 },
};

pub const thwack: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 180, .freq_end = 90, .vol = 0.4, .detune = 25 },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.12, .soft = 0.4 },
};

pub const clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 11000, .vol = 0.14, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.18,
        .freq = 2350,
        .freq_end = 2300,
        .vol = 0.12,
        .detune = 18,
        .vibrato_hz = 30,
        .vibrato = 0.004,
    },
};

pub const swing_bridgebreaker: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 1500,
        .freq_end = 5000,
        .vol = 0.06,
        .vol_end = 0.2,
        .soft = 0.45,
    },
    .{ .wave = .noise, .dur = 0.14, .freq = 5000, .freq_end = 1200, .vol = 0.2, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 400, .freq_end = 300, .vol = 0.06 },
};
// the back cut: a short high flick as the blade whips up and away
pub const swing_flick: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 4000,
        .freq_end = 11000,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.07, .freq = 11000, .freq_end = 3000, .vol = 0.15, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 2400, .freq_end = 2200, .vol = 0.025, .soft = 0.8 },
};
// the turn: the spin passes the ear twice, the second pass the cut
pub const swing_whirl: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 1500,
        .freq_end = 4000,
        .vol = 0.03,
        .vol_end = 0.1,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 4000,
        .freq_end = 2500,
        .vol = 0.1,
        .vol_end = 0.06,
        .soft = 0.45,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 3000,
        .freq_end = 9500,
        .vol = 0.06,
        .vol_end = 0.17,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 9500, .freq_end = 1800, .vol = 0.17, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.1, .freq = 1900, .freq_end = 1700, .vol = 0.03, .soft = 0.8 },
};
// the late chop: a low draw while the coil holds, then the cut
pub const swing_late: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 800,
        .freq_end = 2000,
        .vol = 0,
        .vol_end = 0.06,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 2500,
        .freq_end = 9000,
        .vol = 0.06,
        .vol_end = 0.17,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 9000, .freq_end = 1800, .vol = 0.17, .soft = 0.45 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 1700, .freq_end = 1550, .vol = 0.035, .soft = 0.8 },
};
// Bridgebreaker's long lunge: the back foot plants, the coil, the drive
pub const lunge_bridgebreaker: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 90, .vol = 0.2, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 600,
        .freq_end = 1500,
        .vol = 0.04,
        .vol_end = 0.08,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 1500,
        .freq_end = 5500,
        .vol = 0.08,
        .vol_end = 0.22,
        .soft = 0.4,
    },
    .{ .wave = .noise, .dur = 0.13, .freq = 5500, .freq_end = 1000, .vol = 0.22, .soft = 0.4 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 380, .freq_end = 280, .vol = 0.06 },
};
pub const bolt: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 10000, .vol = 0.08, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 1800,
        .freq_end = 600,
        .vol = 0.12,
        .detune = 15,
    },
};
pub const bolt_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.08, .freq = 8000, .freq_end = 2000, .vol = 0.14, .soft = 0.6 },
    .{ .wave = .triangle, .dur = 0.06, .freq = 600, .freq_end = 200, .vol = 0.1 },
};
pub const nova: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.25, .freq = 160, .freq_end = 50, .vol = 0.35, .detune = 20 },
    .{ .wave = .noise, .dur = 0.3, .freq = 3000, .freq_end = 400, .vol = 0.16, .soft = 0.4 },
};
// a landed parry, one of three a time with a pitch wander (the user 2026-12-13: "ting and
// shwing and whats in between flexibly randomized"), each a ring over a body layer: ting climbs
// a major chord to a bright ring; shwing slides up off the blade into a ring rising a half
// step; blend a short swish into two climbing notes and the ring
pub const parry_ting: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 16000, .vol = 0.22, .vol_end = 0.14, .soft = 0.9 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 1568, .vol = 0.2, .vol_end = 0.12 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.05, .freq = 2093, .vol = 0.2, .vol_end = 0.12 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.3,
        .freq = 2637,
        .freq_end = 2700,
        .vol = 0.17,
        .detune = 6,
    },
};
pub const parry_ting_body: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 200, .freq_end = 80, .vol = 0.32, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.06, .freq = 6000, .freq_end = 9000, .vol = 0.1, .soft = 0.6 },
};
pub const parry_blend: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.045,
        .freq = 4000,
        .freq_end = 13000,
        .vol = 0.2,
        .vol_end = 0.14,
        .soft = 0.7,
    },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.045, .freq = 2093, .vol = 0.19, .vol_end = 0.12 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .duty_end = 0.25,
        .dur = 0.3,
        .freq = 2637,
        .freq_end = 2750,
        .vol = 0.17,
        .detune = 7,
    },
};
pub const parry_blend_body: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 13000, .vol = 0.22, .vol_end = 0.15 },
    .{ .wave = .triangle, .dur = 0.075, .freq = 210, .freq_end = 85, .vol = 0.32, .vol_end = 0.08 },
};
pub const parry_shwing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 3000,
        .freq_end = 14000,
        .vol = 0.2,
        .vol_end = 0.14,
        .soft = 0.7,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.32,
        .freq = 2637,
        .freq_end = 2794,
        .vol = 0.18,
        .detune = 8,
    },
};
pub const parry_shwing_body: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 12000, .vol = 0.24, .vol_end = 0.16 },
    .{ .wave = .triangle, .dur = 0.08, .freq = 220, .freq_end = 90, .vol = 0.32, .vol_end = 0.08 },
};
