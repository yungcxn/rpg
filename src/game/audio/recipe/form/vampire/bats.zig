//! the vampire's Batcall: wings in every size, fangs small as pins, the night torn open

const audio_synth = @import("engine:audio/synth.zig");
const segment = @import("engine:audio/segment.zig");

const Segment = audio_synth.Segment;

/// leather wings beating: air pushed through a throat opening from `mouth[0]` to `mouth[1]` hz,
/// each beat a swift push and a slower fall, uneven as live wings are, its loudness along `swell`
/// (from, peak at a share, to)
const Wings = struct {
    beats: usize,
    beat: f32 = 0.04,
    mouth: [2]f32,
    swell: [3]f32,
    peak: f32 = 0.3,
    soft: f32 = 0.5,
    q: f32 = 2.5,
};

fn wings(comptime how: Wings) [how.beats * 2]Segment {
    const uneven = [_]f32{ 1, 0.72, 0.9, 0.6, 1, 0.8, 0.66, 0.94, 0.7, 1, 0.62 };
    var out: [how.beats * 2]Segment = undefined;
    var last: f32 = 0;
    for (0..how.beats) |k| {
        const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(how.beats));
        const loud = if (share < how.peak)
            how.swell[0] + (how.swell[1] - how.swell[0]) * share / how.peak
        else
            how.swell[1] + (how.swell[2] - how.swell[1]) * (share - how.peak) / (1 - how.peak);
        const top = loud * uneven[k % uneven.len];
        const hz = how.mouth[0] + (how.mouth[1] - how.mouth[0]) * share;
        const air: Segment = .{
            .wave = .noise,
            .dur = how.beat * 0.35,
            .freq = 5200,
            .vol = last,
            .vol_end = top,
            .soft = how.soft,
            .attack = if (k == 0) 0.004 else 0,
            .formants = .{ hz * 1.15, hz * 2.6 },
            .formant_q = how.q,
        };
        var fall = air;
        fall.dur = how.beat * 0.65;
        fall.vol = top;
        fall.vol_end = if (k + 1 == how.beats) 0 else top * 0.25;
        fall.attack = 0;
        fall.formants = .{ hz * 0.85, hz * 2.1 };
        out[k * 2] = air;
        out[k * 2 + 1] = fall;
        last = fall.vol_end;
    }
    return out;
}

fn thump(hz: f32, vol: f32, dur: f32) Segment {
    return .{ .wave = .triangle, .dur = dur, .freq = hz, .freq_end = hz * 0.45, .vol = vol };
}

// a few bats breaking in from the edge; a crowd let go, off and up
pub const vamp_bats_in: []const Segment = &wings(.{
    .beats = 4,
    .beat = 0.036,
    .mouth = .{ 700, 1100 },
    .swell = .{ 0.05, 0.2, 0.1 },
    .peak = 0.7,
});
pub const vamp_bats_off: []const Segment = &wings(.{
    .beats = 9,
    .beat = 0.038,
    .mouth = .{ 620, 1500 },
    .swell = .{ 0.131, 0.164, 0.0131 },
    .peak = 0.15,
});

// the flick, a call: three falling clicks of sonar and the answer off the wall
pub const vamp_flick: []const Segment = &.{
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.02, .freq = 2600, .freq_end = 1100, .vol = 0.211 },
    segment.rest(0.016),
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.018, .freq = 2300, .freq_end = 1000, .vol = 0.19 },
    segment.rest(0.014),
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.018, .freq = 2050, .freq_end = 900, .vol = 0.169 },
    segment.rest(0.05),
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.03, .freq = 1900, .freq_end = 820, .vol = 0.0634 },
};
// two fangs through a shell: a pin prick, a wet tick; a drop swallowed as it comes home
pub const vamp_nip: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.008, .freq = 8200, .vol = 0.174, .vol_end = 0.0581 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.014, .freq = 1500, .freq_end = 820, .vol = 0.0929 },
    .{ .wave = .noise, .dur = 0.05, .freq = 1500, .freq_end = 600, .vol = 0.151, .soft = 0.45 },
};
pub const vamp_sip: []const Segment = &.{
    .{ .wave = .triangle, .dur = 0.028, .freq = 300, .freq_end = 520, .vol = 0.193 },
    .{ .wave = .triangle, .dur = 0.045, .freq = 250, .freq_end = 150, .vol = 0.173 },
};

// the cloud gathering: wings landing on cloth, thicker and nearer; a stage whole: the coat
// drawn shut on them, a low knock under a bright one
pub const vamp_gather: []const Segment = &wings(.{
    .beats = 13,
    .beat = 0.042,
    .mouth = .{ 520, 860 },
    .swell = .{ 0.037, 0.148, 0.0555 },
    .peak = 0.75,
});
pub const vamp_gather_ready: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.02, .freq = 1500, .vol = 0.124, .vol_end = 0.0622, .soft = 0.45 },
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 392,
        .vol = 0.124,
        .vol_end = 0.0996,
        .detune = 702,
    },
    .{ .wave = .triangle, .dur = 0.13, .freq = 523, .vol = 0.149, .detune = 702 },
};

// the cloud let go: the coat thrown open with a gust, a wall of wings tearing past and away
pub const vamp_cloud: []const Segment = &([_]Segment{
    .{ .wave = .noise, .dur = 0.014, .freq = 4200, .vol = 0.061, .vol_end = 0.0508, .soft = 0.7 },
    .{
        .wave = .noise,
        .dur = 0.06,
        .freq = 1100,
        .freq_end = 1600,
        .vol = 0.0508,
        .vol_end = 0.0203,
        .soft = 0.3,
        .attack = 0.002,
    },
} ++ wings(.{
    .beats = 17,
    .beat = 0.033,
    .mouth = .{ 1050, 480 },
    .swell = .{ 0.178, 0.241, 0.0127 },
    .peak = 0.2,
    .q = 1.8,
}));
pub const vamp_cloud_bite: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.01, .freq = 7600, .vol = 0.17, .vol_end = 0.08 },
    .{ .wave = .noise, .dur = 0.012, .freq = 5600, .vol = 0.15, .vol_end = 0.06 },
    .{ .wave = .pulse, .duty = 0.125, .dur = 0.02, .freq = 1150, .freq_end = 560, .vol = 0.1 },
    .{ .wave = .noise, .dur = 0.08, .freq = 1400, .freq_end = 480, .vol = 0.15, .soft = 0.45 },
};
// home in the coat: wings folding shut, a warm fifth as their blood is his
pub const vamp_cloud_home: []const Segment = &(wings(.{
    .beats = 5,
    .beat = 0.036,
    .mouth = .{ 1000, 560 },
    .swell = .{ 0.159, 0.198, 0.0661 },
}) ++ [_]Segment{
    .{
        .wave = .triangle,
        .dur = 0.07,
        .freq = 262,
        .vol = 0.0661,
        .vol_end = 0.0529,
        .detune = 702,
    },
    .{ .wave = .triangle, .dur = 0.2, .freq = 330, .vol = 0.0727, .detune = 702 },
});

// the ward: a wing beat for every third bat, rising with their number; a bat darting out; a body
// thrown back out of the ring; a shot bitten out of the air
pub const vamp_ward_wing: []const Segment = &wings(.{
    .beats = 3,
    .beat = 0.044,
    .mouth = .{ 560, 720 },
    .swell = .{ 0.0957, 0.178, 0.0547 },
    .peak = 0.4,
});
pub const vamp_ward_dart: []const Segment = &.{
    .{
        .wave = .noise,
        .dur = 0.075,
        .freq = 1000,
        .freq_end = 3000,
        .vol = 0.0222,
        .vol_end = 0.089,
        .soft = 0.5,
    },
    .{ .wave = .noise, .dur = 0.02, .freq = 3000, .vol = 0.089, .soft = 0.5, .attack = 0 },
};
pub const vamp_ward_fling: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 3600, .vol = 0.18, .vol_end = 0.12, .soft = 0.6 },
    thump(170, 0.24, 0.09),
    .{ .wave = .noise, .dur = 0.09, .freq = 700, .freq_end = 1500, .vol = 0.1, .soft = 0.45 },
};
pub const vamp_ward_catch: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 6800, .vol = 0.2, .vol_end = 0.1 },
    .{ .wave = .pulse, .duty = 0.25, .dur = 0.05, .freq = 740, .freq_end = 260, .vol = 0.1 },
    .{ .wave = .noise, .dur = 0.12, .freq = 4200, .freq_end = 1600, .vol = 0.1, .soft = 0.4 },
};
// thirty bats: the ring locks with a cold ring of glass over a low swell
pub const vamp_ward_full: []const Segment = &([_]Segment{
    .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 98,
        .freq_end = 147,
        .vol = 0.164,
        .vol_end = 0.328,
        .detune = 300,
    },
} ++ segment.ring(.{
    .wave = .triangle,
    .dur = 0.5,
    .freq = 988,
    .vol = 0.279,
    .detune = 702,
    .attack = 0.002,
}, 0, 0));

// the rush: the night ripped along his way like cloth: a long tear racing up, its threads snapping
pub const vamp_rush: []const Segment = &(segment.tremolo(.{
    .wave = .noise,
    .dur = 0.36,
    .freq = 1100,
    .freq_end = 4200,
    .vol = 0.084,
    .vol_end = 0.182,
    .soft = 0.45,
    .attack = 0.01,
}, 36, 0.55) ++ [_]Segment{
    .{ .wave = .noise, .dur = 0.012, .freq = 6800, .vol = 0.182, .vol_end = 0.07 },
    thump(190, 0.14, 0.07),
    .{ .wave = .noise, .dur = 0.08, .freq = 2200, .freq_end = 900, .vol = 0.056, .soft = 0.45 },
});
pub const vamp_rush_tear: []const Segment = &.{
    .{ .wave = .noise, .dur = 0.012, .freq = 7200, .vol = 0.207, .vol_end = 0.121 },
    thump(230, 0.224, 0.06),
    .{
        .wave = .noise,
        .dur = 0.14,
        .freq = 2000,
        .freq_end = 520,
        .vol = 0.164,
        .soft = 0.42,
        .vibrato_hz = 34,
        .vibrato = 0.3,
    },
};
// himself again: the wings wind down into the coat, the cloth falls shut
pub const vamp_rush_whole: []const Segment = &(wings(.{
    .beats = 6,
    .beat = 0.03,
    .mouth = .{ 1300, 560 },
    .swell = .{ 0.114, 0.239, 0.114 },
    .peak = 0.6,
}) ++ [_]Segment{
    .{ .wave = .noise, .dur = 0.016, .freq = 2600, .vol = 0.0796, .vol_end = 0.0455, .soft = 0.6 },
    thump(120, 0.102, 0.1),
});
