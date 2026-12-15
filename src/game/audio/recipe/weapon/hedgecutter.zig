//! chip recipes of the Hedgecutter: its blade levels, the hedge wall rising, snagging, withering

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// soil breaks, the canes whip up scratching, two tips snap taut
pub const hedge_rise: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 1400, .freq_end = 700, .vol = 0.3, .vol_end = 0.18 },
    .{
        .wave = .noise,
        .dur = 0.11,
        .freq = 2200,
        .freq_end = 5600,
        .vol = 0.12,
        .vol_end = 0.24,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.012, .freq = 9000, .vol = 0.26, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.01, .freq = 7600, .vol = 0.18, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.05, .freq = 4000, .freq_end = 2500, .vol = 0.06, .soft = 0.6 },
};

// thorns rake a mob's shell: a rasp under a tearing hiss
pub const thorn_snag: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 10000, .vol = 0.3, .attack = 0.0008 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.09,
        .freq = 190,
        .freq_end = 150,
        .vol = 0.16,
        .vol_end = 0.06,
    },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 6200,
        .freq_end = 3000,
        .vol = 0.2,
        .vol_end = 0.03,
        .soft = 0.4,
    },
};

// the canes dry and crackle, fainter and further apart
pub const hedge_wither: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 6000, .vol = 0.12, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.05, .freq = 6000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 5200, .vol = 0.1, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.03, .freq = 5200, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 4600, .vol = 0.08, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.08, .freq = 4600, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 4000, .vol = 0.06, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.11, .freq = 4000, .vol = 0 },
    .{ .wave = .noise, .dur = 0.008, .freq = 3400, .vol = 0.04, .soft = 0.4 },
};

// the blade levels' layers (fight/weapon/hedgecutter.zig sounds.levels)
// 1 the billhook: its hook catches in the plate and tears out, a short jagged metal scrape
pub const hedge_hook_tear: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 9000, .vol = 0.253, .attack = 0.001 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.09,
        .freq = 1500,
        .freq_end = 820,
        .vol = 0.184,
        .vol_end = 0.023,
        .detune = 45,
        .vibrato_hz = 60,
        .vibrato = 0.03,
        .soft = 0.6,
    },
};
// 2 the wire slasher: the taut wire edge sings through the air
pub const hedge_wire_whine: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 3100,
        .freq_end = 3800,
        .vol = 0.036,
        .vol_end = 0.178,
        .vibrato_hz = 40,
        .vibrato = 0.006,
        .detune = 14,
    },
    .{
        .wave = .triangle,
        .dur = 0.1,
        .freq = 3800,
        .freq_end = 2900,
        .vol = 0.178,
        .vibrato_hz = 40,
        .vibrato = 0.006,
        .detune = 14,
    },
};
// the wire struck taut on a plate: a twang bending down into a wobbling ring
pub const hedge_wire_twang: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 8000, .vol = 0.144, .attack = 0.001 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.03,
        .freq = 700,
        .freq_end = 560,
        .vol = 0.158,
        .vol_end = 0.13,
        .detune = 9,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.24,
        .freq = 560,
        .freq_end = 548,
        .vol = 0.13,
        .vibrato_hz = 9,
        .vibrato = 0.012,
        .detune = 9,
    },
};
// 3 the saw back: its teeth rasp through the air
pub const hedge_saw_rasp: []const engine_audio_synth.Segment = &(engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.05,
    .freq = 3000,
    .freq_end = 4800,
    .vol = 0.054,
    .vol_end = 0.216,
    .soft = 0.6,
}, 42, 0.75) ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 4800,
    .freq_end = 2600,
    .vol = 0.216,
    .soft = 0.55,
}, 42, 0.75));
// the teeth bite and drag out: a tick, then two strokes of tearing rasp
pub const hedge_saw_tear: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.005, .freq = 10000, .vol = 0.209, .attack = 0.001 },
} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.06,
    .freq = 5200,
    .freq_end = 3800,
    .vol = 0.226,
    .vol_end = 0.157,
    .soft = 0.6,
}, 60, 0.8) ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 3600,
    .freq_end = 2200,
    .vol = 0.174,
    .soft = 0.5,
}, 46, 0.8));
