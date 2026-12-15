//! the leopard's own sounds: soft pads, bound thumps, punches, kicks, a cat hiss, a saw rasp

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

fn puff(hz: f32, dur: f32, vol: f32, soft: f32) engine_audio_synth.Segment {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.5,
        .vol = vol,
        .soft = soft,
        .attack = 0.008,
    };
}

// retracted claws: a pad and nothing else (no claw clicks, the contrast to the wolf)
pub const leo_pad: []const engine_audio_synth.Segment = &.{puff(1000, 0.045, 0.12, 0.25)};
// the push off on all fours: a pad thump with a low body (claws stay in); noise clocked under
// about 700 hz reads as clicks to the meter
pub const leo_bound: []const engine_audio_synth.Segment = &.{
    puff(800, 0.06, 0.24, 0.2),
    .{ .wave = .triangle, .dur = 0.04, .freq = 100, .freq_end = 70, .vol = 0.14 },
};
// a bound coming down: the pad thump alone
pub const leo_thump: []const engine_audio_synth.Segment = &.{
    puff(800, 0.07, 0.28, 0.2),
    .{ .wave = .triangle, .dur = 0.05, .freq = 90, .freq_end = 60, .vol = 0.2 },
};
// the jab: a punch thump, air knocked aside with a low body under it
pub const leo_jab: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.04, .freq = 900, .freq_end = 450, .vol = 0.32, .soft = 0.3 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 110, .freq_end = 80, .vol = 0.26 },
};
// the kick: lower and longer, a tail whip swish after it
pub const leo_kick: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.055, .freq = 800, .freq_end = 400, .vol = 0.34, .soft = 0.25 },
    .{ .wave = .triangle, .dur = 0.045, .freq = 85, .freq_end = 55, .vol = 0.28 },
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 5000,
        .freq_end = 2000,
        .vol = 0.08,
        .soft = 0.55,
        .attack = 0.01,
    },
};
// a hit taken: a cat hiss with a sharp start falling into a snarl
pub const leo_hiss: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 4000,
        .freq_end = 7000,
        .vol = 0.24,
        .vol_end = 0.12,
        .soft = 0.7,
        .attack = 0.002,
    },
    .{
        .wave = .pulse,
        .dur = 0.1,
        .freq = 140,
        .freq_end = 110,
        .vol = 0.1,
        .duty = 0.125,
        .breath = 0.5,
        .formants = .{ 600, 1400 },
        .attack = 0.01,
    },
};
// tired: a chuff pair, two soft puffs through the nose
pub const leo_chuff: []const engine_audio_synth.Segment = &.{
    puff(1000, 0.06, 0.16, 0.2), engine_audio_segments.rest(0.07), puff(1000, 0.05, 0.12, 0.2),
};

fn stroke(hz: f32, vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .dur = 0.11,
        .freq = hz,
        .freq_end = hz * 0.85,
        .vol = vol,
        .duty = 0.125,
        .breath = 0.6,
        .formants = .{ 400, 1100 },
        .attack = 0.02,
    };
}

// the leopard's sawing call, quiet, three strokes: the rare idle sound
pub const leo_rasp: []const engine_audio_synth.Segment = &.{
    stroke(95, 0.12),
    engine_audio_segments.rest(0.06),
    stroke(92, 0.1),
    engine_audio_segments.rest(0.06),
    stroke(88, 0.08),
};
