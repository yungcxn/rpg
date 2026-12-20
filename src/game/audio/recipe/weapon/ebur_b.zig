//! Ebur's sounds, concept b, the chip harp: the string a plucked pulse note, the shots chip blips

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

const Seg = audio_synth.Segment;

const white = 32000;

// a level: its string's note (a fourth up a level), the pulse's width (fuller warmer), the light
// a triangle voice with an octave over it
const Level = struct { note: f32, duty: f32, detune: f32, ember: bool, light: bool };
const ivory: Level = .{ .note = 220, .duty = 0.125, .detune = 0, .ember = false, .light = false };
const ember: Level = .{ .note = 293.7, .duty = 0.25, .detune = 702, .ember = true, .light = false };
const light: Level = .{ .note = 392, .duty = 0.125, .detune = 1200, .ember = false, .light = true };

const Arrow = enum { ivory, ember, light };

fn blip(comptime hz: f32, comptime dur: f32, comptime vol: f32, comptime duty: f32) Seg {
    return .{
        .wave = .pulse,
        .duty = duty,
        .dur = dur,
        .freq = hz,
        .vol = vol,
        .vol_end = vol * 0.6,
        .soft = 0.7,
        .attack = 0.001,
    };
}

// a plucked note: struck a hair sharp, settling, ringing down
fn pluck(comptime level: Level, comptime hz: f32, comptime dur: f32, comptime vol: f32) [10]Seg {
    return segment.ring(.{
        .wave = if (level.light) .triangle else .pulse,
        .duty = level.duty,
        .dur = dur,
        .freq = hz * 1.02,
        .freq_end = hz,
        .vol = if (level.light) vol * 1.5 else vol,
        .detune = level.detune,
        .soft = 0.6,
        .attack = 0.001,
    }, 0, 0);
}

fn crackle(comptime vol: f32) Seg {
    return .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 12000,
        .vol = vol,
        .soft = 0.7,
        .attack = 0.002,
    };
}

pub const ebur_nock_b: []const Seg = &.{
    blip(440, 0.025, 0.07, 0.125),
    segment.rest(0.015),
    blip(660, 0.03, 0.06, 0.125),
};
pub const ebur_tense_b: []const Seg = &.{blip(880, 0.02, 0.05, 0.125)};
pub const ebur_glint_2_b: []const Seg = &.{ segment.rest(0.04), crackle(0.05) };
pub const ebur_glint_3_b: []const Seg =
    &([_]Seg{segment.rest(0.04)} ++ pluck(light, 1568, 0.2, 0.04));

// the held draw: a pulse trill rising, its wobble quickening; the ember fuller, the light shines
fn creak(comptime level: Level) []const Seg {
    return &.{.{
        .wave = if (level.light) .triangle else .pulse,
        .duty = level.duty,
        .duty_end = if (level.ember) 0.4 else level.duty,
        .dur = 0.3,
        .freq = level.note,
        .freq_end = level.note * 1.335,
        .vol = 0.04,
        .vol_end = 0.1,
        .vibrato_hz = 12,
        .vibrato = 0.03,
        .breath = if (level.ember) 0.2 else 0,
        .detune = if (level.light) 7 else 0,
        .soft = 0.6,
        .attack = 0.02,
    }};
}

pub const ebur_creak_1_b = creak(ivory);
pub const ebur_creak_2_b = creak(ember);
pub const ebur_creak_3_b = creak(light);

// full: a coin's two notes, a fourth up; the light three, rung on
fn ready(comptime level: Level) []const Seg {
    const hz = level.note * 6;
    if (level.light) return &([_]Seg{
        blip(hz, 0.04, 0.08, 0.25),
        blip(hz * 1.335, 0.04, 0.08, 0.25),
    } ++ pluck(level, hz * 2, 0.22, 0.08));
    return &([_]Seg{blip(hz, 0.05, 0.09, 0.25)} ++ pluck(level, hz * 1.335, 0.2, 0.09));
}

pub const ebur_ready_1_b = ready(ivory);
pub const ebur_ready_2_b = ready(ember);
pub const ebur_ready_3_b = ready(light);

// the loose: a tick, the string plucked; the heavy a fifth down with a bend down
fn string(comptime level: Level, comptime heavy: bool) []const Seg {
    const hz = if (heavy) level.note / 1.5 else level.note;
    const tick: Seg = .{
        .wave = .noise,
        .dur = 0.004,
        .freq = white,
        .vol = 0.25,
        .attack = 0.0005,
    };
    const thump: []const Seg = if (heavy) &.{.{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 160,
        .freq_end = 90,
        .vol = 0.3,
        .vol_end = 0.15,
        .attack = 0,
    }} else &.{};
    var note = pluck(level, hz, if (heavy) 0.22 else 0.16, 0.24);
    if (heavy) note[note.len - 1].freq_end = hz * 0.9;
    return &[_]Seg{tick} ++ thump ++ &note;
}

pub const ebur_string_1_b = string(ivory, false);
pub const ebur_string_2_b = string(ember, false);
pub const ebur_string_3_b = string(light, false);
pub const ebur_heavy_1_b = string(ivory, true);
pub const ebur_heavy_2_b = string(ember, true);
pub const ebur_heavy_3_b = string(light, true);

// the perfect release: a quick arpeggio up (root, third, fifth; the light up to the octave)
fn perfect(comptime level: Level) []const Seg {
    const hz = level.note * 4;
    const run = [_]Seg{
        blip(hz, 0.03, 0.1, 0.25),
        blip(hz * 1.26, 0.03, 0.1, 0.25),
        blip(hz * 1.5, 0.03, 0.1, 0.25),
    };
    if (level.light) return &(run ++ pluck(level, hz * 2, 0.25, 0.1));
    if (level.ember) return &(run ++ [_]Seg{crackle(0.06)});
    return &(run ++ pluck(level, hz * 1.5, 0.15, 0.08));
}

pub const ebur_perfect_1_b = perfect(ivory);
pub const ebur_perfect_2_b = perfect(ember);
pub const ebur_perfect_3_b = perfect(light);

const Size = enum { single, fan, long };

// off the bow: a chip whoosh (noise clocked up, then down); the light a falling pulse pew
fn fly(comptime arrow: Arrow, comptime size: Size) []const Seg {
    const dur: f32 = switch (size) {
        .single => 0.08,
        .fan => 0.14,
        .long => 0.22,
    };
    if (arrow == .light) return &.{.{
        .wave = .pulse,
        .duty = 0.125,
        .dur = dur + 0.04,
        .freq = 2200,
        .freq_end = if (size == .long) 500 else 900,
        .vol = 0.12,
        .vol_end = 0,
        .soft = 0.6,
        .attack = 0.002,
    }};
    const out = [_]Seg{
        .{
            .wave = .noise,
            .dur = dur * 0.4,
            .freq = 3000,
            .freq_end = 9000,
            .vol = 0.03,
            .vol_end = 0.1,
            .soft = 0.5,
        },
        .{
            .wave = .noise,
            .dur = dur * 0.6,
            .freq = 9000,
            .freq_end = 2000,
            .vol = 0.1,
            .soft = 0.5,
            .attack = 0,
        },
    };
    if (arrow == .ember) return &(out ++ [_]Seg{crackle(0.04)});
    return &out;
}

pub const ebur_fly_b = fly(.ivory, .single);
pub const ebur_fly_light_b = fly(.light, .single);
pub const ebur_rush_b = fly(.ivory, .fan);
pub const ebur_rush_ember_b = fly(.ember, .fan);
pub const ebur_rush_light_b = fly(.light, .fan);
pub const ebur_bolt_b = fly(.ivory, .long);
pub const ebur_bolt_ember_b = fly(.ember, .long);
pub const ebur_bolt_light_b = fly(.light, .long);

// the strike: a chip hit (noise and a pulse falling) and the plate's blip; through: longer
fn hit(comptime arrow: Arrow, comptime through: bool) []const Seg {
    const strike = [_]Seg{
        .{
            .wave = .noise,
            .dur = 0.02,
            .freq = 9000,
            .freq_end = 3000,
            .vol = 0.2,
            .attack = 0.0005,
        },
        .{
            .wave = .pulse,
            .duty = 0.25,
            .dur = if (through) 0.08 else 0.05,
            .freq = 600,
            .freq_end = 150,
            .vol = 0.2,
            .vol_end = 0.05,
            .soft = 0.6,
            .attack = 0,
        },
        blip(1660, 0.03, 0.06, 0.125),
    };
    return switch (arrow) {
        .ivory => &strike,
        .ember => &(strike ++ [_]Seg{crackle(0.05)}),
        .light => &(strike ++ [_]Seg{ blip(1760, 0.04, 0.07, 0.25), blip(2637, 0.08, 0.06, 0.25) }),
    };
}

pub const ebur_hit_b = hit(.ivory, false);
pub const ebur_hit_ember_b = hit(.ember, false);
pub const ebur_hit_light_b = hit(.light, false);
pub const ebur_pierce_hit_b = hit(.ivory, true);
pub const ebur_pierce_hit_ember_b = hit(.ember, true);
pub const ebur_pierce_hit_light_b = hit(.light, true);

// into a wall: a pulse thunk and a cartoon boing quiver; the light a sparkle
pub const ebur_wall_b: []const Seg = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.03,
        .freq = 300,
        .freq_end = 140,
        .vol = 0.18,
        .soft = 0.6,
        .attack = 0.0005,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.2,
        .freq = 440,
        .vol = 0.07,
        .vibrato_hz = 25,
        .vibrato = 0.06,
        .soft = 0.6,
    },
};
pub const ebur_wall_light_b: []const Seg = &segment.tremolo(.{
    .wave = .pulse,
    .duty = 0.125,
    .dur = 0.18,
    .freq = 3136,
    .freq_end = 2349,
    .vol = 0.14,
    .soft = 0.6,
    .attack = 0.001,
}, 30, 0.7);

// the lantern: set down two blips down a fifth, lifted up a fifth (a menu's close and open)
pub const lantern_set_b: []const Seg = &.{
    blip(1318.5, 0.03, 0.05, 0.25),
    blip(880, 0.06, 0.05, 0.25),
};
pub const lantern_lift_b: []const Seg = &.{
    blip(880, 0.03, 0.05, 0.25),
    blip(1318.5, 0.06, 0.05, 0.25),
};
