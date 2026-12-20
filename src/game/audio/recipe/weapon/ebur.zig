//! Ebur's sounds, concept a, the real bow: ivory limbs creaking, the gut string's snap and thrum

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

const Seg = audio_synth.Segment;

// a white noise clock: the register steps every sample
const white = 32000;

// a level's bow against the ivory one: its string's pitch (tauter each level), the ember vein's
// spits, the light's shimmer (a ringing partial over the string)
const Level = struct { taut: f32, ember: bool, light: bool };
const ivory: Level = .{ .taut = 1, .ember = false, .light = false };
const ember: Level = .{ .taut = 1.06, .ember = true, .light = false };
const light: Level = .{ .taut = 1.12, .ember = false, .light = true };

// what an arrow is made of: the steel head and the ivory shaft, the ember head, the light bolt
const Arrow = enum { ivory, ember, light };

// a spark of the ember vein spitting: a bright tick through a high mouth, gone in 12 ms
fn spit(comptime vol: f32) Seg {
    return .{
        .wave = .noise,
        .dur = 0.012,
        .freq = white,
        .vol = vol,
        .formants = .{ 3800, 6800 },
        .formant_q = 2,
        .chest = 0.1,
        .attack = 0.001,
    };
}

// the light's shimmer: a high partial struck and left to ring, beating
fn shimmer(comptime hz: f32, comptime dur: f32, comptime vol: f32) [ring_pieces(dur)]Seg {
    return segment.ring(.{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.995,
        .vol = vol,
        .detune = 1758,
        .attack = 0.002,
    }, 9, 0.3);
}

fn ring_pieces(comptime dur: f32) usize {
    return @max(2, @as(usize, @intFromFloat(@round(dur * 9 * 2))));
}

// the limbs bending: stick slip ticks through the ivory's hollow, each a piece of the tremolo
fn creak_of(comptime dur: f32, comptime ticks_hz: f32, comptime vol: [2]f32) [
    segment.pieces_of(.{ .wave = .noise, .dur = dur, .freq = 0, .vol = 0 }, ticks_hz)
]Seg {
    return segment.tremolo(.{
        .wave = .noise,
        .dur = dur,
        .freq = white,
        .vol = vol[0],
        .vol_end = vol[1],
        .formants = .{ 1150, 2400 },
        .formant_q = 7,
        .chest = 0.04,
        .attack = 0.01,
    }, ticks_hz, 0.85);
}

// the nock on the string, then the draw's first creak
pub const ebur_nock_a: []const Seg = &([_]Seg{
    .{ .wave = .triangle, .dur = 0.008, .freq = 1900, .freq_end = 1500, .vol = 0.07 },
    segment.rest(0.02),
} ++ creak_of(0.11, 34, .{ 0.07, 0.16 }));

// the fingers settling on a drawn string: one creak
pub const ebur_tense_a: []const Seg = &creak_of(0.045, 30, .{ 0.08, 0.04 });

// under the draw at level 2 the vein spits, at 3 the light rings in
pub const ebur_glint_2_a: []const Seg = &.{
    segment.rest(0.05),
    spit(0.07),
    segment.rest(0.04),
    spit(0.05),
};
pub const ebur_glint_3_a: []const Seg = &([_]Seg{segment.rest(0.04)} ++ shimmer(2637, 0.22, 0.035));

// the full draw held: the limbs creak on, the ticks quickening; the vein spits, the light sings
fn creak(comptime level: Level) []const Seg {
    const limbs = creak_of(0.3, 26 * level.taut, .{ 0.09, 0.18 });
    if (level.ember) return &(limbs[0..8].* ++ [_]Seg{spit(0.06)} ++ limbs[8..].*);
    if (level.light) return &(limbs ++ shimmer(1976, 0.12, 0.03));
    return &limbs;
}

pub const ebur_creak_1_a = creak(ivory);
pub const ebur_creak_2_a = creak(ember);
pub const ebur_creak_3_a = creak(light);

// the draw comes full (the star): the nock seats with a tock and the taut string rings once
fn ready(comptime level: Level) []const Seg {
    const tock: Seg = .{
        .wave = .triangle,
        .dur = 0.012,
        .freq = 900,
        .freq_end = 700,
        .vol = 0.2,
        .attack = 0.001,
    };
    const hz = 1568 * level.taut;
    const note = shimmer(hz, 0.18, 0.16);
    if (level.ember) return &([_]Seg{ tock, spit(0.08) } ++ note);
    const fifth = shimmer(hz * 1.5, 0.22, 0.14);
    if (level.light) return &([_]Seg{tock} ++ shimmer(hz, 0.06, 0.16) ++ fifth);
    return &([_]Seg{tock} ++ note);
}

pub const ebur_ready_1_a = ready(ivory);
pub const ebur_ready_2_a = ready(ember);
pub const ebur_ready_3_a = ready(light);

// the loose: the string's snap, the limbs' thump, the string's buzz beating as its strands ring
// out; a heavy draw thumps deeper and buzzes longer; the light rings on after
fn string(comptime level: Level, comptime heavy: bool) []const Seg {
    const weight: f32 = if (heavy) 1.25 else 1;
    const hz = (if (heavy) 128 else 168) * level.taut;
    const buzz: Seg = .{
        .wave = .pulse,
        .duty = if (level.ember) 0.32 else 0.25,
        .dur = if (heavy) 0.17 else 0.11,
        .freq = hz * 1.03,
        .freq_end = hz,
        .vol = 0.2 * weight,
        .vol_end = 0,
        .formants = .{ 720, 1700 },
        .formant_q = 3,
        .chest = 0.35,
        .soft = 0.5,
        .attack = 0,
    };
    const opening = [_]Seg{
        .{ .wave = .noise, .dur = 0.003, .freq = white, .vol = 0.34 * weight, .attack = 0.0005 },
        .{
            .wave = .triangle,
            .dur = if (heavy) 0.04 else 0.025,
            .freq = 210 / weight,
            .freq_end = 130 / weight,
            .vol = 0.26 * weight,
            .vol_end = 0.2,
            .detune = 25,
            .attack = 0,
        },
    } ++ segment.tremolo(buzz, 30, 0.4);
    if (level.ember) return &(opening ++ [_]Seg{ segment.rest(0.02), spit(0.07) });
    if (level.light) return &(opening ++ shimmer(2637 * level.taut, 0.25, 0.05));
    return &opening;
}

pub const ebur_string_1_a = string(ivory, false);
pub const ebur_string_2_a = string(ember, false);
pub const ebur_string_3_a = string(light, false);
pub const ebur_heavy_1_a = string(ivory, true);
pub const ebur_heavy_2_a = string(ember, true);
pub const ebur_heavy_3_a = string(light, true);

// the perfect release: a crushed crack as the string leaves the fingers clean, a bright ring
fn perfect(comptime level: Level) []const Seg {
    const crack = [_]Seg{
        .{
            .wave = .pulse,
            .dur = 0.009,
            .freq = 220,
            .vol = 0.3,
            .vol_end = 0.2,
            .breath = 0.8,
            .attack = 0.0005,
        },
    };
    const hz = 2093 * level.taut;
    if (level.light) return &(crack ++ shimmer(hz, 0.08, 0.1) ++ shimmer(hz * 1.5, 0.35, 0.1));
    if (level.ember) return &(crack ++ [_]Seg{spit(0.09)} ++ shimmer(hz, 0.3, 0.1));
    return &(crack ++ shimmer(hz, 0.3, 0.1));
}

pub const ebur_perfect_1_a = perfect(ivory);
pub const ebur_perfect_2_a = perfect(ember);
pub const ebur_perfect_3_a = perfect(light);

// the arrows off the bow: the fletching's fft past the grip; a fan's many flutter, the long
// arrow tears the air; the ember head hisses after, the light bolt zings
const Size = enum { single, fan, long };

fn fly(comptime arrow: Arrow, comptime size: Size) []const Seg {
    const dur: f32 = switch (size) {
        .single => 0.07,
        .fan => 0.15,
        .long => 0.22,
    };
    const rush: Seg = .{
        .wave = .noise,
        .dur = dur,
        .freq = if (size == .long) 2600 else 4200,
        .freq_end = if (size == .long) 900 else 1800,
        .vol = 0.1,
        .vol_end = 0,
        .soft = 0.5,
        .attack = 0.004,
    };
    const air: []const Seg = if (size == .fan) &segment.tremolo(rush, 22, 0.5) else &.{rush};
    const tail: []const Seg = switch (arrow) {
        .ivory => &.{},
        .ember => &.{
            .{
                .wave = .noise,
                .dur = 0.12,
                .freq = 9000,
                .vol = 0.04,
                .soft = 0.6,
                .attack = 0.01,
            },
        },
        .light => &.{.{
            .wave = .triangle,
            .dur = dur + 0.05,
            .freq = 2400,
            .freq_end = 1800,
            .vol = 0.05,
            .detune = 1758,
            .attack = 0.004,
        }},
    };
    return air ++ tail;
}

pub const ebur_fly_a = fly(.ivory, .single);
pub const ebur_fly_light_a = fly(.light, .single);
pub const ebur_rush_a = fly(.ivory, .fan);
pub const ebur_rush_ember_a = fly(.ember, .fan);
pub const ebur_rush_light_a = fly(.light, .fan);
pub const ebur_bolt_a = fly(.ivory, .long);
pub const ebur_bolt_ember_a = fly(.ember, .long);
pub const ebur_bolt_light_a = fly(.light, .long);

// an arrow strikes a machine: the head's tick, a thock into the plate and the plate's partial;
// the long arrow punches through, tearing; the ember head sizzles, the light bolt bursts ringing
fn hit(comptime arrow: Arrow, comptime through: bool) []const Seg {
    const knock: f32 = if (through) 300 else 600;
    const strike = [_]Seg{
        .{ .wave = .noise, .dur = 0.003, .freq = white, .vol = 0.3, .attack = 0.0005 },
        .{
            .wave = .triangle,
            .dur = 0.025,
            .freq = knock,
            .freq_end = knock * 0.65,
            .vol = 0.28,
            .vol_end = 0.12,
            .breath = 0.25,
            .attack = 0,
        },
    };
    const tear: []const Seg = if (through) &.{.{
        .wave = .noise,
        .dur = 0.08,
        .freq = 3000,
        .freq_end = 1000,
        .vol = 0.12,
        .soft = 0.45,
        .attack = 0.002,
    }} else &.{};
    const plate = shimmer(knock * 2.76, if (through) 0.14 else 0.1, 0.07);
    const after: []const Seg = switch (arrow) {
        .ivory => &.{},
        .ember => &segment.tremolo(.{
            .wave = .noise,
            .dur = 0.15,
            .freq = 7000,
            .vol = 0.06,
            .soft = 0.6,
            .attack = 0.004,
        }, 30, 0.5),
        .light => &shimmer(2637, 0.2, 0.06),
    };
    return &strike ++ tear ++ &plate ++ after;
}

pub const ebur_hit_a = hit(.ivory, false);
pub const ebur_hit_ember_a = hit(.ember, false);
pub const ebur_hit_light_a = hit(.light, false);
pub const ebur_pierce_hit_a = hit(.ivory, true);
pub const ebur_pierce_hit_ember_a = hit(.ember, true);
pub const ebur_pierce_hit_light_a = hit(.light, true);

// an arrow into a wall: a dull knock and the shaft's quiver dying; the light bolt shatters
pub const ebur_wall_a: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.003, .freq = white, .vol = 0.22, .attack = 0.0005 },
    .{
        .wave = .triangle,
        .dur = 0.03,
        .freq = 380,
        .freq_end = 260,
        .vol = 0.24,
        .vol_end = 0.1,
        .attack = 0,
    },
} ++ segment.tremolo(.{
    .wave = .triangle,
    .dur = 0.28,
    .freq = 520,
    .freq_end = 500,
    .vol = 0.08,
    .vol_end = 0,
    .soft = 0.7,
    .attack = 0.003,
}, 24, 0.7));
pub const ebur_wall_light_a: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.04, .freq = white, .vol = 0.12, .soft = 0.8, .attack = 0.0005 },
} ++ shimmer(3136, 0.1, 0.07) ++ shimmer(2349, 0.2, 0.06));

// the lantern set on the ground: its tin foot taps, the glass rattles once; lifted: the bail
// swings up and ticks
pub const lantern_set_a: []const Seg = &.{
    .{ .wave = .triangle, .dur = 0.02, .freq = 520, .freq_end = 380, .vol = 0.12, .breath = 0.3 },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 2380,
        .freq_end = 2350,
        .vol = 0.05,
        .detune = 1758,
    },
    segment.rest(0.05),
    .{ .wave = .triangle, .dur = 0.04, .freq = 2700, .vol = 0.025, .detune = 1758 },
};
pub const lantern_lift_a: []const Seg = &.{
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = white,
        .vol = 0.02,
        .vol_end = 0.05,
        .formants = .{ 1500, 3200 },
        .formant_q = 6,
        .attack = 0.01,
    },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 2700,
        .freq_end = 2650,
        .vol = 0.05,
        .detune = 1758,
    },
};
