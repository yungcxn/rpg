//! chip recipes of Glowy: a courier's light blade, its hum, the boomerang throw and its catch

const synth = @import("synth");
const parts = @import("../parts.zig");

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

// the fire of the levels (the user 2026-12-13: "a real burn" at level 2, "more advanced and
// exaggerated" at 3): a layer under each move's hum that follows its whoosh, level 3 opening on
// a flare's crack, hotter and lower, popping more, leaving embers; the spin's without the crack
// and the embers; three characters for the page: a a torch's crackle, b a flame's roar, c a
// gas flare's hiss
const FireStyle = enum { torch, roar, flare };
// seconds the fire swells to the whoosh's loudest, then dies away (the whirl passes twice)
const Pass = struct { rise: f32, fall: f32 };

const swing_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.2 }};
const flick_fire = [_]Pass{.{ .rise = 0.03, .fall = 0.13 }};
const whirl_fire = [_]Pass{ .{ .rise = 0.05, .fall = 0.07 }, .{ .rise = 0.05, .fall = 0.12 } };
const late_fire = [_]Pass{.{ .rise = 0.1, .fall = 0.16 }};
const throw_fire = [_]Pass{.{ .rise = 0.05, .fall = 0.3 }};
const spin_fire = Pass{ .rise = 0.04, .fall = 0.06 };

const flare_crack = [_]synth.Segment{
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
const embers = [_]synth.Segment{
    .{ .wave = .noise, .dur = 0.06, .freq = 1000, .vol = 0.01, .vol_end = 0.05, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.006, .freq = 7000, .vol = 0.045, .vol_end = 0.04, .soft = 0.2 },
    .{ .wave = .noise, .dur = 0.07, .freq = 1100, .vol = 0.035, .vol_end = 0.02, .soft = 0.5 },
    .{ .wave = .noise, .dur = 0.006, .freq = 5500, .vol = 0.03, .vol_end = 0.025, .soft = 0.2 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1000, .vol = 0.02, .soft = 0.5 },
};
const pop_s = 0.007;
const crack_s = flare_crack[0].dur + flare_crack[1].dur;

fn fire(
    comptime style: FireStyle,
    comptime hot: bool,
    comptime passes: []const Pass,
) []const synth.Segment {
    var out: []const synth.Segment = if (hot) &flare_crack else &.{};
    for (passes, 0..) |pass, i| {
        const cut: f32 = if (hot and i == 0) crack_s else 0;
        out = out ++ flame(style, hot, .{ .rise = @max(pass.rise - cut, 0.01), .fall = pass.fall });
    }
    if (hot) out = out ++ &embers;
    const final = out[0..out.len].*;
    return &final;
}

// one swell of fire: up to the whoosh's loudest, then down in pieces, each opening on a pop
fn flame(comptime style: FireStyle, comptime hot: bool, comptime pass: Pass) []const synth.Segment {
    const pops = if (hot) 3 else 2;
    const pop_share = 0.7;
    const top = @as(f32, if (hot) 1.3 else 1) * switch (style) {
        .torch => 0.085,
        .roar => 0.16,
        .flare => 0.07,
    };
    const rise = body(style, hot, pass.rise, .{ 0.4, 1 }, .{ 0.15 * top, top });
    var out: []const synth.Segment = &parts.tremolo(rise, flutter(hot), flutter_depth);
    const piece = (pass.fall - pops * pop_s) / pops;
    for (0..pops) |k| {
        const from = 1 - @as(f32, @floatFromInt(k)) / pops;
        const to = 1 - @as(f32, @floatFromInt(k + 1)) / pops;
        const loud = pop_share * top * from;
        // the roar's pop stays in its throat, its mouth opened bright (a jump to bare noise
        // clicks)
        const pop: synth.Segment = if (style == .roar) .{
            .wave = .triangle,
            .dur = pop_s,
            .freq = 140,
            .vol = loud,
            .vol_end = loud,
            .breath = 1,
            .formants = .{ 2400, 3800 },
            .formant_q = 2.5,
        } else .{
            .wave = .noise,
            .dur = pop_s,
            .freq = 6500 - 700 * @as(f32, @floatFromInt(k)),
            .vol = loud,
            .vol_end = loud,
            .soft = 0.2,
        };
        const fall = body(style, hot, piece, .{ from, to }, .{ top * from, top * to });
        out = out ++ [_]synth.Segment{pop} ++ &parts.tremolo(fall, flutter(hot), flutter_depth);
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
    comptime style: FireStyle,
    comptime hot: bool,
    comptime dur: f32,
    comptime heat: [2]f32,
    comptime vol: [2]f32,
) synth.Segment {
    const low: f32 = if (hot) 0.8 else 1;
    return switch (style) {
        .torch => .{
            .wave = .noise,
            .dur = dur,
            .freq = low * (900 + 500 * heat[0]),
            .freq_end = low * (900 + 500 * heat[1]),
            .vol = vol[0],
            .vol_end = vol[1],
            .soft = 0.5,
        },
        .roar => .{
            .wave = .triangle,
            .dur = dur,
            .freq = low * 140,
            .vol = vol[0],
            .vol_end = vol[1],
            .breath = if (hot) 0.8 else 1,
            .formants = .{ low * 380, low * 610 },
            .formant_q = 2.5,
            .chest = if (hot) 0.3 else 0,
        },
        .flare => .{
            .wave = .noise,
            .dur = dur,
            .freq = low * (2000 + 4000 * heat[0]),
            .freq_end = low * (2000 + 4000 * heat[1]),
            .vol = vol[0],
            .vol_end = vol[1],
            .soft = 0.45,
        },
    };
}

// the page's characters a b c (FireStyle), each move at levels 2 and 3
pub const glowy_fire_a_swing_2 = fire(.torch, false, &swing_fire);
pub const glowy_fire_a_swing_3 = fire(.torch, true, &swing_fire);
pub const glowy_fire_a_flick_2 = fire(.torch, false, &flick_fire);
pub const glowy_fire_a_flick_3 = fire(.torch, true, &flick_fire);
pub const glowy_fire_a_whirl_2 = fire(.torch, false, &whirl_fire);
pub const glowy_fire_a_whirl_3 = fire(.torch, true, &whirl_fire);
pub const glowy_fire_a_late_2 = fire(.torch, false, &late_fire);
pub const glowy_fire_a_late_3 = fire(.torch, true, &late_fire);
pub const glowy_fire_a_throw_2 = fire(.torch, false, &throw_fire);
pub const glowy_fire_a_throw_3 = fire(.torch, true, &throw_fire);
pub const glowy_fire_a_spin_2 = flame(.torch, false, spin_fire);
pub const glowy_fire_a_spin_3 = flame(.torch, true, spin_fire);
pub const glowy_fire_b_swing_2 = fire(.roar, false, &swing_fire);
pub const glowy_fire_b_swing_3 = fire(.roar, true, &swing_fire);
pub const glowy_fire_b_flick_2 = fire(.roar, false, &flick_fire);
pub const glowy_fire_b_flick_3 = fire(.roar, true, &flick_fire);
pub const glowy_fire_b_whirl_2 = fire(.roar, false, &whirl_fire);
pub const glowy_fire_b_whirl_3 = fire(.roar, true, &whirl_fire);
pub const glowy_fire_b_late_2 = fire(.roar, false, &late_fire);
pub const glowy_fire_b_late_3 = fire(.roar, true, &late_fire);
pub const glowy_fire_b_throw_2 = fire(.roar, false, &throw_fire);
pub const glowy_fire_b_throw_3 = fire(.roar, true, &throw_fire);
pub const glowy_fire_b_spin_2 = flame(.roar, false, spin_fire);
pub const glowy_fire_b_spin_3 = flame(.roar, true, spin_fire);
pub const glowy_fire_c_swing_2 = fire(.flare, false, &swing_fire);
pub const glowy_fire_c_swing_3 = fire(.flare, true, &swing_fire);
pub const glowy_fire_c_flick_2 = fire(.flare, false, &flick_fire);
pub const glowy_fire_c_flick_3 = fire(.flare, true, &flick_fire);
pub const glowy_fire_c_whirl_2 = fire(.flare, false, &whirl_fire);
pub const glowy_fire_c_whirl_3 = fire(.flare, true, &whirl_fire);
pub const glowy_fire_c_late_2 = fire(.flare, false, &late_fire);
pub const glowy_fire_c_late_3 = fire(.flare, true, &late_fire);
pub const glowy_fire_c_throw_2 = fire(.flare, false, &throw_fire);
pub const glowy_fire_c_throw_3 = fire(.flare, true, &throw_fire);
pub const glowy_fire_c_spin_2 = flame(.flare, false, spin_fire);
pub const glowy_fire_c_spin_3 = flame(.flare, true, spin_fire);
