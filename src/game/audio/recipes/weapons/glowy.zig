//! chip recipes of Glowy: a courier's light blade, its hum, the boomerang throw and its catch

const synth = @import("synth");

// the swing: the hum, low and bending down as the blade passes
pub const swing_glowy: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.18,
        .freq = 230,
        .freq_end = 170,
        .vol = 0.1,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};
// Glowy's: its hum bent by the move (a quick rise, a doppler, a gathering)
pub const glowy_flick: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 260,
        .freq_end = 340,
        .vol = 0.1,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};
pub const glowy_whirl: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 190,
        .freq_end = 260,
        .vol = 0.05,
        .vol_end = 0.11,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.14,
        .freq = 260,
        .freq_end = 160,
        .vol = 0.11,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.05, .freq = 9000, .vol = 0.04, .soft = 0.5 },
};
pub const glowy_late: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.08,
        .freq = 140,
        .freq_end = 170,
        .vol = 0,
        .vol_end = 0.06,
        .detune = 30,
        .vibrato_hz = 20,
        .vibrato = 0.02,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.16,
        .freq = 240,
        .freq_end = 165,
        .vol = 0.11,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 9000, .vol = 0.05, .soft = 0.5 },
};

// the throw: a grunt of effort under a rush of air, the hum dropping away as the blade leaves
// the hand (a doppler)
pub const glowy_throw: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 120, .freq_end = 70, .vol = 0.22, .attack = 0.002 },
    .{ .wave = .noise, .dur = 0.1, .freq = 3500, .freq_end = 900, .vol = 0.2, .soft = 0.4 },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.22,
        .freq = 300,
        .freq_end = 120,
        .vol = 0.12,
        .vol_end = 0.01,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
};
// one turn of the thrown blade past the ear: air swelling and falling over the hum (played a
// turn at a time, pitch and gain by its speed: the wub of a boomerang)
pub const glowy_spin: []const synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 1800,
        .freq_end = 2600,
        .vol = 0.02,
        .vol_end = 0.13,
        .soft = 0.35,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 2600, .freq_end = 1400, .vol = 0.13, .soft = 0.35 },
};
// the thrown blade bites into a body: a dull thunk, then the stuck blade quivering
pub const glowy_stick: []const synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.05, .freq = 190, .freq_end = 60, .vol = 0.4, .attack = 0.001 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1600, .freq_end = 400, .vol = 0.16, .soft = 0.3 },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.2,
        .freq = 320,
        .freq_end = 300,
        .vol = 0.07,
        .vol_end = 0.0,
        .detune = 30,
        .vibrato_hz = 18,
        .vibrato = 0.08,
    },
};
// the thrown blade strikes a wall: a bright chip off stone, a short ring, the hum shaken
pub const glowy_wall: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 9000, .freq_end = 3000, .vol = 0.24, .soft = 0.7 },
    .{
        .wave = .triangle,
        .dur = 0.09,
        .freq = 1400,
        .freq_end = 1320,
        .vol = 0.12,
        .vol_end = 0.02,
        .detune = 1758,
        .attack = 0.001,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.14,
        .freq = 300,
        .freq_end = 280,
        .vol = 0.05,
        .vol_end = 0.0,
        .detune = 30,
        .vibrato_hz = 22,
        .vibrato = 0.07,
    },
};
// the call home: a short rising whistle, the hum turning toward the hand
pub const glowy_recall: []const synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.07,
        .freq = 900,
        .freq_end = 1500,
        .vol = 0.05,
        .vol_end = 0.07,
        .attack = 0.004,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 170,
        .freq_end = 260,
        .vol = 0.08,
        .vol_end = 0.02,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
};
// the catch: the hilt slapped into the palm, the hum settling back in the hand
pub const glowy_catch: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 4000, .vol = 0.36, .soft = 0.55, .attack = 0.001 },
    .{ .wave = .noise, .dur = 0.045, .freq = 1400, .freq_end = 600, .vol = 0.12, .soft = 0.3 },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 190,
        .freq_end = 160,
        .vol = 0.07,
        .vol_end = 0.0,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
};
// the catch timed into the cut: the same slap, a bright chime for the skill (two rings a
// fifth apart), the hum flung up into the cut
pub const glowy_catch_cut: []const synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 4000, .vol = 0.36, .soft = 0.55, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 1760,
        .freq_end = 1750,
        .vol = 0.14,
        .vol_end = 0.08,
        .detune = 1758,
        .attack = 0.001,
    },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 2640,
        .freq_end = 2620,
        .vol = 0.1,
        .vol_end = 0.0,
        .detune = 1758,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.12,
        .freq = 200,
        .freq_end = 320,
        .vol = 0.06,
        .vol_end = 0.1,
        .detune = 30,
        .vibrato_hz = 35,
        .vibrato = 0.03,
    },
};
