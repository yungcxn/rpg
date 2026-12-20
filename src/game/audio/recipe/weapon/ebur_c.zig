//! Ebur's sounds, concept c, air and whip: the string a dry thwip, the arrows whistling air

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

const Seg = audio_synth.Segment;

const white = 32000;

// a level: its whistle's pitch, the ember's hiss and spits, the light's ringing whistle
const Level = struct { whistle: f32, ember: bool, light: bool };
const ivory: Level = .{ .whistle = 2200, .ember = false, .light = false };
const ember: Level = .{ .whistle = 1900, .ember = true, .light = false };
const light: Level = .{ .whistle = 2637, .ember = false, .light = true };

const Arrow = enum { ivory, ember, light };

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

fn whistle(comptime hz: f32, comptime hz_end: f32, comptime dur: f32, comptime vol: f32) Seg {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz_end,
        .vol = vol,
        .vol_end = 0,
        .soft = 0.8,
        .attack = 0.004,
    };
}

fn ringing(comptime hz: f32, comptime dur: f32, comptime vol: f32) [10]Seg {
    return segment.ring(.{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .vol = vol,
        .detune = 1758,
        .attack = 0.002,
    }, 0, 0);
}

// the string rolling off the leather glove: a dry rasp
fn rasp(comptime dur: f32, comptime vol: [2]f32) Seg {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = white,
        .vol = vol[0],
        .vol_end = vol[1],
        .formants = .{ 2500, 5000 },
        .formant_q = 2,
        .chest = 0.05,
        .soft = 0.4,
        .attack = 0.01,
    };
}

pub const ebur_nock_c: []const Seg = &.{ rasp(0.06, .{ 0.03, 0.11 }), rasp(0.02, .{ 0.11, 0 }) };
pub const ebur_tense_c: []const Seg = &.{rasp(0.025, .{ 0.06, 0 })};
pub const ebur_glint_2_c: []const Seg = &.{ segment.rest(0.05), spit(0.07) };
pub const ebur_glint_3_c: []const Seg = &.{ segment.rest(0.03), whistle(2637, 2900, 0.2, 0.035) };

// the held draw: air drawn in, its band narrowing and rising; the ember spits, the light sings
fn creak(comptime level: Level) []const Seg {
    const breath: Seg = .{
        .wave = .noise,
        .dur = 0.3,
        .freq = white,
        .vol = 0.06,
        .vol_end = 0.14,
        .formants = .{ 700, 1400 },
        .formant_q = 3,
        .chest = 0.03,
        .soft = 0.5,
        .attack = 0.03,
    };
    const pieces = [_]Seg{
        breath,
        segment.with(breath, .{
            .dur = 0.05,
            .vol = 0.14,
            .vol_end = 0,
            .formants = .{ 1500, 3000 },
            .attack = 0,
        }),
    };
    if (level.ember) return &(pieces ++ [_]Seg{spit(0.06)});
    const singing = whistle(level.whistle, level.whistle * 1.2, 0.1, 0.03);
    if (level.light) return &(pieces ++ [_]Seg{singing});
    return &pieces;
}

pub const ebur_creak_1_c = creak(ivory);
pub const ebur_creak_2_c = creak(ember);
pub const ebur_creak_3_c = creak(light);

// full: a sharp tsing, a crack and a narrow whistle; the light's rung on
fn ready(comptime level: Level) []const Seg {
    const crack: Seg = .{
        .wave = .noise,
        .dur = 0.003,
        .freq = white,
        .vol = 0.2,
        .attack = 0.0005,
    };
    const hz = level.whistle * 1.4;
    if (level.light) return &([_]Seg{crack} ++ ringing(hz, 0.25, 0.15));
    if (level.ember) return &[_]Seg{ crack, spit(0.07), whistle(hz, hz * 0.98, 0.09, 0.16) };
    return &[_]Seg{ crack, whistle(hz, hz * 0.98, 0.09, 0.16) };
}

pub const ebur_ready_1_c = ready(ivory);
pub const ebur_ready_2_c = ready(ember);
pub const ebur_ready_3_c = ready(light);

// the loose: a short string snap, then the whip of air up and down, a thin whistle after; the
// heavy thumps low and whips longer, its whistle falling away
fn string(comptime level: Level, comptime heavy: bool) []const Seg {
    const long: f32 = if (heavy) 1.6 else 1;
    const snap = [_]Seg{
        .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = 0.015,
            .freq = 200,
            .vol = 0.22,
            .vol_end = 0.1,
            .breath = 0.5,
            .soft = 0.6,
            .attack = 0.0005,
        },
    };
    const thump: []const Seg = if (heavy) &.{.{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 120,
        .freq_end = 70,
        .vol = 0.3,
        .vol_end = 0.12,
        .attack = 0,
    }} else &.{};
    const low: f32 = if (level.ember) 0.75 else 1;
    const whip = [_]Seg{
        .{
            .wave = .noise,
            .dur = 0.04 * long,
            .freq = 4000 * low,
            .freq_end = 12000 * low,
            .vol = 0.08,
            .vol_end = 0.2,
            .soft = 0.6,
            .attack = 0,
        },
        .{
            .wave = .noise,
            .dur = 0.06 * long,
            .freq = 12000 * low,
            .freq_end = 3000 * low,
            .vol = 0.2,
            .vol_end = 0.02,
            .soft = 0.6,
            .attack = 0,
        },
    };
    const fall: f32 = if (heavy) 0.7 else 0.95;
    const head = &snap ++ thump ++ &whip;
    if (level.light) return head ++ &ringing(level.whistle, 0.22, 0.05);
    const away = whistle(level.whistle, level.whistle * fall, 0.1, 0.03);
    if (level.ember) return head ++ &[_]Seg{ spit(0.06), away };
    return head ++ &[_]Seg{whistle(level.whistle, level.whistle * fall, 0.1 * long, 0.035)};
}

pub const ebur_string_1_c = string(ivory, false);
pub const ebur_string_2_c = string(ember, false);
pub const ebur_string_3_c = string(light, false);
pub const ebur_heavy_1_c = string(ivory, true);
pub const ebur_heavy_2_c = string(ember, true);
pub const ebur_heavy_3_c = string(light, true);

// the perfect release: a crushed crack and a high ringing kiin
fn perfect(comptime level: Level) []const Seg {
    const crack = [_]Seg{.{
        .wave = .pulse,
        .dur = 0.009,
        .freq = 220,
        .vol = 0.3,
        .vol_end = 0.2,
        .breath = 0.8,
        .attack = 0.0005,
    }};
    const hz = level.whistle * 1.6;
    if (level.light) return &(crack ++ ringing(hz, 0.08, 0.1) ++ ringing(hz * 1.5, 0.3, 0.09));
    if (level.ember) return &(crack ++ [_]Seg{spit(0.08)} ++ ringing(hz, 0.3, 0.1));
    return &(crack ++ ringing(hz, 0.3, 0.1));
}

pub const ebur_perfect_1_c = perfect(ivory);
pub const ebur_perfect_2_c = perfect(ember);
pub const ebur_perfect_3_c = perfect(light);

const Size = enum { single, fan, long };

// off the bow: the arrow's whistle receding; a fan's fletchings flutter, the long arrow whistles
// long; the ember hisses after, the light zings
fn fly(comptime arrow: Arrow, comptime size: Size) []const Seg {
    const dur: f32 = switch (size) {
        .single => 0.12,
        .fan => 0.16,
        .long => 0.3,
    };
    const hz: f32 = if (arrow == .light) 3000 else 2200;
    const air: []const Seg = if (size == .fan) &segment.tremolo(.{
        .wave = .noise,
        .dur = dur,
        .freq = white,
        .vol = 0.09,
        .vol_end = 0,
        .formants = .{ 1800, 3600 },
        .formant_q = 3,
        .chest = 0.05,
        .attack = 0.004,
    }, 35, 0.6) else &.{whistle(hz, hz * 0.85, dur, 0.07)};
    return switch (arrow) {
        .ivory => air,
        .ember => air ++ &[_]Seg{.{
            .wave = .noise,
            .dur = 0.1,
            .freq = 6000,
            .vol = 0.04,
            .soft = 0.6,
            .attack = 0.01,
        }},
        .light => air ++ &[_]Seg{.{
            .wave = .triangle,
            .dur = dur,
            .freq = 3000,
            .freq_end = 2200,
            .vol = 0.04,
            .detune = 1758,
            .attack = 0.004,
        }},
    };
}

pub const ebur_fly_c = fly(.ivory, .single);
pub const ebur_fly_light_c = fly(.light, .single);
pub const ebur_rush_c = fly(.ivory, .fan);
pub const ebur_rush_ember_c = fly(.ember, .fan);
pub const ebur_rush_light_c = fly(.light, .fan);
pub const ebur_bolt_c = fly(.ivory, .long);
pub const ebur_bolt_ember_c = fly(.ember, .long);
pub const ebur_bolt_light_c = fly(.light, .long);

// the strike: a thwack, a crack and a short steel tak; through: a ripping thrrk; the ember
// hisses, the light bursts with a chime
fn hit(comptime arrow: Arrow, comptime through: bool) []const Seg {
    const strike = [_]Seg{
        .{
            .wave = .noise,
            .dur = 0.006,
            .freq = white,
            .vol = 0.28,
            .vol_end = 0.2,
            .attack = 0.0005,
        },
        .{
            .wave = .triangle,
            .dur = 0.02,
            .freq = 500,
            .freq_end = 300,
            .vol = 0.24,
            .vol_end = 0.1,
            .attack = 0,
        },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.03,
            .freq = 2300,
            .freq_end = 2200,
            .vol = 0.07,
            .soft = 0.7,
        },
    };
    const rip: []const Seg = if (through) &segment.tremolo(.{
        .wave = .noise,
        .dur = 0.09,
        .freq = white,
        .vol = 0.14,
        .vol_end = 0.02,
        .soft = 0.5,
        .attack = 0.002,
    }, 60, 0.6) else &.{};
    const after: []const Seg = switch (arrow) {
        .ivory => &.{},
        .ember => &.{.{
            .wave = .noise,
            .dur = 0.12,
            .freq = 6000,
            .vol = 0.05,
            .soft = 0.6,
            .attack = 0.004,
        }},
        .light => &([_]Seg{.{
            .wave = .noise,
            .dur = 0.03,
            .freq = white,
            .vol = 0.08,
            .soft = 0.8,
        }} ++ ringing(2637, 0.18, 0.06)),
    };
    return &strike ++ rip ++ after;
}

pub const ebur_hit_c = hit(.ivory, false);
pub const ebur_hit_ember_c = hit(.ember, false);
pub const ebur_hit_light_c = hit(.light, false);
pub const ebur_pierce_hit_c = hit(.ivory, true);
pub const ebur_pierce_hit_ember_c = hit(.ember, true);
pub const ebur_pierce_hit_light_c = hit(.light, true);

// into a wall: a sharp tok and the shaft's dull rattle; the light a burst of air and a chime
pub const ebur_wall_c: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.004, .freq = white, .vol = 0.2, .attack = 0.0005 },
    .{
        .wave = .triangle,
        .dur = 0.012,
        .freq = 700,
        .freq_end = 500,
        .vol = 0.2,
        .vol_end = 0.08,
        .attack = 0,
    },
} ++ segment.tremolo(.{
    .wave = .noise,
    .dur = 0.22,
    .freq = white,
    .vol = 0.07,
    .vol_end = 0,
    .formants = .{ 900, 1800 },
    .formant_q = 4,
    .chest = 0.05,
    .attack = 0.003,
}, 30, 0.7));
pub const ebur_wall_light_c: []const Seg = &([_]Seg{
    .{ .wave = .noise, .dur = 0.05, .freq = white, .vol = 0.1, .soft = 0.8, .attack = 0.0005 },
} ++ ringing(3136, 0.2, 0.06));

// the lantern: set down a soft thud on the ground and the glass's ting; lifted a bail's creak
pub const lantern_set_c: []const Seg = &.{
    .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = 160,
        .freq_end = 110,
        .vol = 0.16,
        .breath = 0.3,
        .soft = 0.5,
    },
    whistle(3200, 3180, 0.05, 0.03),
};
pub const lantern_lift_c: []const Seg = &([_]Seg{
    rasp(0.05, .{ 0.02, 0.04 }),
} ++ [_]Seg{whistle(3200, 3180, 0.05, 0.03)});
