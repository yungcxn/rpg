//! chip recipes of Shears: short steel swishes, blades closing on each other, a sheep shear's snap

const engine_audio_synth = @import("engine:audio/synth.zig");
const part = @import("../part.zig");

// a short bright swish, the blade's thin edge through the air
fn swish(
    comptime dur: f32,
    comptime from: f32,
    comptime to: f32,
    comptime vol: f32,
) engine_audio_synth.Segment {
    return .{
        .wave = .noise,
        .dur = dur,
        .freq = from,
        .freq_end = to,
        .vol = vol,
        .vol_end = 0.02,
        .soft = 0.55,
    };
}

// two steel edges meeting: a hard tick and a short ring
fn snick(comptime pitch: f32, comptime vol: f32) [2]engine_audio_synth.Segment {
    return .{
        .{ .wave = .noise, .dur = 0.008, .freq = 9000, .vol = vol, .soft = 0.7 },
        .{
            .wave = .pulse,
            .duty = 0.125,
            .dur = 0.05,
            .freq = pitch,
            .freq_end = pitch * 0.94,
            .vol = vol * 0.4,
            .vol_end = 0.01,
            .detune = 18,
        },
    };
}

// the first blade's quick swish
pub const shears_snip: []const engine_audio_synth.Segment = &.{swish(0.07, 5200, 2600, 0.18)};

// the off hand's blade after it, a step higher
pub const shears_snip_off: []const engine_audio_synth.Segment = &.{swish(0.06, 6200, 3100, 0.16)};

// the snap finisher: both blades swept in and closed on each other, a crisp scissor snap
pub const shears_snap: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 2500,
        .freq_end = 6500,
        .vol = 0.04,
        .vol_end = 0.15,
        .soft = 0.5,
    },
} ++ snick(2400, 0.2) ++ [_]engine_audio_synth.Segment{swish(0.04, 4000, 2000, 0.05)});

// the scissor shear: the blades spread with a scrape of steel on steel, then slam shut
pub const shears_shear: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.1,
        .freq = 1400,
        .freq_end = 1900,
        .vol = 0.03,
        .vol_end = 0.08,
        .vibrato_hz = 40,
        .vibrato = 0.03,
    },
    .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 2000,
        .freq_end = 7000,
        .vol = 0.05,
        .vol_end = 0.18,
        .soft = 0.45,
    },
} ++ snick(1700, 0.26) ++ [_]engine_audio_synth.Segment{
    .{ .wave = .triangle, .dur = 0.05, .freq = 220, .freq_end = 150, .vol = 0.12 },
});

// the run through: a rush of air rising past, the blades hissing low along it
pub const shears_run: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.1,
        .freq = 900,
        .freq_end = 3600,
        .vol = 0.05,
        .vol_end = 0.2,
        .soft = 0.35,
    },
    .{
        .wave = .noise,
        .dur = 0.12,
        .freq = 6500,
        .freq_end = 3000,
        .vol = 0.16,
        .vol_end = 0.01,
        .soft = 0.6,
    },
};

// a blade into a mob: a thin slice and a small tink of steel on plate
pub const shears_hit: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.03, .freq = 7000, .freq_end = 3000, .vol = 0.2, .soft = 0.55 },
} ++ snick(2900, 0.14));

// a cut into a mob's back, twice as deep: the slice bites low, then the steel rings
pub const shears_back: []const engine_audio_synth.Segment = &([_]engine_audio_synth.Segment{
    .{ .wave = .noise, .dur = 0.025, .freq = 6000, .freq_end = 1800, .vol = 0.24, .soft = 0.45 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.05,
        .freq = 330,
        .freq_end = 200,
        .vol = 0.2,
        .detune = 30,
        .attack = 0.002,
    },
} ++ snick(3300, 0.16));

// the snap grips: the blades clamp on plate, a grinding creak held a moment
pub const shears_grip: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 5000, .vol = 0.18, .soft = 0.5 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.16,
        .freq = 180,
        .freq_end = 140,
        .vol = 0.1,
        .vol_end = 0.02,
        .vibrato_hz = 26,
        .vibrato = 0.12,
        .detune = 20,
    },
};

// a blow a guard turns: a thin blade skating off plate
pub const shears_clink: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 9500, .vol = 0.12, .soft = 0.7 },
    .{
        .wave = .pulse,
        .duty = 0.125,
        .dur = 0.09,
        .freq = 3100,
        .freq_end = 2800,
        .vol = 0.07,
        .detune = 16,
    },
};

// Snap shut: the mob's lamp goes out, a power down falling away under a short buzz
pub const shears_stun: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 6000, .vol = 0.14, .soft = 0.6 },
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.22,
        .freq = 880,
        .freq_end = 110,
        .vol = 0.16,
        .vol_end = 0.02,
        .vibrato_hz = 18,
        .vibrato = 0.06,
        .detune = 20,
    },
};

// the blade levels' layers (fight/weapon/shears.zig sounds.levels)
// 2 the needle: its thin point zings through the air
pub const shears_needle_zing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .triangle,
        .dur = 0.04,
        .freq = 5274,
        .freq_end = 6272,
        .vol = 0.041,
        .vol_end = 0.138,
    },
    .{ .wave = .triangle, .dur = 0.05, .freq = 6272, .freq_end = 5900, .vol = 0.138 },
};
// the needle pricks the plate: a pinpoint tick and a tiny high bell
pub const shears_needle_prick: []const engine_audio_synth.Segment = &.{
    .{ .wave = .noise, .dur = 0.003, .freq = 12000, .vol = 0.16, .attack = 0.0008 },
    .{
        .wave = .triangle,
        .dur = 0.09,
        .freq = 4186,
        .freq_end = 4150,
        .vol = 0.144,
        .detune = 1758,
        .attack = 0.001,
    },
};
// 3 the spring shear: the coil sproings as the blades fly open
pub const shears_spring_sproing: []const engine_audio_synth.Segment = &.{
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.11,
        .freq = 440,
        .freq_end = 700,
        .vol = 0.168,
        .vol_end = 0.028,
        .vibrato_hz = 16,
        .vibrato = 0.04,
        .detune = 8,
        .soft = 0.7,
    },
};
// the spring snaps the blades shut on the plate: a clack, the coil ringing after
pub const shears_spring_snap: []const engine_audio_synth.Segment = &.{
    part.relay(2600, 0.173)[0],
    part.relay(2600, 0.173)[1],
    .{
        .wave = .pulse,
        .duty = 0.25,
        .dur = 0.14,
        .freq = 900,
        .freq_end = 620,
        .vol = 0.115,
        .vibrato_hz = 20,
        .vibrato = 0.04,
        .detune = 8,
        .soft = 0.7,
    },
};
