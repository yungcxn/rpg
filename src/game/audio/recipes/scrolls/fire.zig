//! chip recipes of Back To Ashes, the fire scroll: twin fireballs, the catch, the bomb, the circle

// the user 2026-12-09: "the sounds can be way more exaggerated": deep thumps under the roars,
// long tails, crackle that keeps going
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_audio_segments = @import("engine:audio/segments.zig");

// two fireballs leave the hands: a whumph, a ripping rush of flame, a crackle trailing
pub const fire_ball_throw: []const engine_audio_synth.Segment = &.{
    .{ .wave = .triangle, .dur = 0.04, .freq = 160, .freq_end = 80, .vol = 0.36, .vol_end = 0.3 },
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 1200,
        .freq_end = 4200,
        .vol = 0.3,
        .vol_end = 0.2,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.1, .freq = 3800, .freq_end = 1600, .vol = 0.2, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.008, .freq = 7000, .vol = 0.1, .vol_end = 0.1, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1400, .freq_end = 800, .vol = 0.07, .vol_end = 0.01 },
};

// a fireball bursts on a shell: a hard pop, a roaring flare, sizzling out
pub const fire_ball_hit: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.006, .freq = 9000, .vol = 0.42, .vol_end = 0.38, .attack = 0.0008 },
    .{ .wave = .triangle, .dur = 0.07, .freq = 120, .freq_end = 60, .vol = 0.38, .vol_end = 0.2 },
    .{
        .wave = .noise,
        .dur = 0.18,
        .freq = 2400,
        .freq_end = 700,
        .vol = 0.2,
        .vol_end = 0.05,
        .soft = 0.55,
    },
    .{ .wave = .noise, .dur = 0.12, .freq = 6000, .freq_end = 3000, .vol = 0.05, .vol_end = 0.01 },
};

// flames take hold of a shell: a big rising whoosh that bursts into a roar
pub const ignite: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.09, .freq = 700, .freq_end = 3600, .vol = 0.05, .vol_end = 0.3 },
    .{
        .wave = .noise,
        .dur = 0.2,
        .freq = 3000,
        .freq_end = 900,
        .vol = 0.3,
        .vol_end = 0.04,
        .soft = 0.5,
    },
};

// the bomb leaves the hands: a heavy heave, a deep fluttering roar going away
pub const inferno_throw: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.06, .freq = 110, .freq_end = 70, .vol = 0.1, .vol_end = 0.38 },
} ++ engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.24,
    .freq = 600,
    .freq_end = 1800,
    .vol = 0.3,
    .vol_end = 0.16,
    .soft = 0.6,
}, 18, 0.4) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.16, .freq = 1600, .freq_end = 700, .vol = 0.16, .vol_end = 0.02 },
});

// the bomb comes down: a crack, a huge boom falling into the ground, a long roar of fire,
// embers ticking down after
pub const inferno_blast: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.008,
        .freq = 12000,
        .vol = 0.45,
        .vol_end = 0.42,
        .attack = 0.0008,
    },
    .{ .wave = .triangle, .dur = 0.3, .freq = 95, .freq_end = 32, .vol = 0.45, .vol_end = 0.26 },
} ++ engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.42,
    .freq = 1700,
    .freq_end = 380,
    .vol = 0.3,
    .vol_end = 0.1,
    .soft = 0.65,
}, 11, 0.3) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.008, .freq = 7000, .vol = 0.12, .vol_end = 0.12, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.09, .freq = 900, .vol = 0.1, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.008, .freq = 6200, .vol = 0.09, .vol_end = 0.09, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.12, .freq = 800, .vol = 0.08, .vol_end = 0.06 },
    .{ .wave = .noise, .dur = 0.008, .freq = 5400, .vol = 0.06, .vol_end = 0.06, .soft = 0.3 },
    .{ .wave = .noise, .dur = 0.12, .freq = 700, .freq_end = 400, .vol = 0.05, .vol_end = 0 },
});

// the charge is full: a crackle surging up to a bright roaring snap
pub const inferno_ready: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.12, .freq = 900, .freq_end = 5200, .vol = 0.04, .vol_end = 0.26 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.08,
        .freq = 660,
        .freq_end = 1320,
        .vol = 0.22,
        .vol_end = 0.06,
        .detune = 702,
    },
};

// the fire circle lit: a whoosh spinning up round the player
pub const circle_on: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.08, .freq = 600, .freq_end = 2400, .vol = 0.04, .vol_end = 0.26 },
} ++ engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.26,
    .freq = 2400,
    .freq_end = 1400,
    .vol = 0.26,
    .vol_end = 0.08,
    .soft = 0.5,
}, 9, 0.4));

// the fire circle put out: a whoosh falling and a hiss
pub const circle_off: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.3, .freq = 2400, .freq_end = 400, .vol = 0.24, .vol_end = 0 },
};

// the circle burning on: a low roar swelling as the flames pass
pub const circle_burn: []const engine_audio_synth.Segment = &(engine_audio_segments.tremolo(.{
    .wave = .noise,
    .dur = 0.14,
    .freq = 700,
    .freq_end = 1100,
    .vol = 0.03,
    .vol_end = 0.1,
}, 9, 0.4) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.18, .freq = 1100, .freq_end = 700, .vol = 0.1, .vol_end = 0.02 },
});
