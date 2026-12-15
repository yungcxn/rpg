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

// the fire of the levels (the user 2026-12-13: "a real burn" at 2, "more advanced and
// exaggerated" at 3; 2026-12-15, round 3, the crack and thump were "cannon like": the pick c,
// a glint of the lamp lighting the flame, level 3 exaggerated more): each move's hum gets a
// bright glint, then a rounded breath of flame swelling with the blade and dying after it; 3 a
// rising pair of glints, a lower, longer, fuller flame and embers ticking off; the spin's
// turns the breath alone

// seconds the flame swells to the whoosh's loudest, then dies away (the whirl passes twice)
const Pass = struct { rise: f32, fall: f32 };

const swing_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.2 }};
const flick_fire = [_]Pass{.{ .rise = 0.03, .fall = 0.13 }};
const whirl_fire = [_]Pass{ .{ .rise = 0.05, .fall = 0.07 }, .{ .rise = 0.05, .fall = 0.12 } };
const late_fire = [_]Pass{.{ .rise = 0.1, .fall = 0.16 }};
const throw_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.3 }};
const spin_fire = [_]Pass{.{ .rise = 0.04, .fall = 0.06 }};

// the flame's top by level, and each move's share of it
const flame_top = [2]f32{ 0.13, 0.21 };
const late_gain = 0.8;
const throw_gain = 1.3;
const spin_gain = 1.1;

fn fire(
    comptime level: u8,
    comptime passes: []const Pass,
    comptime gain: f32,
    comptime lit: bool,
) []const engine_audio_synth.Segment {
    const hot = level == 3;
    const top = gain * flame_top[level - 2];
    var out: []const engine_audio_synth.Segment = &.{};
    if (lit) out = out ++ glints(hot, top);
    const glint_count: f32 = if (hot) 2 else 1;
    const lit_s: f32 = if (lit) glint_count * glint_s else 0;
    for (passes, 0..) |pass, i| {
        const cut = if (i == 0) lit_s else 0;
        out = out ++ breath(hot, .{ .rise = @max(pass.rise - cut, 0.01), .fall = pass.fall }, top);
    }
    if (hot and lit) out = out ++ &ember_tail(0.4 * top);
    const final = out[0..out.len].*;
    return &final;
}

// the lamp's glint: a short bright fifth rising; 3 two of them, a fourth apart
fn glints(comptime hot: bool, comptime top: f32) []const engine_audio_synth.Segment {
    const one = glint(2093, 0.7 * top);
    if (!hot) return &one;
    const two = glint(1568, 0.65 * top) ++ glint(2093, 0.75 * top);
    return &two;
}

const glint_s = 0.035;

fn glint(comptime hz: f32, comptime vol: f32) [1]engine_audio_synth.Segment {
    return .{.{
        .wave = .triangle,
        .dur = glint_s,
        .freq = hz,
        .freq_end = hz * 1.12,
        .vol = vol,
        .vol_end = 0.4 * vol,
        .detune = 702,
        .attack = 0.004,
    }};
}

// one rounded breath of flame over a pass: up with the blade, down after it, a slow flicker;
// hot burns lower and longer
fn breath(
    comptime hot: bool,
    comptime pass: Pass,
    comptime top: f32,
) []const engine_audio_synth.Segment {
    const low: f32 = if (hot) 0.72 else 1;
    const fall = if (hot) pass.fall * 1.6 else pass.fall;
    const up: engine_audio_synth.Segment = .{
        .wave = .noise,
        .dur = pass.rise,
        .freq = 1800 * low,
        .freq_end = 5200 * low,
        .vol = 0.1 * top,
        .vol_end = top,
        .soft = 0.4,
        .attack = 0.01,
    };
    const down = engine_audio_segment.with(up, .{
        .dur = fall,
        .freq = 5200 * low,
        .freq_end = 1400 * low,
        .vol = top,
        .vol_end = 0,
        .attack = 0,
    });
    const flicker: f32 = if (hot) 14 else 11;
    const out = engine_audio_segment.tremolo(up, flicker, 0.25) ++
        engine_audio_segment.tremolo(down, flicker, 0.3);
    return &out;
}

// embers ticking off after the flame dies, each further and fainter
fn ember_tail(comptime vol: f32) [8]engine_audio_synth.Segment {
    const ember: engine_audio_synth.Segment = .{
        .wave = .noise,
        .dur = 0.012,
        .freq = 6000,
        .vol = vol,
        .vol_end = 0.2 * vol,
        .soft = 0.5,
        .attack = 0.001,
    };
    return .{
        engine_audio_segment.rest(0.03),
        ember,
        engine_audio_segment.rest(0.045),
        fainter(ember, 7500, 0.7),
        engine_audio_segment.rest(0.06),
        fainter(ember, 5200, 0.5),
        engine_audio_segment.rest(0.08),
        fainter(ember, 8000, 0.3),
    };
}

fn fainter(
    comptime ember: engine_audio_synth.Segment,
    comptime hz: f32,
    comptime share: f32,
) engine_audio_synth.Segment {
    return engine_audio_segment.with(ember, .{
        .freq = hz,
        .vol = share * ember.vol,
        .vol_end = share * ember.vol_end,
    });
}

pub const glowy_fire_swing_2 = fire(2, &swing_fire, 1, true);
pub const glowy_fire_swing_3 = fire(3, &swing_fire, 1, true);
pub const glowy_fire_flick_2 = fire(2, &flick_fire, 1, true);
pub const glowy_fire_flick_3 = fire(3, &flick_fire, 1, true);
pub const glowy_fire_whirl_2 = fire(2, &whirl_fire, 1, true);
pub const glowy_fire_whirl_3 = fire(3, &whirl_fire, 1, true);
pub const glowy_fire_late_2 = fire(2, &late_fire, late_gain, true);
pub const glowy_fire_late_3 = fire(3, &late_fire, late_gain, true);
pub const glowy_fire_throw_2 = fire(2, &throw_fire, throw_gain, true);
pub const glowy_fire_throw_3 = fire(3, &throw_fire, throw_gain, true);
pub const glowy_fire_spin_2 = fire(2, &spin_fire, spin_gain, false);
pub const glowy_fire_spin_3 = fire(3, &spin_fire, spin_gain, false);

// the blade's hit by level: a short sear where the light touches, blooming into a warm note a
// fifth wide; 3 a longer sear, a glint flung up, a low note a twelfth wide ringing long, embers
pub const glowy_gleam_2: []const engine_audio_synth.Segment =
    sear(0.05, 9000, 0.17) ++ &bloom(523, 702, 0.35, 0.2);
pub const glowy_gleam_3: []const engine_audio_synth.Segment = sear(0.09, 8000, 0.24) ++
    &glint(1568, 0.16) ++ &bloom(392, 1902, 0.6, 0.34) ++ &ember_tail(0.09);

// a hot sear: a fluttering hiss, falling
fn sear(
    comptime dur: f32,
    comptime high: f32,
    comptime vol: f32,
) []const engine_audio_synth.Segment {
    const out = engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = dur,
        .freq = high,
        .freq_end = high * 0.55,
        .vol = vol,
        .soft = 0.5,
        .attack = 0.002,
    }, 38, 0.45);
    return &out;
}

// a warm note struck and left to ring, its second voice `interval` cents up
fn bloom(
    comptime hz: f32,
    comptime interval: f32,
    comptime dur: f32,
    comptime vol: f32,
) [10]engine_audio_synth.Segment {
    return engine_audio_segment.ring(.{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 1.01,
        .vol = vol,
        .detune = interval,
        .vibrato_hz = 5,
        .vibrato = 0.004,
        .attack = 0.006,
    }, 0, 0);
}
