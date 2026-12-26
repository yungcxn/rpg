//! chip recipes of the cyborg: the thruster dash, its servo, the boots

const audio_synth = @import("engine:audio/synth.zig");

/// recipes kept unwired (no Id names them; recipe.zig checks every family's own)
pub const spare = struct {
    // the first cyborg dash, before the user had it pitched down (2026-12-06); kept unwired for the
    // vampire's bat or change: relay clack, a low kick, then the jet swelling to a hiss
    pub const high_jet_dash: []const audio_synth.Segment = &.{
        .{ .wave = .noise, .dur = 0.006, .freq = 9000, .vol = 0.2, .soft = 0.8, .attack = 0.001 },
        .{ .wave = .triangle, .dur = 0.035, .freq = 150, .freq_end = 70, .vol = 0.38 },
        .{
            .wave = .noise,
            .dur = 0.05,
            .freq = 1400,
            .freq_end = 5200,
            .vol = 0.08,
            .vol_end = 0.35,
            .soft = 0.45,
        },
        .{ .wave = .noise, .dur = 0.08, .freq = 5200, .freq_end = 3600, .vol = 0.35, .soft = 0.5 },
        .{ .wave = .noise, .dur = 0.16, .freq = 3600, .freq_end = 1200, .vol = 0.2, .soft = 0.4 },
    };
    // the servo that rode the high jet, an octave over the mobs' whine
    pub const high_jet_servo: []const audio_synth.Segment = &.{
        .{ .wave = .noise, .dur = 0.012, .freq = 1000, .vol = 0 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.09,
            .freq = 1180,
            .freq_end = 1760,
            .vol = 0.032,
            .vol_end = 0.11,
            .detune = 14,
            .vibrato_hz = 40,
            .vibrato = 0.006,
        },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.12,
            .freq = 1760,
            .freq_end = 1640,
            .vol = 0.11,
        },
    };
};

// a crushed attack: a few ms of low square drowned in white noise, the hard edge an action
// sound starts on (16 bit sfx habit: the transient carries the punch, the body the weight)
fn crack(comptime hz: f32, comptime vol: f32) audio_synth.Segment {
    return .{
        .wave = .pulse,
        .dur = 0.009,
        .freq = hz,
        .freq_end = hz * 0.6,
        .vol = vol,
        .vol_end = vol * 0.8,
        .breath = 0.65,
        .attack = 0.0005,
    };
}

// the user 2026-12-07: the dash still squeaked; measured: the servo was a thin 12.5% pulse
// chirping up 940 -> 1310 hz with nothing under 1 khz, and the jet's noise clock swept up 1 ->
// 3.9 khz in 55 ms; now no part rises: a crushed thump, the jet's clock only falls, and the
// servo whirs an octave under the mobs (plans/forms.txt)
pub const cyborg_dash: []const audio_synth.Segment = &.{
    crack(170, 0.38),
    .{
        .wave = .pulse,
        .dur = 0.03,
        .freq = 150,
        .freq_end = 100,
        .vol = 0.36,
        .vol_end = 0.27,
        .breath = 0.45,
        .soft = 0.45,
        .detune = 30,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 2600, .freq_end = 1700, .vol = 0.32, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.2, .freq = 1700, .freq_end = 800, .vol = 0.23, .soft = 0.3 },
};
// the servo layer under the jet: a square whir settling a little, fattened by a beating voice
pub const cyborg_servo: []const audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .dur = 0.05,
        .freq = 118,
        .freq_end = 104,
        .vol = 0.07,
        .vol_end = 0.17,
        .detune = 25,
        .soft = 0.3,
        .attack = 0.01,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .duty_end = 0.3,
        .dur = 0.2,
        .freq = 104,
        .freq_end = 100,
        .vol = 0.17,
        .detune = 25,
        .soft = 0.3,
        .vibrato_hz = 18,
        .vibrato = 0.01,
    },
};
// small on purpose: a heel plate clack, a short low knock, the vents puffing out
pub const cyborg_land: []const audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 10000, .vol = 0.16, .soft = 0.8, .attack = 0.001 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 130, .freq_end = 65, .vol = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = 2100, .freq_end = 2000, .vol = 0.04 },
    .{ .wave = .noise, .dur = 0.1, .freq = 4200, .freq_end = 2200, .vol = 0.07, .soft = 0.35 },
};
