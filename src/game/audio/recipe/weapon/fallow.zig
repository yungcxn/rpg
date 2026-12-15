//! chip recipes of Fallow, the scythe of a field left to rest: dry stalks, old iron, poison

const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segment = @import("engine:audio/segment.zig");

// the low wide reap: a long dry hiss through stalks, low and grassy, the iron ticks at its end
pub const fallow_reap: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.09,
        .freq = 700,
        .freq_end = 2600,
        .vol = 0.04,
        .vol_end = 0.18,
        .soft = 0.3,
    },
    .{ .wave = .noise, .dur = 0.2, .freq = 2600, .freq_end = 600, .vol = 0.18, .soft = 0.28 },
    iron_tick(0.05),
};

// the backhand reap: the same stalks the other way, shorter and higher
pub const fallow_back: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 1200,
        .freq_end = 4200,
        .vol = 0.04,
        .vol_end = 0.16,
        .soft = 0.35,
    },
    .{ .wave = .noise, .dur = 0.13, .freq = 4200, .freq_end = 1000, .vol = 0.16, .soft = 0.32 },
    iron_tick(0.04),
};

// the hook: a whip of the tip, then it catches and pulls (a dropping tug)
pub const fallow_hook: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 3000,
        .freq_end = 9000,
        .vol = 0.05,
        .vol_end = 0.15,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.03, .freq = 9000, .freq_end = 5000, .vol = 0.15, .soft = 0.5 },
    .{ .wave = .triangle, .dur = 0.12, .freq = 260, .freq_end = 140, .vol = 0.2, .detune = 25 },
};

// the reaping dash: the body rushes, the blade trails low and scrapes the ground
pub const fallow_dash: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 150, .freq_end = 90, .vol = 0.2, .detune = 20 },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 800,
        .freq_end = 3200,
        .vol = 0.06,
        .vol_end = 0.2,
        .soft = 0.35,
    },
    .{
        .wave = .noise,
        .dur = 0.16,
        .freq = 3200,
        .freq_end = 1400,
        .vol = 0.2,
        .vol_end = 0.1,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 1400, .freq_end = 500, .vol = 0.1, .soft = 0.3 },
};

// old iron biting a mob: a dull crack, a wet give, the poison in the cut
pub const fallow_hit: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.02,
        .freq = 5000,
        .freq_end = 2000,
        .vol = 0.22,
        .vol_end = 0.13,
        .soft = 0.5,
    },
    .{
        .wave = .triangle,
        .dur = 0.08,
        .freq = 150,
        .freq_end = 75,
        .vol = 0.3,
        .detune = 30,
        .attack = 0.008,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 1900, .freq_end = 600, .vol = 0.12, .soft = 0.35 },
};

// a blow a guard turns: dull pitted iron, lower and shorter than steel's clink
pub const fallow_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.015, .freq = 7000, .vol = 0.14, .soft = 0.55 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.12,
        .freq = 1250,
        .freq_end = 1150,
        .vol = 0.1,
        .detune = 25,
    },
};

// the poison takes: a short hush, then a wet bubbling sinking low (plays under the hit)
pub const poison_hiss: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.06, .freq = 2000, .vol = 0, .soft = 0.3 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.2,
        .freq = 420,
        .freq_end = 260,
        .vol = 0.07,
        .vol_end = 0.03,
        .vibrato_hz = 18,
        .vibrato = 0.06,
        .detune = 15,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 1800, .freq_end = 700, .vol = 0.04, .soft = 0.25 },
};

// the poison drains a hp: one thick drop falling
pub const sap_drip: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.07, .freq = 900, .freq_end = 420, .vol = 0.12 },
    .{ .wave = .noise, .dur = 0.04, .freq = 1500, .freq_end = 600, .vol = 0.03, .soft = 0.25 },
};

// the iron at a reap's end: a thin dry tick, quieter than steel's ring
fn iron_tick(comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.06,
        .freq = 1500,
        .freq_end = 1400,
        .vol = vol,
        .detune = 10,
    };
}

// the blade levels' layers (fight/weapon/fallow.zig sounds.levels)
// 2 sap in a vein: drops flung off the blade at the swing's end, each rising as it bursts
pub const fallow_sap_fling: []const engine_audio_synth.Segment = &.{
    engine_audio_segment.rest(0.05),
    drop(0.4),
    engine_audio_segment.rest(0.025),
    drop(0.32),
    engine_audio_segment.rest(0.03),
    drop(0.24),
};
// the cut squirts: sap spurting out of the plate in pulses
pub const fallow_squirt: []const engine_audio_synth.Segment =
    &engine_audio_segment.tremolo(.{
        .wave = .noise,
        .dur = 0.12,
        .freq = 7000,
        .freq_end = 2500,
        .vol = 0.24,
        .vol_end = 0.02,
        .soft = 0.45,
    }, 30, 0.7);
// 3 green glass: the glass blade sings, its sap flung after
pub const fallow_glass_sing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.06,
        .freq = 1568,
        .freq_end = 1760,
        .vol = 0.046,
        .vol_end = 0.276,
        .detune = 1758,
    },
    .{
        .wave = .triangle,
        .dur = 0.14,
        .freq = 1760,
        .freq_end = 1700,
        .vol = 0.276,
        .detune = 1758,
    },
    drop(0.322),
    engine_audio_segment.rest(0.03),
    .{ .wave = .triangle, .dur = 0.018, .freq = 1100, .freq_end = 1800, .vol = 0.23 },
};
// the glass edge cracks on the plate and rings, the sap gushing after
pub const fallow_glass_crack: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.004, .freq = 11000, .vol = 0.24, .attack = 0.001 },
    .{
        .wave = .triangle,
        .dur = 0.12,
        .freq = 2349,
        .vol = 0.2,
        .vol_end = 0.05,
        .detune = 1758,
        .attack = 0.001,
    },
} ++ engine_audio_segment.tremolo(.{
    .wave = .noise,
    .dur = 0.12,
    .freq = 5000,
    .freq_end = 1800,
    .vol = 0.2,
    .vol_end = 0.02,
    .soft = 0.45,
}, 30, 0.7));

// a sap drop flung off, rising as it bursts
fn drop(comptime vol: f32) engine_audio_synth.Segment {
    return .{
        .wave = .triangle,
        .dur = 0.03,
        .freq = 900,
        .freq_end = 1500,
        .vol = vol,
    };
}
