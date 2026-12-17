//! the combo's sounds: a step accent, a long chain's cadence; timbres: bell, blip, ratchet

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

// a: a small bell struck a note higher each step; the cadence strikes the fifth, rings the root
pub const combo_step: []const Seg = bell(top, 0.2, 0.24, 0);
pub const combo_end: []const Seg = bell(fifth * 2, 0.12, 0.23, 0) ++ bell(top, 0.6, 0.28, 5);

// b: a chip blip, a grace note a fourth under into the step's note; the cadence an arpeggio up
// the chord, its top held and fading with a slight wobble
pub const combo_step_blip: []const Seg = &.{
    blip(top * fourth_down, 0.02, 0.08),
    blip(top, 0.07, 0.094),
};
pub const combo_end_blip: []const Seg = &.{
    blip(root, 0.04, 0.072),
    blip(third, 0.04, 0.072),
    blip(fifth, 0.04, 0.076),
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.24,
        .freq = top,
        .vol = 0.086,
        .vibrato_hz = 6,
        .vibrato = 0.008,
        .attack = 0.002,
    },
};

// c: the hit numbers' drum indexing a notch: a clack, a click and its tone; the cadence the drum
// spun down to a stop, a register's ding
pub const combo_step_ratchet: []const Seg = &(part.relay(top * 2, 0.18) ++
    [_]Seg{engine_audio_segment.rest(0.014)} ++ part.relay(top, 0.21) ++ [_]Seg{.{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.05,
    .freq = top,
    .vol = 0.13,
    .attack = 0.001,
}});
pub const combo_end_ratchet: []const Seg = spin ++ bell(top, 0.45, 0.27, 7);

const spin_clicks = 6;
const spin = blk: {
    var out: []const Seg = &.{};
    var gap: f32 = 0.018;
    for (0..spin_clicks) |_| {
        out = out ++ part.relay(top * 2, 0.19) ++ [_]Seg{engine_audio_segment.rest(gap)};
        gap *= 1.35;
    }
    break :blk out;
};
