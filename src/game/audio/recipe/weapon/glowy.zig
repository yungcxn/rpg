//! chip recipes of Glowy: a courier's light blade, its hum, the boomerang throw and its catch

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the swing: the hum, low and bending down as the blade passes
pub const swing_glowy: []const engine_audio_synth.Segment = &.{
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
pub const glowy_flick: []const engine_audio_synth.Segment = &.{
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
pub const glowy_whirl: []const engine_audio_synth.Segment = &.{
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
pub const glowy_late: []const engine_audio_synth.Segment = &.{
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
pub const glowy_throw: []const engine_audio_synth.Segment = &.{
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
pub const glowy_spin: []const engine_audio_synth.Segment = &.{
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
pub const glowy_stick: []const engine_audio_synth.Segment = &.{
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
pub const glowy_wall: []const engine_audio_synth.Segment = &.{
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
pub const glowy_recall: []const engine_audio_synth.Segment = &.{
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
pub const glowy_catch: []const engine_audio_synth.Segment = &.{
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
pub const glowy_catch_cut: []const engine_audio_synth.Segment = &.{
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

// the fire of the levels (the user 2026-12-13: "a real burn" at level 2, "more advanced and
// exaggerated" at 3): a layer under each move's hum that follows its whoosh, level 3 opening on
// a flare's crack, hotter and lower, popping more, leaving embers; the spin's without the crack
// and the embers; a gas flare's hiss (the user's pick over a torch's crackle and a roar)

// seconds the fire swells to the whoosh's loudest, then dies away (the whirl passes twice)
const Pass = struct { rise: f32, fall: f32 };

const swing_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.2 }};
const flick_fire = [_]Pass{.{ .rise = 0.03, .fall = 0.13 }};
const whirl_fire = [_]Pass{ .{ .rise = 0.05, .fall = 0.07 }, .{ .rise = 0.05, .fall = 0.12 } };
const late_fire = [_]Pass{.{ .rise = 0.1, .fall = 0.16 }};
const throw_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.3 }};
const spin_fire = Pass{ .rise = 0.04, .fall = 0.06 };

// each move's fire times this sits level 2 about as loud as its hum (test_mix.zig Glowy's fire;
// the user 2026-12-14: 3 to 8 lu under it was lost in play)
const fire_gain = 1.86;
const late_gain = 0.8 * fire_gain;
const throw_gain = 1.4 * fire_gain;
const spin_gain = 1.2 * fire_gain;

const flare_crack = [_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.012,
        .freq = 12000,
        .freq_end = 4000,
        .vol = 0.26,
        .soft = 0.8,
        .attack = 0.001,
    },
    .{ .wave = .triangle, .dur = 0.03, .freq = 130, .freq_end = 70, .vol = 0.26, .vol_end = 0.02 },
};
const embers = [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.06, .freq = 1000, .vol = 0.01, .vol_end = 0.05, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.006, .freq = 7000, .vol = 0.045, .vol_end = 0.04, .soft = 0.2 },
    .{ .wave = .noise, .dur = 0.07, .freq = 1100, .vol = 0.035, .vol_end = 0.02, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.006, .freq = 5500, .vol = 0.03, .vol_end = 0.025, .soft = 0.2 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1000, .vol = 0.02, .soft = 0.5 },
};
const pop_s = 0.007;
const flame_vol = 0.07;
// level 3 burns this much louder: with its crack and embers 3 lu or more over level 2
const hot_gain = 1.5;
const crack_s = flare_crack[0].dur + flare_crack[1].dur;

fn fire(
    comptime hot: bool,
    comptime passes: []const Pass,
    comptime gain: f32,
) []const engine_audio_synth.Segment {
    var out: []const engine_audio_synth.Segment = if (hot) &flare_crack else &.{};
    for (passes, 0..) |pass, i| {
        const cut: f32 = if (hot and i == 0) crack_s else 0;
        out = out ++ flame(hot, .{ .rise = @max(pass.rise - cut, 0.01), .fall = pass.fall });
    }
    if (hot) out = out ++ &embers;
    const final = engine_audio_segment.at_gain(out[0..out.len].*, gain);
    return &final;
}

// one swell of fire: up to the whoosh's loudest, then down in pieces, each opening on a pop
fn flame(comptime hot: bool, comptime pass: Pass) []const engine_audio_synth.Segment {
    const pops = if (hot) 3 else 2;
    const pop_share = 0.7;
    const top: f32 = if (hot) hot_gain * flame_vol else flame_vol;
    const rise = body(hot, pass.rise, .{ 0.4, 1 }, .{ 0.15 * top, top });
    var out: []const engine_audio_synth.Segment =
        &engine_audio_segment.tremolo(rise, flutter(hot), flutter_depth);
    const piece = (pass.fall - pops * pop_s) / pops;
    for (0..pops) |k| {
        const from = 1 - @as(f32, @floatFromInt(k)) / pops;
        const to = 1 - @as(f32, @floatFromInt(k + 1)) / pops;
        const loud = pop_share * top * from;
        const pop: engine_audio_synth.Segment = .{
            .wave = .noise,
            .dur = pop_s,
            .freq = 6500 - 700 * @as(f32, @floatFromInt(k)),
            .vol = loud,
            .vol_end = loud,
            .soft = 0.2,
        };
        const fall = body(hot, piece, .{ from, to }, .{ top * from, top * to });
        out = out ++ [_]engine_audio_synth.Segment{pop} ++ &engine_audio_segment.tremolo(
            fall,
            flutter(hot),
            flutter_depth,
        );
    }
    const final = out[0..out.len].*;
    return &final;
}

const flutter_depth = 0.5;

// the flames' flicker in hz: faster when hot
fn flutter(comptime hot: bool) f32 {
    return if (hot) 28 else 22;
}

// the fire's own sound over `dur`, `heat` 1 at the whoosh's loudest, 0 died away; hot burns
// lower and rougher
fn body(
    comptime hot: bool,
    comptime dur: f32,
    comptime heat: [2]f32,
    comptime vol: [2]f32,
) engine_audio_synth.Segment {
    const low: f32 = if (hot) 0.8 else 1;
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = low * (2000 + 4000 * heat[0]),
        .freq_end = low * (2000 + 4000 * heat[1]),
        .vol = vol[0],
        .vol_end = vol[1],
        .soft = 0.45,
    };
}

pub const glowy_fire_swing_2 = fire(false, &swing_fire, fire_gain);
pub const glowy_fire_swing_3 = fire(true, &swing_fire, fire_gain);
pub const glowy_fire_flick_2 = fire(false, &flick_fire, fire_gain);
pub const glowy_fire_flick_3 = fire(true, &flick_fire, fire_gain);
pub const glowy_fire_whirl_2 = fire(false, &whirl_fire, fire_gain);
pub const glowy_fire_whirl_3 = fire(true, &whirl_fire, fire_gain);
pub const glowy_fire_late_2 = fire(false, &late_fire, late_gain);
pub const glowy_fire_late_3 = fire(true, &late_fire, late_gain);
pub const glowy_fire_throw_2 = fire(false, &throw_fire, throw_gain);
pub const glowy_fire_throw_3 = fire(true, &throw_fire, throw_gain);
pub const glowy_fire_spin_2 = spin(false);
pub const glowy_fire_spin_3 = spin(true);

fn spin(comptime hot: bool) []const engine_audio_synth.Segment {
    const final = engine_audio_segment.at_gain(flame(hot, spin_fire)[0..].*, spin_gain);
    return &final;
}

// the blade's light gleams on what it strikes, by level (fight/weapon/glowy.zig levels; the user
// 2026-12-15: elegant and satisfying, the flare "does not fit at all"): a tick, a warm glow
// swelling up, then a clear note; level 3 rises through a chord, d6 g6 d7
pub const glowy_gleam_2: []const engine_audio_synth.Segment = &.{
    gleam_tick,
    .{
        .wave = .triangle,
        .dur = 0.035,
        .freq = 220,
        .freq_end = 440,
        .vol = 0.076,
        .vol_end = 0.167,
        .detune = 12,
        .attack = 0.004,
    },
    gleam_note(1568, 0.22, 0.167),
};
pub const glowy_gleam_3: []const engine_audio_synth.Segment = &.{
    gleam_tick,
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 165,
        .freq_end = 495,
        .vol = 0.065,
        .vol_end = 0.14,
        .detune = 12,
        .attack = 0.004,
    },
    .{ .wave = .triangle, .dur = 0.03, .freq = 1175, .vol = 0.14, .vol_end = 0.14, .detune = 7 },
    .{ .wave = .triangle, .dur = 0.03, .freq = 1568, .vol = 0.14, .vol_end = 0.14, .detune = 7 },
    gleam_note(2349, 0.3, 0.14),
};

const gleam_tick: engine_audio_synth.Segment =
    .{ .wave = .noise, .dur = 0.003, .freq = 11000, .vol = 0.2, .attack = 0.0008 };

fn gleam_note(comptime hz: f32, comptime dur: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.997,
        .vol = vol,
        .detune = 7,
        .vibrato_hz = 5,
        .vibrato = 0.004,
    };
}
