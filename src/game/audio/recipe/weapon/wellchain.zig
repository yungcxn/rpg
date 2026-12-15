//! chip recipes of the Well Chain: air cut by a heavy head, links rattling, iron meeting iron

const engine_audio_synth = @import("engine:audio/synth.zig");
const part = @import("../part.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the links run through the hand: a bright noise band the tremolo chops into a rattle
fn rattle(comptime dur: f32, comptime vol: f32, comptime vol_end: f32) engine_audio_synth.Segment {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = 7000,
        .freq_end = 5200,
        .vol = vol,
        .vol_end = vol_end,
        .soft = 0.6,
    };
}

// the lash: a low heavy whoosh as the head comes round, the links rattling after it
pub const wellchain_lash: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 900,
        .freq_end = 2600,
        .vol = 0.04,
        .vol_end = 0.17,
        .soft = 0.35,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 2600, .freq_end = 1200, .vol = 0.17, .soft = 0.3 },
} ++ engine_audio_segment.tremolo(rattle(0.12, 0.08, 0.01), 34, 0.8));

// the back lash: the same whoosh a fifth lower, coming back across
pub const wellchain_back: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 650,
        .freq_end = 1800,
        .vol = 0.04,
        .vol_end = 0.17,
        .soft = 0.3,
    },
    .{ .wave = .noise, .dur = 0.08, .freq = 1800, .freq_end = 850, .vol = 0.17, .soft = 0.28 },
} ++ engine_audio_segment.tremolo(rattle(0.1, 0.07, 0.01), 30, 0.8));

// a turn of the whirl: the head swinging past the ear, rising and falling once
pub const wellchain_whirl: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.08,
        .freq = 700,
        .freq_end = 1900,
        .vol = 0.03,
        .vol_end = 0.13,
        .soft = 0.3,
    },
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 1900,
        .freq_end = 800,
        .vol = 0.13,
        .vol_end = 0.02,
        .soft = 0.3,
        .vibrato_hz = 22,
        .vibrato = 0.2,
    },
};

// the cast: a short throw, then the chain paying out link by link, slowing as it runs out
pub const wellchain_cast: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.04,
        .freq = 1500,
        .freq_end = 4000,
        .vol = 0.05,
        .vol_end = 0.15,
        .soft = 0.45,
    },
} ++ engine_audio_segment.tremolo(rattle(0.1, 0.12, 0.08), 45, 0.85) ++
    engine_audio_segment.tremolo(rattle(0.14, 0.08, 0.01), 28, 0.85));

// the reel: drawn in hand over hand, three hauls of rattling links
pub const wellchain_reel: []const engine_audio_synth.Segment = &(engine_audio_segment.tremolo(
    rattle(0.07, 0.1, 0.04),
    40,
    0.8,
) ++
    [_]engine_audio_synth.Segment{.{
        .wave = .noise,
        .dur = 0.04,
        .freq = 3000,
        .vol = 0,
        .soft = 0.5,
    }} ++
    engine_audio_segment.tremolo(rattle(0.07, 0.1, 0.04), 40, 0.8) ++
    [_]engine_audio_synth.Segment{.{
        .wave = .noise,
        .dur = 0.04,
        .freq = 3000,
        .vol = 0,
        .soft = 0.5,
    }} ++
    engine_audio_segment.tremolo(rattle(0.08, 0.09, 0.01), 36, 0.8));

// the slam lets go: the charge already holds the head up, so its release is the chain snapping
// over the top, a short whip crack the landing thump follows at once
pub const wellchain_slam: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 2500, .freq_end = 9000, .vol = 0.06, .vol_end = 0.2 },
    .{ .wave = .noise, .dur = 0.04, .freq = 9000, .freq_end = 4000, .vol = 0.2, .soft = 0.6 },
};

// the slam lands: the head drives into the ground, a deep thump, the chain crashing down after
pub const wellchain_slam_land: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.015, .freq = 3500, .freq_end = 1200, .vol = 0.3, .soft = 0.4 },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 110,
        .freq_end = 48,
        .vol = 0.42,
        .vol_end = 0.08,
        .detune = 30,
        .attack = 0.004,
    },
} ++ engine_audio_segment.tremolo(rattle(0.16, 0.1, 0.01), 32, 0.85));

// the hook takes hold: a hard bite of iron and the chain snapping taut with a short ring
pub const wellchain_hook: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 8000, .vol = 0.22, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.03,
        .freq = 520,
        .freq_end = 380,
        .vol = 0.2,
        .detune = 25,
        .attack = 0.002,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 1250,
        .freq_end = 1180,
        .vol = 0.07,
        .vol_end = 0.01,
        .detune = 15,
    },
};

// the leap rides the chain: a rush of air rising, the links singing taut
pub const wellchain_leap: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 800,
        .freq_end = 3200,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.35,
    },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.12,
        .freq = 900,
        .freq_end = 1300,
        .vol = 0.05,
        .vol_end = 0.01,
        .vibrato_hz = 30,
        .vibrato = 0.04,
    },
};

// a head landing on a mob: a heavy iron clank, the links slapping after it
pub const wellchain_hit: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.012, .freq = 6000, .freq_end = 2500, .vol = 0.24, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.05,
        .freq = 310,
        .freq_end = 220,
        .vol = 0.26,
        .detune = 35,
        .attack = 0.002,
    },
    .{ .wave = .triangle, .dur = 0.06, .freq = 140, .freq_end = 90, .vol = 0.14 },
} ++ engine_audio_segment.tremolo(rattle(0.08, 0.06, 0.01), 30, 0.8));

// a blow a guard turns: the head glancing off iron, a bright ring that dies quick
pub const wellchain_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 8500, .vol = 0.14, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.11,
        .freq = 1900,
        .freq_end = 1750,
        .vol = 0.09,
        .detune = 22,
    },
};

// the blade levels' layers (fight/weapon/wellchain.zig sounds.levels)
// 2 the grapnel: its tines jingle as the head comes round
pub const chain_tines_jingle: []const engine_audio_synth.Segment = &.{
    part.ting(2794, 0.29),
    engine_audio_segment.rest(0.04),
    part.ting(2349, 0.232),
};
// the tines bite one after another
pub const chain_tines_bite: []const engine_audio_synth.Segment = &.{
    part.ting(2637, 0.22),
    engine_audio_segment.rest(0.012),
    part.ting(2217, 0.18),
    engine_audio_segment.rest(0.014),
    part.ting(1865, 0.15),
};
// 3 the crane magnet: its coil hums up as it swings
pub const chain_magnet_hum: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .dur = 0.08,
        .freq = 140,
        .vol = 0.02,
        .vol_end = 0.14,
        .detune = 12,
        .soft = 0.35,
        .attack = 0.02,
    },
    .{ .wave = .pulse, .dur = 0.18, .freq = 140, .vol = 0.14, .detune = 12, .soft = 0.35 },
};
// the magnet slams onto the plate and holds: a hard clunk, the hum held a moment
pub const chain_magnet_clunk: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 3500, .vol = 0.24, .attack = 0.001 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.04,
        .freq = 260,
        .freq_end = 200,
        .vol = 0.208,
        .soft = 0.6,
    },
    .{
        .wave = .pulse,
        .dur = 0.16,
        .freq = 140,
        .vol = 0.128,
        .detune = 12,
        .soft = 0.35,
        .vibrato_hz = 8,
        .vibrato = 0.02,
    },
};
