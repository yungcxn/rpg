//! the combo's sounds: a step accent, a long chain's cadence; a bell, a blip, a ratchet in one

// a step is made at the scale's top note, the mixer plays it down to the step's

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");
const part = @import("part.zig");

const Seg = engine_audio_synth.Segment;

// the key: the steps climb from e4 to e5 (fx/Combo.zig scale); under 700 hz a held tone does
// not squeak (kb/sound.txt)
const root = 329.63;
const third = 415.3;
const fifth = 493.88;
const top = 659.26;
// a fourth below, a grace note up into the note
const fourth_down = 1.0 / 1.335;
// the bell's partial (part.ting's)
const partial = 1758;

fn strike(comptime vol: f32) Seg {
    return .{
        .wave = .noise,
        .dur = 0.003,
        .freq = 9000,
        .vol = vol,
        .vol_end = vol * 0.4,
        .soft = 0.5,
        .attack = 0.0005,
    };
}

fn bell(comptime hz: f32, comptime dur: f32, comptime vol: f32, comptime beat: f32) []const Seg {
    return &([_]Seg{strike(vol * 0.35)} ++ engine_audio_segment.ring(.{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .vol = vol,
        .detune = partial,
        .attack = 0.001,
    }, beat, 0.25));
}

fn blip(comptime hz: f32, comptime dur: f32, comptime vol: f32) Seg {
    return .{
        .wave = .pulse,
        .duty = 0.125,
        .duty_end = 0.25,
        .dur = dur,
        .freq = hz,
        .vol = vol,
        .vol_end = vol * 0.6,
        .attack = 0.002,
    };
}

// the bell, the blip and the ratchet as one (the user 2026-12-17: "combine all of them"): the
// drum's clack the attack, a grace note a fourth under and a pulse the body, a small bell's ring
// the tail; the cadence the drum spun down, a chip arpeggio up the chord, the bell ringing the root
pub const combo_step: []const Seg = &(part.relay(top * 2, 0.15) ++ [_]Seg{
    blip(top * fourth_down, 0.015, 0.07),
    blip(top, 0.03, 0.08),
}) ++ bell(top, 0.16, 0.18, 0);
pub const combo_end: []const Seg = spin(4, 0.15) ++ &[_]Seg{
    blip(root, 0.035, 0.06),
    blip(third, 0.035, 0.06),
    blip(fifth, 0.035, 0.064),
} ++ bell(top, 0.5, 0.24, 5);

// the drum's notches ticking past, each gap longer: it slows to a stop
fn spin(comptime clicks: usize, comptime vol: f32) []const Seg {
    var out: []const Seg = &.{};
    var gap: f32 = 0.018;
    for (0..clicks) |_| {
        out = out ++ part.relay(top * 2, vol) ++ [_]Seg{engine_audio_segment.rest(gap)};
        gap *= 1.35;
    }
    return out;
}
