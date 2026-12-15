//! chip recipes of Boulderhead: a stone on a mast, low heavy air, the ground taking the blow

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the mast creaks under the stone's weight as it is hauled round: a low wavering groan
fn creak(comptime dur: f32, comptime pitch: f32, comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = dur,
        .freq = pitch,
        .freq_end = pitch * 0.85,
        .vol = vol,
        .vol_end = vol * 0.1,
        .vibrato_hz = 22,
        .vibrato = 0.1,
        .detune = 25,
    };
}

// a big stone through the air: a slow low whoosh swelling and falling away
fn heave(
    comptime dur: f32,
    comptime low: f32,
    comptime high: f32,
    comptime vol: f32,
) [2]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = dur * 0.45,
            .freq = low,
            .freq_end = high,
            .vol = vol * 0.05,
            .vol_end = vol,
            .soft = 0.3,
        },
        .{
            .wave = .noise,
            .dur = dur * 0.55,
            .freq = high,
            .freq_end = low * 0.7,
            .vol = vol,
            .vol_end = 0.01,
            .soft = 0.35,
        },
    };
}

// the ground takes the stone: a hard crack, a deep thump under it, earth crumbling after
fn thump(
    comptime low: f32,
    comptime vol: f32,
    comptime crumble: f32,
) [3]engine_audio_synth.Segment {
    return .{
        .{
            .wave = .noise,
            .dur = 0.015,
            .freq = 3500,
            .freq_end = 1200,
            .vol = vol * 0.7,
            .soft = 0.4,
        },
        .{
            .wave = .triangle,
            .dur = 0.16,
            .freq = low,
            .freq_end = low * 0.42,
            .vol = vol,
            .vol_end = vol * 0.15,
            .detune = 35,
            .attack = 0.004,
        },
        .{
            .wave = .noise,
            .dur = crumble,
            .freq = 3200,
            .freq_end = 1800,
            .vol = vol * 0.15,
            .vol_end = 0.01,
            .soft = 0.7,
        },
    };
}

// the pendulum: the mast groans as the stone swings low through the air
pub const boulderhead_swing: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{creak(0.08, 150, 0.08)} ++
        heave(0.3, 500, 1700, 0.18));

// the back swing, hauled back the other way: a step lower, a touch shorter
pub const boulderhead_back: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{creak(0.07, 140, 0.08)} ++
        heave(0.27, 420, 1500, 0.18));

// the crush coming over the top: the stone lifted, a long heavy rush down
pub const boulderhead_crush: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{creak(0.1, 170, 0.07)} ++
        heave(0.32, 380, 2100, 0.2));

pub const boulderhead_crush_land: []const engine_audio_synth.Segment = &thump(105, 0.36, 0.18);

// the spin: the stone hauled round at arm's length, its air wavering as it turns
pub const boulderhead_spin: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{creak(0.08, 140, 0.08)} ++
        engine_audio_segment.tremolo(.{
            .wave = .noise,
            .dur = 0.4,
            .freq = 600,
            .freq_end = 1400,
            .vol = 0.17,
            .vol_end = 0.04,
            .soft = 0.35,
        }, 14, 0.6));

// the drop let go: the charge holds the stone up, so its release is the fall, a rush plunging
pub const boulderhead_drop: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 2400,
        .freq_end = 600,
        .vol = 0.12,
        .vol_end = 0.26,
        .soft = 0.35,
    },
};

// the drop lands and the ground splits: the thump, then the crack tearing away ahead, a
// rumble rolling out under it
pub const boulderhead_quake: []const engine_audio_synth.Segment =
    &(thump(90, 0.4, 0.05) ++ engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.42,
        .freq = 1400,
        .freq_end = 260,
        .vol = 0.2,
        .vol_end = 0.02,
        .soft = 0.2,
    }, 26, 0.7));

// the stone into a mob: a dull heavy clonk of rock on plate, the plate ringing low
pub const boulderhead_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 3000, .freq_end = 1000, .vol = 0.26, .soft = 0.4 },
    .{
        .wave = .triangle,
        .dur = 0.08,
        .freq = 160,
        .freq_end = 80,
        .vol = 0.32,
        .vol_end = 0.1,
        .detune = 30,
        .attack = 0.003,
    },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.12,
        .freq = 620,
        .freq_end = 560,
        .vol = 0.06,
        .vol_end = 0.01,
        .detune = 20,
    },
};

// a blow a guard turns: the stone bounces off plate with a hollow knock
pub const boulderhead_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 4000, .vol = 0.16, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.5,
        .dur = 0.1,
        .freq = 300,
        .freq_end = 260,
        .vol = 0.14,
        .vol_end = 0.02,
        .detune = 22,
    },
};

// a hurled mob meets a wall or rock (any move's knock): a crunch of plate on stone and a
// rattle of bits falling off
pub const wall_slam: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.03, .freq = 5000, .freq_end = 1500, .vol = 0.3, .soft = 0.45 },
    .{
        .wave = .triangle,
        .dur = 0.1,
        .freq = 140,
        .freq_end = 60,
        .vol = 0.36,
        .vol_end = 0.06,
        .detune = 30,
        .attack = 0.003,
    },
} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.12,
    .freq = 6500,
    .freq_end = 4500,
    .vol = 0.08,
    .vol_end = 0.01,
    .soft = 0.6,
}, 40, 0.8));

// rock spikes burst up out of the ground behind the crack's front: a short stony crunch
pub const boulderhead_spike: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 5200, .freq_end = 2600, .vol = 0.14, .soft = 0.5 },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 260,
        .freq_end = 150,
        .vol = 0.12,
        .vol_end = 0.02,
        .detune = 25,
        .attack = 0.003,
    },
};

// the crack's front runs into a wall: earth heaving against stone, a low dull thud, then clods
// pattering back off it
pub const boulderhead_crack_wall: []const engine_audio_synth.Segment =
    &([_]engine_audio_synth.Segment{
        .{ .wave = .noise, .dur = 0.03, .freq = 2400, .freq_end = 900, .vol = 0.2, .soft = 0.55 },
        .{
            .wave = .triangle,
            .dur = 0.12,
            .freq = 110,
            .freq_end = 55,
            .vol = 0.3,
            .vol_end = 0.04,
            .detune = 20,
            .attack = 0.004,
        },
    } ++ engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.16,
        .freq = 3200,
        .freq_end = 1800,
        .vol = 0.07,
        .vol_end = 0.01,
        .soft = 0.7,
    }, 30, 0.8));

// Millstone roll: the stone let off the mast rolls away on its rope, grinding over the ground
pub const boulderhead_grind: []const engine_audio_synth.Segment = &(engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.36,
    .freq = 1100,
    .freq_end = 1600,
    .vol = 0.16,
    .vol_end = 0.05,
    .soft = 0.5,
}, 18, 0.55) ++ [_]engine_audio_synth.Segment{creak(0.08, 150, 0.05)});

// the rope snaps taut at the run's end and the stone is hauled back: a hemp creak, a rattle
pub const boulderhead_reel: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    creak(0.12, 190, 0.08),
} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.18,
    .freq = 2600,
    .freq_end = 1800,
    .vol = 0.1,
    .vol_end = 0.02,
    .soft = 0.55,
}, 30, 0.7));

// the blade levels' layers (fight/weapon/boulderhead.zig sounds.levels)
// 2 the hooped stone: its iron hoop rattles loose on the stone
pub const boulder_hoop_rattle: []const engine_audio_synth.Segment =
    &engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.14,
        .freq = 5000,
        .freq_end = 4000,
        .vol = 0.264,
        .vol_end = 0.066,
        .soft = 0.6,
    }, 30, 0.85);
// the hoop strikes the plate: an iron clang ringing low and out of tune
pub const boulder_hoop_clang: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 6000, .vol = 0.22, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.28,
        .freq = 410,
        .freq_end = 405,
        .vol = 0.24,
        .detune = 1758,
        .attack = 0.001,
    },
};
// 3 the millstone: it grinds on its axle hauled round
pub const boulder_mill_grind: []const engine_audio_synth.Segment = &(engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.08,
    .freq = 1600,
    .freq_end = 1300,
    .vol = 0.075,
    .vol_end = 0.27,
    .soft = 0.35,
}, 22, 0.6) ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.16,
    .freq = 1300,
    .freq_end = 1000,
    .vol = 0.27,
    .soft = 0.35,
}, 22, 0.6));
// the millstone lands: a deep thump, the stone grinding the plate as it rolls off
pub const boulder_mill_crunch: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.07, .freq = 130, .freq_end = 70, .vol = 0.299, .detune = 25 },
} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.14,
    .freq = 2600,
    .freq_end = 900,
    .vol = 0.249,
    .vol_end = 0.033,
    .soft = 0.4,
}, 32, 0.7));
