//! chip recipes of the cyborg: the thruster dash, its servo, the boots, its charged arm moves

const engine_audio_synth = @import("engine:audio/synth.zig");
const parts = @import("../parts.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

/// recipes kept unwired (no Id names them; recipes.zig checks every family's own)
pub const spare = struct {
    // the first cyborg dash, before the user had it pitched down (2026-12-06); kept unwired for the
    // vampire's bat or change: relay clack, a low kick, then the jet swelling to a hiss
    pub const high_jet_dash: []const engine_audio_synth.Segment = &.{
        .{ .wave = .noise, .dur = 0.006, .freq = 9000, .vol = 0.2, .soft = 0.8, .attack = 0.001 },
        .{ .wave = .triangle, .dur = 0.035, .freq = 150, .freq_end = 70, .vol = 0.38 },
        .{
            .wave = .noise,
            .dur = 0.05,
            .freq = 1400,
            .freq_end = 5200,
            .vol = 0.08,
            .vol_end = 0.35,
            .soft = 0.45,
        },
        .{ .wave = .noise, .dur = 0.08, .freq = 5200, .freq_end = 3600, .vol = 0.35, .soft = 0.5 },
        .{ .wave = .noise, .dur = 0.16, .freq = 3600, .freq_end = 1200, .vol = 0.2, .soft = 0.4 },
    };
    // the servo that rode the high jet, an octave over the mobs' whine
    pub const high_jet_servo: []const engine_audio_synth.Segment = &.{
        .{ .wave = .noise, .dur = 0.012, .freq = 1000, .vol = 0 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.09,
            .freq = 1180,
            .freq_end = 1760,
            .vol = 0.032,
            .vol_end = 0.11,
            .detune = 14,
            .vibrato_hz = 40,
            .vibrato = 0.006,
        },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.12,
            .freq = 1760,
            .freq_end = 1640,
            .vol = 0.11,
        },
    };
};

// a crushed attack: a few ms of low square drowned in white noise, the hard edge an action
// sound starts on (16 bit sfx habit: the transient carries the punch, the body the weight)
fn crack(comptime hz: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .dur = 0.009,
        .freq = hz,
        .freq_end = hz * 0.6,
        .vol = vol,
        .vol_end = vol * 0.8,
        .breath = 0.65,
        .attack = 0.0005,
    };
}

// the user 2026-12-07: the dash still squeaked; measured (agent/crew/cyborg-3-4): the servo
// was a thin 12.5% pulse chirping up 940 -> 1310 hz with nothing under 1 khz, and the jet's
// noise clock swept up 1 -> 3.9 khz in 55 ms; now no part rises: a crushed thump, the jet's
// clock only falls, and the servo whirs an octave under the mobs (plans/forms.txt)
pub const cyborg_dash: []const engine_audio_synth.Segment = &.{
    crack(170, 0.38),
    .{
        .wave = .pulse,
        .dur = 0.03,
        .freq = 150,
        .freq_end = 100,
        .vol = 0.36,
        .vol_end = 0.27,
        .breath = 0.45,
        .soft = 0.45,
        .detune = 30,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 2600, .freq_end = 1700, .vol = 0.32, .soft = 0.4 },
    .{ .wave = .noise, .dur = 0.2, .freq = 1700, .freq_end = 800, .vol = 0.23, .soft = 0.3 },
};
// the servo layer under the jet: a square whir settling a little, fattened by a beating voice
pub const cyborg_servo: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .dur = 0.05,
        .freq = 118,
        .freq_end = 104,
        .vol = 0.07,
        .vol_end = 0.17,
        .detune = 25,
        .soft = 0.3,
        .attack = 0.01,
    },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .duty_end = 0.3,
        .dur = 0.2,
        .freq = 104,
        .freq_end = 100,
        .vol = 0.17,
        .detune = 25,
        .soft = 0.3,
        .vibrato_hz = 18,
        .vibrato = 0.01,
    },
};
// small on purpose: a heel plate clack, a short low knock, the vents puffing out
pub const cyborg_land: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.005, .freq = 10000, .vol = 0.16, .soft = 0.8, .attack = 0.001 },
    .{ .wave = .triangle, .dur = 0.04, .freq = 130, .freq_end = 65, .vol = 0.3 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.025, .freq = 2100, .freq_end = 2000, .vol = 0.04 },
    .{ .wave = .noise, .dur = 0.1, .freq = 4200, .freq_end = 2200, .vol = 0.07, .soft = 0.35 },
};

// `base` cut into `count` pieces, each `ratio` times the one before, loud and soft in turn: a
// throb that speeds up (ratio < 1) as the pitch and level run their slide
fn throb(
    comptime base: engine_audio_synth.Segment,
    comptime count: usize,
    comptime ratio: f32,
    comptime depth: f32,
) [count]engine_audio_synth.Segment {
    var out: [count]engine_audio_synth.Segment = undefined;
    var sum: f32 = 0;
    var weight: f32 = 1;
    for (0..count) |_| {
        sum += weight;
        weight *= ratio;
    }
    const last = base.freq_end orelse base.freq;
    var piece = base.dur / sum;
    var at: f32 = 0;
    for (&out, 0..) |*each, k| {
        const start_share = at / base.dur;
        const end_share = (at + piece) / base.dur;
        const loud: f32 = if (k % 2 == 0) 1 else 1 - depth;
        const next: f32 = if (k % 2 == 0) 1 - depth else 1;
        each.* = base;
        each.dur = piece;
        each.freq = base.freq + (last - base.freq) * start_share;
        each.freq_end = base.freq + (last - base.freq) * end_share;
        each.vol = (base.vol + (base.vol_end - base.vol) * start_share) * loud;
        each.vol_end = (base.vol + (base.vol_end - base.vol) * end_share) * next;
        each.attack = if (k == 0) base.attack else 0.002;
        at += piece;
        piece *= ratio;
    }
    return out;
}

// a fifth, an octave and the plate partial (2.76x, kb/sound.txt crab shell) as cents
const fifth = 702;
const octave = 1200;
const plate = 1758;

// the arm loading: round 3 rose 2.5 octaves in 0.15 s to a 2 khz ping (the user 2026-12-07:
// a squeak); now a square power fifth winding up from 196 hz, holding in a throb that speeds
// up, the full cue a chord stab; round 4 offered it an octave lower too, the user picked this
pub const cyborg_charge: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .pulse,
        .dur = 0.2,
        .freq = 196,
        .freq_end = 523,
        .vol = 0.045,
        .vol_end = 0.11,
        .detune = fifth,
        .breath = 0.12,
        .soft = 0.55,
        .attack = 0.02,
    },
} ++ throb(.{
    .wave = .pulse,
    .duty = 0.5,
    .duty_end = 0.3,
    .dur = 0.18,
    .freq = 523,
    .freq_end = 587,
    .vol = 0.11,
    .vol_end = 0.135,
    .detune = fifth,
    .soft = 0.55,
}, 9, 0.8, 0.8) ++ [_]engine_audio_synth.Segment{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.13,
        .freq = 784,
        .freq_end = 780,
        .vol = 0.17,
        .detune = octave,
        .breath = 0.1,
        .soft = 0.5,
        .attack = 0.001,
        .vibrato_hz = 14,
        .vibrato = 0.012,
    },
});

fn share(comptime level: u8, comptime top: u8) f32 {
    return @as(f32, @floatFromInt(level - 1)) / @as(f32, @floatFromInt(top - 1));
}

// per level: the integrated loudness climbs about 1.7 lu a level (sfx.zig test: at least 1);
// the user 2026-12-04: the foreground must not grow over the ambience, so the size comes from
// the crack, the drop and the tail, not from level alone
const cannon_gain = [5]f32{ 0.42, 0.39, 0.46, 0.66, 0.78 };

// the arm cannon's release, level 1 to 5 (no laser; 16 bit buster direction, own design): a
// crushed crack, then the shot, a square diving with noise riding on it and an octave under it
// beating along, wider, longer and lower each level; from 2 a boom under it, from 3 the tail
// rumbles, from 4 the charge let go whoops up first, at 5 the comet's orbits whirl off in a
// fifth inside a long rumbling tail
fn cannon(comptime level: u8) []const engine_audio_synth.Segment {
    const t = share(level, 5);
    const whoop = [_]engine_audio_synth.Segment{.{
        .wave = .pulse,
        .dur = 0.05 + 0.03 * t,
        .freq = 160,
        .freq_end = 480,
        .vol = 0.12,
        .vol_end = 0.36,
        .detune = 30,
        .breath = 0.15,
        .soft = 0.7,
        .attack = 0.006,
    }};
    const shot = [_]engine_audio_synth.Segment{.{
        .wave = .pulse,
        .duty = 0.5,
        .duty_end = 0.25,
        .dur = 0.07 + 0.15 * t,
        .freq = 1100 - 450 * t,
        .freq_end = 260 - 150 * t,
        .vol = 0.45,
        .vol_end = 0.3,
        .detune = -octave + 25,
        .breath = 0.2 + 0.2 * t,
        .soft = 0.85 - 0.3 * t,
    }};
    const low_boom = [_]engine_audio_synth.Segment{.{
        .wave = .triangle,
        .dur = 0.05 + 0.11 * t,
        .freq = 140,
        .freq_end = 48,
        .vol = 0.45,
        .vol_end = 0.3,
        .detune = 30,
        .breath = 0.15,
        .soft = 0.6,
    }};
    const tail: engine_audio_synth.Segment = .{
        .wave = .noise,
        .dur = 0.06 + 0.26 * t,
        .freq = 3600 - 1600 * t,
        .freq_end = 1200 - 400 * t,
        .vol = 0.28 + 0.1 * t,
        .soft = 0.6 - 0.25 * t,
    };
    const orbit: engine_audio_synth.Segment = .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.26,
        .freq = 660,
        .freq_end = 330,
        .vol = 0.26,
        .detune = fifth,
        .breath = 0.55,
        .soft = 0.45,
    };
    const start = if (level >= 4) whoop ++ [_]engine_audio_synth.Segment{
        crack(240, 0.45),
    } else [_]engine_audio_synth.Segment{crack(240, 0.45)};
    const body = if (level >= 2) shot ++ low_boom else shot;
    const end = switch (level) {
        5 => engine_audio_segments.tremolo(
            engine_audio_segments.with(tail, .{ .vol_end = 0.2 }),
            18,
            0.5,
        ) ++
            engine_audio_segments.tremolo(orbit, 13, 0.6),
        3, 4 => engine_audio_segments.tremolo(tail, 24 - 4 * t, 0.45),
        else => [_]engine_audio_synth.Segment{tail},
    };
    return &engine_audio_segments.at_gain(start ++ body ++ end, cannon_gain[level - 1]);
}
pub const cyborg_cannon_1 = cannon(1);
pub const cyborg_cannon_2 = cannon(2);
pub const cyborg_cannon_3 = cannon(3);
pub const cyborg_cannon_4 = cannon(4);
pub const cyborg_cannon_5 = cannon(5);

// the overdrive punch's release, level 1 to 5: each level its own event, not one sound scaled
// (the user 2026-12-07); all open on the piston's chunk (plans/forms.txt) and a crushed crack
// 1 a dry jab; 2 a hook ringing the armored fist; 3 the rock breaker (rock tier 2): boom,
// rubble, the plate's ring; 4 the drive: the arm vents, a double ratchet, a shock ring throbs
// out; 5 the cave in: a draw back, two blows, the lower one a pit deep boom, the ground falling
// in long after
fn blow(comptime hz: f32, comptime dur: f32, comptime breath: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.45,
        .vol = 0.45,
        .vol_end = 0.28,
        .detune = -octave + 30,
        .breath = breath,
        .soft = 0.6,
    };
}
fn boom(comptime hz: f32, comptime dur: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.38,
        .vol = 0.45,
        .vol_end = 0.3,
        .detune = 35,
        .breath = 0.12,
        .soft = 0.6,
    };
}
fn rubble(comptime dur: f32, comptime hz: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.4,
        .vol = vol,
        .soft = 0.45,
    };
}
fn ring(comptime hz: f32, comptime dur: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.99,
        .vol = vol,
        .detune = plate,
        .breath = 0.1,
        .attack = 0.002,
    };
}
const punch_gain = [5]f32{ 0.585, 0.565, 0.69, 0.815, 0.99 };
const jab = parts.relay(620, 0.22) ++ [_]engine_audio_synth.Segment{
    crack(260, 0.45),
    blow(250, 0.045, 0.3),
    .{ .wave = .noise, .dur = 0.05, .freq = 2800, .freq_end = 1400, .vol = 0.25, .soft = 0.55 },
};
const hook = parts.relay(580, 0.22) ++ [_]engine_audio_synth.Segment{
    crack(230, 0.45),
    blow(220, 0.06, 0.35),
    ring(760, 0.07, 0.2),
    boom(115, 0.08),
    rubble(0.08, 2200, 0.24),
};
const breaker = parts.relay(540, 0.22) ++ [_]engine_audio_synth.Segment{
    crack(210, 0.45),
    blow(200, 0.07, 0.4),
} ++
    [_]engine_audio_synth.Segment{boom(
        110,
        0.13,
    )} ++ engine_audio_segments.tremolo(rubble(0.18, 2000, 0.34), 22, 0.45) ++
    [_]engine_audio_synth.Segment{ring(520, 0.15, 0.14)};
const drive = [_]engine_audio_synth.Segment{.{
    .wave = .noise,
    .dur = 0.07,
    .freq = 6000,
    .freq_end = 3800,
    .vol = 0.05,
    .vol_end = 0.2,
    .soft = 0.5,
    .attack = 0.01,
}} ++ parts.relay(500, 0.24) ++ parts.relay(440, 0.26) ++
    [_]engine_audio_synth.Segment{ crack(190, 0.45), blow(180, 0.09, 0.45), boom(100, 0.16) } ++
    engine_audio_segments.tremolo(.{
        .wave = .pulse,
        .dur = 0.15,
        .freq = 140,
        .freq_end = 118,
        .vol = 0.3,
        .vol_end = 0.15,
        .detune = 40,
        .breath = 0.3,
        .soft = 0.45,
    }, 15, 0.6) ++ engine_audio_segments.tremolo(rubble(0.2, 1500, 0.3), 18, 0.5);
// its boom dies out quickly, so the second blow strikes on its own
const first_blow = [_]engine_audio_synth.Segment{
    crack(200, 0.45),
    blow(200, 0.07, 0.4),
    engine_audio_segments.with(boom(110, 0.08), .{ .vol_end = 0.08 }),
};
const cave_in = [_]engine_audio_synth.Segment{.{
    .wave = .pulse,
    .dur = 0.07,
    .freq = 330,
    .freq_end = 150,
    .vol = 0.15,
    .vol_end = 0.3,
    .detune = -octave + 20,
    .breath = 0.2,
    .soft = 0.5,
    .attack = 0.008,
}} ++ parts.relay(460, 0.26) ++ first_blow ++
    [_]engine_audio_synth.Segment{ crack(130, 0.45), blow(150, 0.1, 0.5), boom(85, 0.3) } ++
    engine_audio_segments.tremolo(
        rubble(0.26, 1300, 0.26),
        11,
        0.5,
    ) ++ [_]engine_audio_synth.Segment{ring(330, 0.15, 0.12)};
pub const cyborg_punch_1: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(jab, punch_gain[0]);
pub const cyborg_punch_2: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(hook, punch_gain[1]);
pub const cyborg_punch_3: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(breaker, punch_gain[2]);
pub const cyborg_punch_4: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(drive, punch_gain[3]);
pub const cyborg_punch_5: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(cave_in, punch_gain[4]);

// the beam saber's swing (16 bit saber direction, own design): the blade is a square with
// noise riding on it (breath), so the swish and the beam's buzz sound at once; it whips up,
// cuts down and buzzes out; the user 2026-12-07: the three further apart, red and green
// mightier; blue the quick light one: a bright whip and a short clean buzz; red a torn heavy
// cleaver: a crushed crack, a slow nasal cut with an octave under it, a thud, a rattling
// growl; green the great blade: a sparkle, the widest cut in a fifth, a deep swell, a long
// smooth hum that pulses out
const Whip = struct { low: f32, high: f32, rise: f32, fall: f32, duty: f32, under: f32 };
fn whip(comptime w: Whip, comptime breath: f32, comptime vol: f32) [2]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .pulse,
            .duty = w.duty,
            .dur = w.rise,
            .freq = w.low,
            .freq_end = w.high,
            .vol = vol * 0.3,
            .vol_end = vol,
            .detune = w.under,
            .breath = breath,
            .soft = 0.55,
            .attack = 0.006,
        },
        .{
            .wave = .pulse,
            .duty = w.duty,
            .duty_end = 0.5,
            .dur = w.fall,
            .freq = w.high,
            .freq_end = w.low * 0.5,
            .vol = vol,
            .vol_end = vol * 0.4,
            .detune = w.under,
            .breath = breath,
            .soft = 0.45,
        },
    };
}
// blue by the human saber's swing, red and green over it (sfx.zig tests)
const saber_gain = [3]f32{ 0.53, 0.45, 0.51 };
pub const cyborg_saber_1: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain(whip(.{
        .low = 360,
        .high = 900,
        .rise = 0.035,
        .fall = 0.08,
        .duty = 0.25,
        .under = 0,
    }, 0.6, 0.3) ++ [_]engine_audio_synth.Segment{
        .{
            .wave = .pulse,
            .dur = 0.14,
            .freq = 180,
            .freq_end = 172,
            .vol = 0.12,
            .detune = 14,
            .breath = 0.15,
            .soft = 0.6,
            .vibrato_hz = 30,
            .vibrato = 0.02,
        },
    }, saber_gain[0]);
pub const cyborg_saber_2: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain([_]engine_audio_synth.Segment{
        crack(150, 0.4),
    } ++ whip(.{
        .low = 170,
        .high = 440,
        .rise = 0.05,
        .fall = 0.12,
        .duty = 0.125,
        .under = -octave + 25,
    }, 0.75, 0.34) ++ [_]engine_audio_synth.Segment{boom(95, 0.08)} ++
        engine_audio_segments.tremolo(.{
            .wave = .pulse,
            .duty = 0.125,
            .duty_end = 0.25,
            .dur = 0.3,
            .freq = 112,
            .freq_end = 100,
            .vol = 0.2,
            .detune = 45,
            .breath = 0.35,
            .soft = 0.45,
        }, 13, 0.55), saber_gain[1]);
pub const cyborg_saber_3: []const engine_audio_synth.Segment =
    &engine_audio_segments.at_gain([_]engine_audio_synth.Segment{.{
        .wave = .triangle,
        .dur = 0.04,
        .freq = 880,
        .freq_end = 1320,
        .vol = 0.04,
        .vol_end = 0.1,
        .detune = fifth,
        .breath = 0.3,
        .attack = 0.004,
    }} ++ whip(.{
        .low = 280,
        .high = 820,
        .rise = 0.05,
        .fall = 0.14,
        .duty = 0.25,
        .under = fifth,
    }, 0.45, 0.32) ++ [_]engine_audio_synth.Segment{.{
        .wave = .triangle,
        .dur = 0.1,
        .freq = 130,
        .freq_end = 60,
        .vol = 0.4,
        .vol_end = 0.3,
        .detune = -octave + 15,
        .soft = 0.7,
    }} ++ engine_audio_segments.tremolo(.{
        .wave = .pulse,
        .duty = 0.5,
        .duty_end = 0.3,
        .dur = 0.42,
        .freq = 110,
        .freq_end = 108,
        .vol = 0.2,
        .detune = fifth,
        .breath = 0.08,
        .soft = 0.4,
        .vibrato_hz = 5,
        .vibrato = 0.008,
    }, 7, 0.45), saber_gain[2]);
