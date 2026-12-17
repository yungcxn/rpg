//! the hands scroll's sounds: the glove's darts, Backpfeifen, flick, stomps, count, claps, cut in

const std = @import("std");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

const Seg = engine_audio_synth.Segment;

// a white noise clock: the register steps every sample
const white = 32000;
// the glove's contacts after its send, in s (fight/weapon/glove.zig, 60 ticks a s)
const slap_contact = 14.0 / 60.0;
const flick_contact = 12.0 / 60.0;
const stomp_contact = 20.0 / 60.0;
const stomp_rise = 16.0 / 60.0;
// the cut in: the band opens, the hand falls from the top and lands on its 24th tick, the band
// closes over its last 8 (view/fight/glove.zig)
const cut_in_open = 4.0 / 60.0;
const cut_in_landed = 24.0 / 60.0;
const cut_in_close = 8.0 / 60.0;
const cut_in_length = 74.0 / 60.0;

/// `base` cut in `n` pieces, its throat gliding to `formants_end` and its volume to `vol_end`
/// along `curve` (1 a line, 2 slow then fast: a thing falling nearer)
fn glide(
    comptime base: Seg,
    comptime n: usize,
    comptime formants_end: [2]f32,
    comptime curve: f32,
) [n]Seg {
    @setEvalBranchQuota(100_000);
    var out: [n]Seg = undefined;
    const freq_last = base.freq_end orelse base.freq;
    for (&out, 0..) |*piece, i| {
        const start: f32 = @as(f32, @floatFromInt(i)) / n;
        const end: f32 = @as(f32, @floatFromInt(i + 1)) / n;
        piece.* = base;
        piece.dur = base.dur / n;
        piece.freq = base.freq + (freq_last - base.freq) * start;
        piece.freq_end = base.freq + (freq_last - base.freq) * end;
        piece.vol = base.vol + (base.vol_end - base.vol) * std.math.pow(f32, start, curve);
        piece.vol_end = base.vol + (base.vol_end - base.vol) * std.math.pow(f32, end, curve);
        for (&piece.formants, base.formants, formants_end) |*now, from, to| {
            now.* = from + (to - from) * start;
        }
        piece.attack = if (i == 0) base.attack else 0;
    }
    return out;
}

/// `segments` at `gain`, then silence up to `at` s (a sound timed to a contact)
fn to_contact(
    comptime at: f32,
    comptime gain: f32,
    comptime segments: anytype,
) [segments.len + 1]Seg {
    var length: f32 = 0;
    for (segments) |each| length += each.dur;
    std.debug.assert(at > length);
    return engine_audio_segment.at_gain(segments, gain) ++
        [_]Seg{engine_audio_segment.rest(at - length)};
}

// the bare skin of a blow: a dry crack the ear takes for the contact
fn crack(comptime vol: f32) Seg {
    return .{
        .wave = .noise,
        .dur = 0.003,
        .freq = white,
        .vol = vol,
        .vol_end = vol * 0.9,
        .attack = 0.0005,
    };
}

// a flat palm meeting something: a broad smack through an open throat with its low body under
// it (`hz` the body, `mouth` the smack's colour, `chest` the body's share)
fn smack(
    comptime hz: f32,
    comptime mouth: [2]f32,
    comptime chest: f32,
    comptime dur: f32,
    comptime vol: f32,
) Seg {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.72,
        .vol = vol,
        .vol_end = vol * 0.22,
        .breath = 0.8,
        .formants = mouth,
        .formant_q = 1.3,
        .chest = chest,
        .soft = 0.5,
        .attack = 0,
    };
}

// air pushed aside: white noise through a low throat, `mouth` its colour, dulled as the plain
// swing is (a bright whoosh reads as hiss)
fn air(comptime dur: f32, comptime mouth: [2]f32, comptime vol: f32, comptime vol_end: f32) Seg {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = white,
        .vol = vol,
        .vol_end = vol_end,
        .formants = mouth,
        .formant_q = 1.4,
        .chest = 0.1,
        .soft = 0.35,
    };
}

// a quick rush of air (a swing, a swish): an open throat, `attack` s to swell in
fn rush(
    comptime dur: f32,
    comptime mouth: [2]f32,
    comptime vol: f32,
    comptime vol_end: f32,
    comptime attack: f32,
) Seg {
    return engine_audio_segment.with(air(dur, mouth, vol, vol_end), .{
        .formant_q = 1,
        .attack = attack,
    });
}

// the low weight under a blow: a triangle falling away (a pulse there would click), soft so
// its start joins the smack before it without a jump
fn boom(comptime from: f32, comptime to: f32, comptime dur: f32, comptime vol: f32) Seg {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = from,
        .freq_end = to,
        .vol = vol,
        .vol_end = 0,
        .soft = 0.35,
        .attack = 0.002,
    };
}

// the glove's cuff and fingers fluttering as it darts out
const flutter = engine_audio_segment.tremolo(air(0.09, .{ 900, 2200 }, 0.04, 0.1), 26, 0.6);

// the glove darts out, cocks and swings into the cheek right at the contact
const dart_swing = [_]Seg{
    rush(0.11, .{ 1100, 2800 }, 0.03, 0.15, 0.01),
    rush(0.012, .{ 1400, 3300 }, 0.15, 0, 0),
};
pub const glove_dart: []const Seg = &to_contact(slap_contact, 1.2, flutter ++ dart_swing);

// the glove darts out, turns and loads the finger against the thumb, a leathery stretch
const stretch = engine_audio_segment.with(air(0.06, .{ 700, 1500 }, 0.015, 0.07), .{
    .freq = 2600,
    .formant_q = 2.5,
});
const load_stretch = [_]Seg{
    stretch,
    engine_audio_segment.with(stretch, .{ .dur = 0.01, .vol = 0.07, .vol_end = 0, .attack = 0 }),
};
pub const glove_load: []const Seg = &to_contact(flick_contact, 1, flutter ++ load_stretch);

// the Backpfeife: a crack, the flat palm's smack on the cheek, the sting in the air after
pub const glove_slap: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.42),
    smack(150, .{ 1400, 3300 }, 0.35, 0.06, 0.42),
    air(0.07, .{ 1000, 2500 }, 0.09, 0),
}, 0.72);

// the backhand: the knuckles' side, thinner, higher and quicker
pub const glove_slap_back: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.4),
    smack(185, .{ 1500, 3400 }, 0.25, 0.045, 0.4),
    air(0.06, .{ 1300, 3200 }, 0.08, 0),
}, 0.8);

// the flick: the nail snaps out, a hollow knock on the skull, the weight sent through
pub const glove_flick: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.45),
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.045,
        .freq = 560,
        .freq_end = 470,
        .vol = 0.38,
        .vol_end = 0.12,
        .breath = 0.25,
        .formants = .{ 650, 1700 },
        .formant_q = 3,
        .chest = 0.4,
        .attack = 0,
    },
    boom(130, 58, 0.1, 0.34),
}, 0.85);

// the gold rays out of a contact: a sparkle shimmering out, then a ring left hanging
pub const glove_glint: []const Seg = &(engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.11,
    .freq = white,
    .vol = 0.11,
    .vol_end = 0.045,
    .formants = .{ 3800, 5600 },
    .formant_q = 2,
    .soft = 0.5,
    .attack = 0.002,
}, 34, 0.7) ++ engine_audio_segment.ring(.{
    .wave = .triangle,
    .dur = 0.3,
    .freq = 1975.5,
    .vol = 0.11,
    .detune = 1758,
    .attack = 0.004,
}, 7, 0.3));

// a clap stack set on the mob: a small pat of two fingers and a pip (put higher each stack)
pub const glove_stack: []const Seg = &.{
    air(0.022, .{ 1600, 3800 }, 0.25, 0.04),
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.06, .freq = 1046.5, .vol = 0.088, .attack = 0.002 },
};

// the stack that fills it: the pat, three pips up and the top one ringing, the clap is coming
pub const glove_armed: []const Seg = &([_]Seg{
    air(0.022, .{ 1600, 3800 }, 0.22, 0.03),
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.04, .freq = 1046.5, .vol = 0.07, .attack = 0.002 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.04, .freq = 1318.5, .vol = 0.075, .attack = 0.002 },
} ++ engine_audio_segment.ring(.{
    .wave = .pulse,
    .duty = 0.25,
    .dur = 0.24,
    .freq = 1568,
    .vol = 0.08,
    .detune = 8,
    .attack = 0.002,
}, 0, 0));

// the two big gloves pop in out of their puffs, either side, and lean in for the clap
const puff = engine_audio_segment.with(air(0.04, .{ 420, 1000 }, 0.2, 0), .{
    .attack = 0.002,
    .soft = 0.45,
});
const clap_lean = [_]Seg{
    puff,
    engine_audio_segment.rest(0.02),
    puff,
    rush(0.08, .{ 1200, 3000 }, 0.02, 0.14, 0.01),
    rush(0.01, .{ 1400, 3400 }, 0.14, 0, 0),
};
pub const glove_clap_in: []const Seg = &to_contact(12.0 / 60.0, 1, clap_lean);

// the double clap: two big palms flat together round the mob, a huge flat smack, a boom
pub const glove_clap: []const Seg = &.{
    crack(0.45),
    smack(130, .{ 1100, 2700 }, 0.45, 0.09, 0.45),
    boom(82, 44, 0.26, 0.32),
};

// the count begins: the glove flutters up over the head
const up_swell = engine_audio_segment.with(air(0.12, .{ 700, 1700 }, 0.03, 0.14), .{
    .attack = 0.01,
});
pub const glove_up: []const Seg = &.{
    up_swell,
    engine_audio_segment.with(air(0.05, .{ 900, 2200 }, 0.14, 0), .{ .attack = 0 }),
};

// a finger pops up over the head: a plock falling (a rising one squeaks), a count higher each
fn pop(comptime hz: f32, comptime vol: f32) [2]Seg {
    return .{
        .{
            .wave = .triangle,
            .dur = 0.035,
            .freq = hz,
            .freq_end = hz * 0.42,
            .vol = vol,
            .vol_end = vol * 0.35,
            .breath = 0.15,
            .formants = .{ hz * 0.8, hz * 1.9 },
            .formant_q = 2,
            .chest = 0.6,
            .attack = 0.001,
        },
        .{ .wave = .triangle, .dur = 0.03, .freq = hz * 0.42, .vol = vol * 0.35, .attack = 0 },
    };
}
pub const glove_count_1: []const Seg = &pop(900, 0.26);
pub const glove_count_2: []const Seg = &pop(900 * 1.335, 0.27);
// the third finger: the full count, the pop twice and a sparkle as the hand is ready
pub const glove_count_3: []const Seg = &(pop(900 * 1.782, 0.24) ++ pop(900 * 2, 0.16) ++
    engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.12,
        .freq = white,
        .vol = 0.04,
        .vol_end = 0,
        .formants = .{ 3800, 5600 },
        .formant_q = 2,
        .soft = 0.5,
    }, 30, 0.7));

// the stomp sent: the hand rises and grows in a swelling whoom, then rushes down to the contact
const lift_swell = engine_audio_segment.with(air(stomp_rise, .{ 380, 900 }, 0.02, 0.13), .{
    .attack = 0.01,
});
const lift_rush = glide(lift_swell, 8, .{ 900, 2100 }, 1.5) ++ [_]Seg{
    rush(0.055, .{ 1500, 3600 }, 0.1, 0.18, 0),
    rush(0.01, .{ 1700, 4000 }, 0.18, 0, 0),
};
pub const glove_lift: []const Seg = &to_contact(stomp_contact, 1.2, lift_rush);

// the stomp by the count let go: the palm flat in the ground, deeper and heavier each count
// (the rubble under the higher ones is its own voice: glove_rubble)
pub const glove_stomp_0: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.38),
    smack(125, .{ 600, 1500 }, 0.55, 0.06, 0.4),
    boom(78, 50, 0.12, 0.24),
}, 0.8);
pub const glove_stomp_1: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.42),
    smack(115, .{ 560, 1400 }, 0.6, 0.07, 0.42),
    boom(70, 42, 0.18, 0.3),
}, 0.85);
pub const glove_stomp_2: []const Seg = &engine_audio_segment.at_gain([_]Seg{
    crack(0.45),
    smack(108, .{ 520, 1300 }, 0.6, 0.08, 0.44),
    boom(64, 36, 0.26, 0.36),
}, 0.9);
// the full count in the world: the formed hand slams down, the ground gives a deep boom
pub const glove_stomp_full: []const Seg = &.{
    crack(0.45),
    smack(110, .{ 700, 1600 }, 0.6, 0.12, 0.45),
    boom(72, 30, 0.5, 0.45),
};

// the cracked ground's clods and pebbles knocking down after a stomp, uneven, dying out
pub const glove_rubble: []const Seg = &rubble();
const rubble_taps = 9;
fn rubble() [2 * rubble_taps]Seg {
    var out: [2 * rubble_taps]Seg = undefined;
    const gaps = [rubble_taps]f32{ 0.018, 0.031, 0.022, 0.044, 0.027, 0.058, 0.036, 0.07, 0.05 };
    const colours = [rubble_taps]f32{ 1, 1.3, 0.85, 1.15, 0.9, 1.25, 1, 0.8, 1.1 };
    for (0..rubble_taps) |k| {
        const fade = 1 - @as(f32, @floatFromInt(k)) / rubble_taps;
        const hz = 1100 * colours[k];
        out[2 * k] = .{
            .wave = .noise,
            .dur = 0.012,
            .freq = white,
            .vol = 0.38 * fade,
            .vol_end = 0,
            .formants = .{ hz, hz * 1.8 },
            .formant_q = 2.2,
            .chest = 0.3,
            .soft = 0.5,
            .attack = 0.001,
        };
        out[2 * k + 1] = engine_audio_segment.rest(gaps[k]);
    }
    return out;
}

// the full count's cut in: the band swishes open, the big hand rushes down the screen nearer
// and nearer, slams on the band's floor, the world holds still, the band swishes shut
const cut_in_fall = [_]Seg{
    rush(cut_in_open - 0.008, .{ 2400, 6000 }, 0.03, 0.13, 0.004),
    rush(0.008, .{ 2400, 6000 }, 0.13, 0.02, 0),
} ++ glide(.{
    .wave = .pulse,
    .dur = cut_in_landed - cut_in_open,
    .freq = 240,
    .freq_end = 120,
    .vol = 0.02,
    .vol_end = 0.22,
    .breath = 0.92,
    .formants = .{ 2600, 5600 },
    .formant_q = 1.6,
    .chest = 0.05,
    .soft = 0.7,
    .attack = 0.004,
}, 12, .{ 700, 1500 }, 2);
const cut_in_slam = cut_in_fall ++ [_]Seg{
    crack(0.45),
    smack(120, .{ 900, 2200 }, 0.5, 0.08, 0.45),
    boom(70, 38, 0.32, 0.36),
};
const cut_in_shut = [_]Seg{
    rush(cut_in_close - 0.01, .{ 3000, 6500 }, 0.1, 0.02, 0.004),
    rush(0.01, .{ 2000, 4500 }, 0.02, 0, 0),
};
pub const glove_cut_in: []const Seg =
    &(to_contact(cut_in_length - cut_in_close, 1, cut_in_slam) ++ cut_in_shut);

// after the cut in: a cloud billows up over the mob, the hand forms in it, then drops on them
const cloud = engine_audio_segment.with(air(0.2, .{ 320, 820 }, 0.03, 0.17), .{
    .soft = 0.5,
    .attack = 0.01,
});
const form_drop = engine_audio_segment.tremolo(cloud, 14, 0.35) ++ [_]Seg{
    engine_audio_segment.with(cloud, .{
        .dur = 0.06,
        .formants = .{ 380, 900 },
        .vol = 0.17,
        .vol_end = 0.02,
        .attack = 0,
    }),
    rush(0.06, .{ 1500, 3600 }, 0.04, 0.18, 0.004),
    rush(0.01, .{ 1700, 4000 }, 0.18, 0, 0),
};
pub const glove_form: []const Seg = &to_contact(stomp_contact, 1.1, form_drop);

// a key with nobody in reach: the glove wags "no", two dry cuff flaps and a falling tut
const tut: Seg = .{ .wave = .triangle, .dur = 0.05, .freq = 523, .vol = 0.095, .vol_end = 0.03 };
pub const glove_no: []const Seg = &.{
    air(0.018, .{ 2000, 4600 }, 0.19, 0),
    tut,
    engine_audio_segment.rest(0.03),
    air(0.018, .{ 1800, 4200 }, 0.16, 0),
    engine_audio_segment.with(tut, .{ .dur = 0.07, .freq = 440, .vol = 0.088, .vol_end = 0 }),
};
