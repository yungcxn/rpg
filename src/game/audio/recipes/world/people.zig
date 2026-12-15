//! chip recipes of the people's bodies: the princess's startled gasp, her skirt and her step

const engine_audio_synth = @import("engine:audio/synth.zig");

// a voiced "oh!", the pitch jumping up and falling back
pub const princess_gasp: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .dur = 0.025,
        .freq = 560,
        .freq_end = 700,
        .vol = 0.18,
        .vol_end = 0.19,
        .formants = .{ 550, 950 },
        .breath = 0.25,
        .chest = 0.4,
    },
    .{
        .wave = .pulse,
        .dur = 0.09,
        .freq = 700,
        .freq_end = 610,
        .vol = 0.19,
        .formants = .{ 500, 900 },
        .breath = 0.2,
        .chest = 0.4,
    },
};

// the skirt swung back with her step: soft cloth air, swelling and gone
pub const princess_swish: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 2500,
        .freq_end = 5000,
        .vol = 0.03,
        .vol_end = 0.12,
        .soft = 0.3,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 5000, .freq_end = 3000, .vol = 0.12, .soft = 0.3 },
};

// her light step on the grass she stands on: a short soft brush, higher than the player's
pub const princess_step: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.035, .freq = 6400, .freq_end = 3400, .vol = 0.18, .soft = 0.3 },
};
