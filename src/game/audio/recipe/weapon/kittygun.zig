//! Kittygun's sounds: the rounds' reports and strikes, the claws, the cat's voice at each level

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

const Seg = engine_audio_synth.Segment;

// a white noise clock: the register steps every sample
const white = 32000;

// the cat at a level, against the black tom (level 1): its voice's pitch, its mouth (a smaller
// throat rings higher, less than the voice rises), how long it calls and how loud
const Cat = struct { voice: f32, mouth: f32, length: f32, vol: f32 };
const tom: Cat = .{ .voice = 1, .mouth = 1, .length = 1, .vol = 1 };
const ginger: Cat = .{ .voice = 1.25, .mouth = 1.1, .length = 0.88, .vol = 0.95 };
const kitten: Cat = .{ .voice = 1.9, .mouth = 1.3, .length = 0.7, .vol = 0.85 };

/// `base` cut into pieces at about `hz`: its pitch and volume glide on, its throat glides to
/// `formants_end` (a mouth opening or closing) and every other piece is `depth` quieter (a
/// rolled r, a purr's pulses; 0: smooth); whole pulses, so it ends loud as the next begins
fn voiced(
    comptime base: Seg,
    comptime hz: f32,
    comptime depth: f32,
    comptime formants_end: [2]f32,
) [2 * pulses(base, hz)]Seg {
    const whole_hz = pulses(base, hz) / base.dur;
    var out = engine_audio_segment.tremolo(base, whole_hz, depth);
    const last: f32 = @floatFromInt(@max(out.len - 1, 1));
    for (&out, 0..) |*piece, i| {
        const share = @as(f32, @floatFromInt(i)) / last;
        for (&piece.formants, base.formants, formants_end) |*now, from, to| {
            now.* = from + (to - from) * share;
        }
    }
    return out;
}

fn pulses(comptime base: Seg, comptime hz: f32) usize {
    return @max(1, @as(usize, @intFromFloat(@round(base.dur * hz))));
}

fn mouth(comptime cat: Cat, comptime hz: [2]f32) [2]f32 {
    return .{ hz[0] * cat.mouth, hz[1] * cat.mouth };
}

// the spit under the shotgun's blast: a burst of breath, then the hiss through bared teeth
fn hiss(comptime cat: Cat) []const Seg {
    const spit: Seg = .{
        .wave = .noise,
        .dur = 0.025,
        .freq = white,
        .vol = 0.16 * cat.vol,
        .vol_end = 0.13 * cat.vol,
        .formants = mouth(cat, .{ 2600, 5200 }),
        .formant_q = 1.6,
        .chest = 0.15,
        .attack = 0.0015,
    };
    const breath: Seg = .{
        .wave = .noise,
        .dur = 0.42 * cat.length,
        .freq = white,
        .vol = 0.13 * cat.vol,
        .formants = mouth(cat, .{ 2300, 4900 }),
        .formant_q = 1.8,
        .chest = 0.12,
        .soft = 0.75,
    };
    return &([_]Seg{spit} ++ voiced(breath, 11, 0.2, mouth(cat, .{ 2100, 4500 })));
}

// the charge held: a rumbling growl, rattling in its throat, played over and over rising
fn growl(comptime cat: Cat) []const Seg {
    const throat: Seg = .{
        .wave = .pulse,
        .duty = 0.3,
        .dur = 0.34,
        .freq = 118 * cat.voice,
        .freq_end = 126 * cat.voice,
        .vol = 0.08 * cat.vol,
        .vol_end = 0.26 * cat.vol,
        .detune = 22,
        .vibrato_hz = 5.5,
        .vibrato = 0.025,
        .breath = 0.45,
        .formants = mouth(cat, .{ 520, 1450 }),
        .formant_q = 4,
        .chest = 0.25,
        .soft = 0.4,
        .attack = 0.05,
    };
    const fall = engine_audio_segment.with(throat, .{
        .dur = 0.2,
        .freq = 126 * cat.voice,
        .freq_end = 112 * cat.voice,
        .vol = 0.26 * cat.vol,
        .vol_end = 0,
        .attack = 0,
    });
    return &(voiced(throat, 23, 0.5, throat.formants) ++
        voiced(fall, 23, 0.5, mouth(cat, .{ 480, 1300 })));
}

// the pounce: a rolled r, the scream opening into an "aa" and falling into an "ow"
fn yowl(comptime cat: Cat) []const Seg {
    const roll: Seg = .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.07 * cat.length,
        .freq = 240 * cat.voice,
        .freq_end = 330 * cat.voice,
        .vol = 0.05 * cat.vol,
        .vol_end = 0.2 * cat.vol,
        .breath = 0.4,
        .formants = mouth(cat, .{ 600, 1500 }),
        .chest = 0.15,
        .attack = 0.01,
    };
    const rise = engine_audio_segment.with(roll, .{
        .dur = 0.12 * cat.length,
        .freq = 330 * cat.voice,
        .freq_end = 700 * cat.voice,
        .vol = 0.2 * cat.vol,
        .vol_end = 0.34 * cat.vol,
        .breath = 0.3,
        .detune = 35,
        .vibrato_hz = 9,
        .vibrato = 0.015,
        .formants = mouth(cat, .{ 750, 1700 }),
        .attack = 0,
    });
    const scream = engine_audio_segment.with(rise, .{
        .dur = 0.3 * cat.length,
        .freq = 700 * cat.voice,
        .freq_end = 520 * cat.voice,
        .vol = 0.34 * cat.vol,
        .vol_end = 0.1 * cat.vol,
        .formants = mouth(cat, .{ 1150, 2300 }),
    });
    const close = engine_audio_segment.with(scream, .{
        .dur = 0.06 * cat.length,
        .freq = 520 * cat.voice,
        .freq_end = 470 * cat.voice,
        .vol = 0.1 * cat.vol,
        .vol_end = 0,
        .formants = mouth(cat, .{ 800, 1450 }),
    });
    return &(voiced(roll, 28, 0.5, roll.formants) ++
        voiced(rise, 25, 0, scream.formants) ++
        voiced(scream, 16, 0, close.formants) ++ [_]Seg{close});
}

// home in the arms: a closed mouth "m", a rolled trill rising, the lips closing
fn chirp(comptime cat: Cat) []const Seg {
    const hum: Seg = .{
        .wave = .pulse,
        .duty = 0.4,
        .dur = 0.04 * cat.length,
        .freq = 380 * cat.voice,
        .freq_end = 430 * cat.voice,
        .vol = 0,
        .vol_end = 0.14 * cat.vol,
        .breath = 0.15,
        .formants = mouth(cat, .{ 420, 1100 }),
        .chest = 0.3,
        .attack = 0.01,
    };
    const trill = engine_audio_segment.with(hum, .{
        .duty = 0.3,
        .dur = 0.12 * cat.length,
        .freq = 430 * cat.voice,
        .freq_end = 640 * cat.voice,
        .vol = 0.14 * cat.vol,
        .vol_end = 0.2 * cat.vol,
        .breath = 0.2,
        .formants = mouth(cat, .{ 600, 1500 }),
        .attack = 0,
    });
    const lips = engine_audio_segment.with(trill, .{
        .dur = 0.04 * cat.length,
        .freq = 640 * cat.voice,
        .freq_end = 600 * cat.voice,
        .vol = 0.2 * cat.vol,
        .vol_end = 0,
        .formants = mouth(cat, .{ 700, 1600 }),
    });
    return &(voiced(hum, 25, 0, trill.formants) ++
        voiced(trill, 28, 0.55, mouth(cat, .{ 950, 2100 })) ++ [_]Seg{lips});
}

// content in the arms: a purr breathed out and in, pulsing in the throat
fn purr(comptime cat: Cat, comptime pulse_hz: f32) []const Seg {
    const out: Seg = .{
        .wave = .noise,
        .dur = 0.55,
        .freq = white,
        .vol = 0.07 * cat.vol,
        .vol_end = 0.37 * cat.vol,
        .formants = mouth(cat, .{ 210, 620 }),
        .formant_q = 3,
        .soft = 0.5,
        .attack = 0.03,
    };
    const fading = engine_audio_segment.with(out, .{
        .dur = 0.1,
        .vol = 0.37 * cat.vol,
        .vol_end = 0,
        .attack = 0,
    });
    const in = engine_audio_segment.with(out, .{
        .dur = 0.32,
        .vol = 0.03 * cat.vol,
        .vol_end = 0.24 * cat.vol,
        .formants = mouth(cat, .{ 190, 560 }),
    });
    const ending = engine_audio_segment.with(in, .{
        .dur = 0.06,
        .vol = 0.24 * cat.vol,
        .vol_end = 0,
        .attack = 0,
    });
    return &(voiced(out, pulse_hz, 0.85, out.formants) ++
        voiced(fading, pulse_hz, 0.85, out.formants) ++
        [_]Seg{engine_audio_segment.rest(0.06)} ++
        voiced(in, pulse_hz * 0.9, 0.8, in.formants) ++
        voiced(ending, pulse_hz * 0.9, 0.8, in.formants));
}

// a report: the powder's crack, a thump with the blast's air in it, the report rolling out
fn report(
    comptime gain: f32,
    comptime crack: f32,
    comptime thump: [3]f32,
    comptime roll: [3]f32,
    comptime echo: f32,
) []const Seg {
    const tail: Seg = .{
        .wave = .noise,
        .dur = roll[0],
        .freq = roll[1],
        .freq_end = roll[2],
        .vol = 0.22 * gain,
        .soft = 0.35,
        .attack = 0,
    };
    return &([_]Seg{
        .{
            .wave = .noise,
            .dur = crack,
            .freq = white,
            .vol = 0.45 * gain,
            .vol_end = 0.4 * gain,
            .attack = 0.0005,
        },
        .{
            .wave = .triangle,
            .dur = thump[0],
            .freq = thump[1],
            .freq_end = thump[2],
            .vol = 0.42 * gain,
            .vol_end = 0.22 * gain,
            .detune = 30,
            .breath = 0.45,
            .soft = 0.55,
            .attack = 0,
        },
    } ++ engine_audio_segment.tremolo(tail, echo, 0.25));
}

// a round struck: the tick of it, a thud into the body, the metal's ping
fn strike(comptime vol: f32, comptime thud_hz: f32, comptime ping_hz: f32) []const Seg {
    return &.{
        .{ .wave = .noise, .dur = 0.004, .freq = white, .vol = vol, .attack = 0.0005 },
        .{
            .wave = .triangle,
            .dur = 0.025,
            .freq = thud_hz,
            .freq_end = thud_hz * 0.55,
            .vol = vol * 0.7,
            .vol_end = vol * 0.4,
            .breath = 0.3,
            .soft = 0.6,
            .attack = 0,
        },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.07,
            .freq = ping_hz,
            .freq_end = ping_hz * 0.82,
            .vol = vol * 0.5,
            .detune = 23,
            .soft = 0.7,
        },
    };
}

// the cat shouldered: fur against the coat
pub const kitty_raise: []const Seg = &.{.{
    .wave = .noise,
    .dur = 0.06,
    .freq = 6000,
    .freq_end = 3000,
    .vol = 0,
    .vol_end = 0.07,
    .soft = 0.35,
    .attack = 0.02,
}};
pub const kitty_bullet = report(0.6, 0.006, .{ 0.05, 170, 60 }, .{ 0.1, 4000, 1500 }, 20);
pub const kitty_blast = report(0.85, 0.01, .{ 0.11, 120, 42 }, .{ 0.32, 2600, 700 }, 13);
pub const kitty_slug = report(0.8, 0.008, .{ 0.08, 140, 48 }, .{ 0.22, 3000, 900 }, 16);
pub const kitty_round_hit = strike(0.3, 220, 2100);
pub const kitty_pellet_hit = strike(0.2, 260, 1600);
pub const kitty_slug_hit = strike(0.4, 150, 1100);
// a rake: the paw lands, three claws rip across, catching
pub const kitty_rake: []const Seg = &([_]Seg{.{
    .wave = .triangle,
    .dur = 0.03,
    .freq = 150,
    .freq_end = 100,
    .vol = 0.25,
    .breath = 0.3,
    .soft = 0.6,
}} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.075,
    .freq = 14000,
    .freq_end = 6000,
    .vol = 0.3,
    .soft = 0.7,
    .attack = 0,
}, 70, 0.55));

pub const kitty_hiss_1 = hiss(tom);
pub const kitty_hiss_2 = hiss(ginger);
pub const kitty_hiss_3 = hiss(kitten);
pub const kitty_growl_1 = growl(tom);
pub const kitty_growl_2 = growl(ginger);
pub const kitty_growl_3 = growl(kitten);
pub const kitty_yowl_1 = yowl(tom);
pub const kitty_yowl_2 = yowl(ginger);
pub const kitty_yowl_3 = yowl(kitten);
pub const kitty_chirp_1 = chirp(tom);
pub const kitty_chirp_2 = chirp(ginger);
pub const kitty_chirp_3 = chirp(kitten);
pub const kitty_purr_1 = purr(tom, 25);
pub const kitty_purr_2 = purr(ginger, 26);
pub const kitty_purr_3 = purr(kitten, 28);
