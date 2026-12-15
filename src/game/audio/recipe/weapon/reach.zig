//! chip recipes of Shepherd's Reach: a long ash haft, a narrow point, the crook's bell

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the haft slid through the hands: a dry knock of wood on the grip
fn grip(comptime pitch: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = 0.018,
        .freq = pitch,
        .freq_end = pitch * 0.78,
        .vol = vol,
        .vol_end = vol * 0.3,
        .attack = 0.002,
    };
}

// a narrow point through the air: a thin rush rising to a high hiss and cut short, the point's
// whistle after it
fn stab(
    comptime dur: f32,
    comptime low: f32,
    comptime high: f32,
    comptime vol: f32,
) [3]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = dur * 0.35,
            .freq = low,
            .freq_end = high,
            .vol = vol * 0.25,
            .vol_end = vol,
            .soft = 0.55,
        },
        .{
            .wave = .noise,
            .dur = dur * 0.45,
            .freq = high,
            .freq_end = high * 0.4,
            .vol = vol,
            .vol_end = vol * 0.2,
            .soft = 0.5,
        },
        .{
            .wave = .triangle,
            .dur = dur * 0.2 + 0.03,
            .freq = 2600,
            .freq_end = 2350,
            .vol = 0.022,
            .soft = 0.8,
        },
    };
}

// the jab: the haft knocks in the hands, the point flicks out and back
pub const reach_jab: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{grip(340, 0.07)} ++ stab(
        0.1,
        3200,
        10500,
        0.14,
    ));

// the stepping thrust: the front foot plants, the haft slides long, the point drives through
pub const reach_thrust: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.05, .freq = 140, .freq_end = 90, .vol = 0.16, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.07,
        .freq = 900,
        .freq_end = 1700,
        .vol = 0.03,
        .vol_end = 0.07,
        .soft = 0.3,
    },
} ++ stab(0.17, 2200, 9500, 0.2));

// Reach comes down level for the run: the grip settles, the long haft swings down low
pub const reach_level: []const engine_audio_synth.Segment = &.{
    grip(260, 0.08),
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 700,
        .freq_end = 1600,
        .vol = 0.02,
        .vol_end = 0.09,
        .soft = 0.3,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 1600, .freq_end = 600, .vol = 0.09, .soft = 0.3 },
};

// the bell on the crook jostled as the heavy swings: two small taps
fn jingle(comptime pitch: f32, comptime vol: f32) [2]engine_audio_synth.Segment {
    return .{
        .{ .wave = .pulse, .duty = 0.125, .dur = 0.035, .freq = pitch, .vol = vol, .detune = 25 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.06,
            .freq = pitch * 1.19,
            .vol = vol * 0.7,
            .vol_end = 0.003,
            .detune = 25,
        },
    };
}

// the heavy's arc: the crook swept round wide and low, the bell shaken on its end
pub const reach_hook: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 1100,
        .freq_end = 4500,
        .vol = 0.05,
        .vol_end = 0.18,
        .soft = 0.4,
    },
    .{ .wave = .noise, .dur = 0.13, .freq = 4500, .freq_end = 1300, .vol = 0.18, .soft = 0.4 },
} ++ jingle(1900, 0.03));

// the rake: the point swept a full round, tearing through the turf on the way, the air easing
pub const reach_rake: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{.{
    .wave = .noise,
    .dur = 0.1,
    .freq = 800,
    .freq_end = 2600,
    .vol = 0.04,
    .vol_end = 0.15,
    .soft = 0.4,
}} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.18,
    .freq = 2600,
    .freq_end = 1700,
    .vol = 0.15,
    .vol_end = 0.1,
    .soft = 0.55,
}, 28, 0.55) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.1, .freq = 1700, .freq_end = 700, .vol = 0.1, .soft = 0.35 },
});

// the hop back: the front foot scuffs off, the body flies back through the air
pub const reach_hop: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.025, .freq = 2200, .freq_end = 700, .vol = 0.1, .soft = 0.5 },
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 700,
        .freq_end = 1500,
        .vol = 0.03,
        .vol_end = 0.07,
        .soft = 0.25,
    },
};

// the hop lands: both feet together, a soft heavy thud with grit under it
pub const reach_land: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.06,
        .freq = 120,
        .freq_end = 70,
        .vol = 0.16,
        .vol_end = 0.03,
        .detune = 20,
        .attack = 0.004,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 3000, .freq_end = 1600, .vol = 0.05, .soft = 0.6 },
};

// a jab's point into plate: a sharp tick, the plate punched, the point drawn back out
pub const reach_stab: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.2, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.05,
        .freq = 1400,
        .freq_end = 1150,
        .vol = 0.14,
        .vol_end = 0.04,
        .detune = 30,
    },
    .{ .wave = .noise, .dur = 0.05, .freq = 3000, .freq_end = 1000, .vol = 0.07, .soft = 0.4 },
};

// the thrust's point drives in deep and shoves the body back
pub const reach_pierce: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 7000, .vol = 0.24, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.07,
        .freq = 950,
        .freq_end = 700,
        .vol = 0.18,
        .vol_end = 0.08,
        .detune = 35,
    },
    .{
        .wave = .triangle,
        .dur = 0.06,
        .freq = 220,
        .freq_end = 120,
        .vol = 0.18,
        .vol_end = 0.03,
        .detune = 25,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 2500, .freq_end = 800, .vol = 0.05, .soft = 0.4 },
};

// the run's haft shoulders a mob out of the way: wood on plate, the plate scraping aside
pub const reach_shove: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 200,
        .freq_end = 110,
        .vol = 0.28,
        .vol_end = 0.08,
        .detune = 25,
        .attack = 0.002,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 4000, .freq_end = 1500, .vol = 0.1, .soft = 0.45 },
};

// the crook's bell struck on a mob, by blade level: what turns it annoying (1 the plain
// crook's iron sheep bell, a dull clonk; 2 the brass bell, a bright ring; 3 brass over the
// leaf blade's steel, a long peal beating as it fades)
pub const reach_bell_1: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 3000, .freq_end = 1500, .vol = 0.22, .soft = 0.5 },
    // a cowbell's two partials (x1.48): the second voice 680 cents up
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.16,
        .freq = 560,
        .freq_end = 545,
        .vol = 0.2,
        .vol_end = 0.04,
        .detune = 680,
    },
    .{ .wave = .triangle, .dur = 0.12, .freq = 545, .vol = 0.04, .detune = 680 },
};

// a handbell's partial at x2.4: the second voice 1516 cents up
pub const reach_bell_2: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = 0.18, .soft = 0.7 },
    .{
        .wave = .triangle,
        .dur = 0.36,
        .freq = 1320,
        .freq_end = 1312,
        .vol = 0.24,
        .vol_end = 0.02,
        .detune = 1516,
        .vibrato_hz = 6,
        .vibrato = 0.002,
    },
};

pub const reach_bell_3: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.008, .freq = 11000, .vol = 0.18, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.04,
        .freq = 2640,
        .freq_end = 2600,
        .vol = 0.12,
        .vol_end = 0.06,
        .detune = 18,
    },
} ++ engine_audio_segment.tremolo(.{
    .wave = .triangle,
    .dur = 0.44,
    .freq = 1760,
    .freq_end = 1750,
    .vol = 0.24,
    .vol_end = 0.02,
    .detune = 1516,
}, 7, 0.35));

// the same bell struck smaller under every other Reach blow (the user 2026-12-14: "a
// lower-exaggerated sound should play when hitting light ... similar ones for the whole
// weapon"): a tap under the jabs, the run and the rake's catch, a ring under the thrusts
pub const reach_tap_1 = struck(reach_bell_1, tap_force, tap_ring_share);
pub const reach_tap_2 = struck(reach_bell_2, tap_force, tap_ring_share);
pub const reach_tap_3 = struck(reach_bell_3, tap_force, tap_ring_share);
pub const reach_ring_1 = struck(reach_bell_1, ring_force, ring_ring_share);
pub const reach_ring_2 = struck(reach_bell_2, ring_force, ring_ring_share);
pub const reach_ring_3 = struck(reach_bell_3, ring_force, ring_ring_share);

// how hard each is struck against the heavies' bell, and how long it rings of the bell's time
const tap_force = 0.62;
const tap_ring_share = 0.55;
const ring_force = 0.75;
const ring_ring_share = 0.7;
// the strike's own click keeps its length
const click_s = 0.02;

fn struck(
    comptime bell: []const engine_audio_synth.Segment,
    comptime force: f32,
    comptime ring: f32,
) []const engine_audio_synth.Segment {
    var out = engine_audio_segment.at_gain(bell[0..bell.len].*, force);
    for (&out) |*segment| {
        if (segment.dur > click_s) segment.dur *= ring;
    }
    const final = out;
    return &final;
}

// the crook catches a mob in the rake: a hooked scrape, rising as it drags
pub const reach_catch: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.03, .freq = 6000, .freq_end = 3000, .vol = 0.14, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.05,
        .freq = 700,
        .freq_end = 900,
        .vol = 0.08,
        .vol_end = 0.03,
        .detune = 25,
    },
    .{ .wave = .noise, .dur = 0.06, .freq = 2000, .freq_end = 1200, .vol = 0.05, .soft = 0.4 },
};

// a blow a guard turns: the point skids off plate, a thin rising squeal
pub const reach_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 11000, .vol = 0.14, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.06,
        .freq = 2700,
        .freq_end = 2950,
        .vol = 0.1,
        .vol_end = 0.07,
        .detune = 18,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.1,
        .freq = 2950,
        .freq_end = 2900,
        .vol = 0.07,
        .detune = 18,
        .vibrato_hz = 30,
        .vibrato = 0.004,
    },
};

// the bell on the crook rung by every swing, growing by blade level from a ding to a huge dong
// (fight/weapon/reach.zig levels; the user 2026-12-15: "from a ding to a huge DONG"): 1 a small
// bell's ding, 2 the brass bell's dang, 3 a great bell's dong, struck hard, beating long
pub const reach_ding: []const engine_audio_synth.Segment = &.{
    engine_audio_segment.rest(0.04),
    .{ .wave = .noise, .dur = 0.004, .freq = 9000, .vol = 0.14, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.16,
        .freq = 2637,
        .freq_end = 2630,
        .vol = 0.17,
        .detune = 1516,
        .attack = 0.001,
    },
};
pub const reach_dang: []const engine_audio_synth.Segment = &.{
    engine_audio_segment.rest(0.04),
    .{ .wave = .noise, .dur = 0.006, .freq = 6000, .vol = 0.135, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.4,
        .freq = 1320,
        .freq_end = 1314,
        .vol = 0.175,
        .detune = 1516,
        .vibrato_hz = 6,
        .vibrato = 0.002,
        .attack = 0.001,
    },
};
pub const reach_dong: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    engine_audio_segment.rest(0.04),
    .{
        .wave = .noise,
        .dur = 0.012,
        .freq = 2500,
        .freq_end = 800,
        .vol = 0.28,
        .soft = 0.5,
        .attack = 0.001,
    },
    .{ .wave = .triangle, .dur = 0.03, .freq = 140, .freq_end = 100, .vol = 0.32, .vol_end = 0.32 },
} ++ engine_audio_segment.tremolo(.{
    .wave = .pulse,
    .duty = 0.25,
    .dur = 0.85,
    .freq = 196,
    .freq_end = 194,
    .vol = 0.32,
    .detune = 1516,
    .soft = 0.5,
}, 3.5, 0.3));

// round 3 (the user 2026-12-15: the dong "horrible", a 196 hz pulse buzz): three great bells on
// a page, each a triangle struck and left to ring (segment ring), a beat as it fades
// a: the heavies' bell the user likes, an octave and more lower; b: a great bell's hum, its
// strike note bright over it; c: the deepest, a low hum its x3 partial carries
fn strike(comptime partial: f32, comptime vol: f32) [2]engine_audio_synth.Segment {
    return .{
        .{ .wave = .noise, .dur = 0.008, .freq = 7000, .vol = vol, .soft = 0.6, .attack = 0.001 },
        .{
            .wave = .triangle,
            .dur = 0.035,
            .freq = partial,
            .freq_end = partial * 0.995,
            .vol = vol,
            .vol_end = 0.5 * vol,
            .detune = 1516,
        },
    };
}

fn great_bell(
    comptime hum: f32,
    comptime partial_cents: f32,
    comptime dur: f32,
    comptime beat: f32,
    comptime vol: f32,
) []const engine_audio_synth.Segment {
    const out = engine_audio_segment.ring(.{
        .wave = .triangle,
        .dur = dur,
        .freq = hum,
        .freq_end = hum * 0.997,
        .vol = vol,
        .detune = partial_cents,
        .attack = 0.002,
    }, beat, 0.3);
    return &out;
}

pub const reach_dong_a: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    engine_audio_segment.rest(0.04),
} ++ strike(3520, 0.24)) ++ great_bell(880, 1516, 0.8, 5, 0.42);
pub const reach_dong_b: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    engine_audio_segment.rest(0.04),
} ++ strike(1568, 0.28)) ++ great_bell(392, 1516, 0.95, 2.5, 0.44);
pub const reach_dong_c: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    engine_audio_segment.rest(0.04),
} ++ strike(784, 0.3)) ++ great_bell(196, 1902, 1.0, 1.8, 0.44);
