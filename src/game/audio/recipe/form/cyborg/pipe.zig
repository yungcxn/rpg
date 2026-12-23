//! the cyborg's pipe: its sounds, each pub []const Segment here is an id (audio/recipe.zig)

const std = @import("std");
const segment = @import("engine:audio/segment.zig");
const Segment = @import("engine:audio/synth.zig").Segment;

/// air drawn in past the pipe: the tube takes on its own note, louder to the end
pub const cyborg_pipe_breath_1: []const Segment = &.{.{
    .wave = .noise,
    .dur = 0.22,
    .freq = 14000,
    .vol = 0.06,
    .vol_end = 0.7,
    .formants = .{ 410, 1240 },
    .formant_q = 5,
    .chest = 0.04,
    .soft = 0.7,
    .attack = 0.03,
}};

/// his breath in the bubble: a jug's note that sinks as it grows
pub const cyborg_pipe_blow_1: []const Segment = &.{.{
    .wave = .pulse,
    .duty = 0.35,
    .dur = 0.5,
    .freq = 98,
    .freq_end = 65,
    .vol = 0.4,
    .vol_end = 0.1,
    .detune = 22,
    .breath = 0.12,
    .formants = .{ 300, 720 },
    .formant_q = 3,
    .chest = 0.2,
    .soft = 0.4,
    .attack = 0.03,
}};
/// the hot ribbon turns
pub const cyborg_pipe_whirl_1: []const Segment = &.{.{
    .wave = .pulse,
    .duty = 0.4,
    .dur = 0.47,
    .freq = 98,
    .freq_end = 147,
    .vol = 0.14,
    .vol_end = 0.28,
    .detune = 18,
    .breath = 0.3,
    .formants = .{ 360, 880 },
    .formant_q = 2.4,
    .chest = 0.3,
    .soft = 0.42,
    .attack = 0.05,
}};
pub const cyborg_pipe_lash_1: []const Segment = soft(lashes[0], 0.42);
pub const cyborg_pipe_lash_2: []const Segment = soft(lashes[1], 0.42);
pub const cyborg_pipe_lash_3: []const Segment = soft(lashes[2], 0.42);
pub const cyborg_pipe_slap_1: []const Segment = soft(slaps[0], 0.62);
pub const cyborg_pipe_slap_2: []const Segment = soft(slaps[1], 0.62);
pub const cyborg_pipe_slap_3: []const Segment = soft(slaps[2], 0.62);
pub const cyborg_pipe_hiss_1: []const Segment = soft(hisses[0], 0.34);
pub const cyborg_pipe_hiss_2: []const Segment = soft(hisses[1], 0.34);
pub const cyborg_pipe_hiss_3: []const Segment = soft(hisses[2], 0.34);
pub const cyborg_pipe_sets_1: []const Segment = soft(setting, 0.4);
pub const cyborg_pipe_crack_1: []const Segment = soft(cracks[0], 0.6);
pub const cyborg_pipe_crack_2: []const Segment = soft(cracks[1], 0.6);
pub const cyborg_pipe_crack_3: []const Segment = soft(cracks[2], 0.6);
pub const cyborg_pipe_crash_1: []const Segment = soft(crashes[0], 0.8);
pub const cyborg_pipe_crash_2: []const Segment = soft(crashes[1], 0.8);
pub const cyborg_pipe_crash_3: []const Segment = soft(crashes[2], 0.8);
pub const cyborg_pipe_bell_1: []const Segment = soft(bells[0], 0.5);
pub const cyborg_pipe_bell_2: []const Segment = soft(bells[1], 0.5);
pub const cyborg_pipe_bell_3: []const Segment = soft(bells[2], 0.5);
pub const cyborg_pipe_rain_1: []const Segment = soft(rains[0], 0.4);
pub const cyborg_pipe_rain_2: []const Segment = soft(rains[1], 0.4);
pub const cyborg_pipe_rain_3: []const Segment = soft(rains[2], 0.4);
pub const cyborg_pipe_pop_1: []const Segment = soft(pops[0], 0.8);
pub const cyborg_pipe_pop_2: []const Segment = soft(pops[1], 0.8);
pub const cyborg_pipe_pop_3: []const Segment = soft(pops[2], 0.8);
pub const cyborg_pipe_swing_1: []const Segment = soft(pipe_whoosh, 0.4);
pub const cyborg_pipe_clack_1: []const Segment = soft(clacks[0], 0.6);
pub const cyborg_pipe_clack_2: []const Segment = soft(clacks[1], 0.6);
pub const cyborg_pipe_clack_3: []const Segment = soft(clacks[2], 0.6);
pub const cyborg_pipe_gulp_1: []const Segment = soft(gulp, 0.62);
pub const cyborg_pipe_home_1: []const Segment = soft(home, 0.3);

const octave = 1200;

const fifth = 702;

fn lash(comptime level: usize) []const Segment {
    const thick: Segment = .{
        .wave = .pulse,
        .duty = 0.4,
        .dur = 0.045,
        .freq = 95,
        .freq_end = 150,
        .vol = 0.15,
        .vol_end = 0.7,
        .detune = ([3]f32{ 18, fifth, -octave + 12 })[level - 1],
        .breath = 0.45,
        .formants = .{ 330, 820 },
        .formant_q = 2.4,
        .chest = 0.25,
        .soft = 0.5,
        .attack = 0.012,
    };
    return &.{
        thick,
        segment.with(thick, .{
            .freq = 150,
            .freq_end = 270,
            .vol = 0.7,
            .vol_end = 1,
            .formants = .{ 480, 1250 },
        }),
        segment.with(thick, .{
            .dur = 0.09,
            .freq = 270,
            .freq_end = 110,
            .vol = 1,
            .vol_end = 0,
            .formants = .{ 560, 1500 },
        }),
    };
}

fn levels(comptime make: fn (comptime usize) []const Segment) [3][]const Segment {
    @setEvalBranchQuota(1_000_000);
    return .{ make(1), make(2), make(3) };
}

const lashes = levels(lash);

fn scrape(
    comptime low_hz: f32,
    comptime high_hz: f32,
    comptime dur: f32,
    comptime vol: f32,
) [2]Segment {
    const rough: Segment = .{
        .wave = .noise,
        .dur = dur * 0.4,
        .freq = 15000,
        .vol = vol,
        .vol_end = vol * 0.7,
        .formants = .{ low_hz, high_hz },
        .formant_q = 1.8,
        .chest = 0.12,
        .soft = 0.9,
        .attack = 0.0008,
    };
    return .{ rough, segment.with(rough, .{ .dur = dur * 0.6, .vol = vol * 0.7, .vol_end = 0 }) };
}

fn joined(comptime runs: anytype) []const Segment {
    comptime var out: []const Segment = &.{};
    inline for (runs) |run| out = out ++ @as([]const Segment, &run);
    return out;
}

fn slap(comptime up: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    const drop: Segment = .{
        .wave = .triangle,
        .dur = 0.045,
        .freq = 330 * up,
        .freq_end = 165 * up,
        .vol = 1,
        .vol_end = 0.8,
        .breath = 0.12,
        .soft = 0.5,
        .attack = 0.001,
    };
    return joined(.{
        scrape(420 * up, 1150 * up, 0.022, 1),
        [_]Segment{
            drop,
            // it sags, and pulls itself together again
            segment.with(drop, .{
                .dur = 0.05,
                .freq = 165 * up,
                .freq_end = 208 * up,
                .vol = 0.8,
                .vol_end = 0.5,
                .attack = 0,
            }),
            segment.with(drop, .{
                .dur = 0.11,
                .freq = 208 * up,
                .freq_end = 156 * up,
                .vol = 0.5,
                .vol_end = 0,
                .attack = 0,
            }),
        },
    });
}

const slaps = [3][]const Segment{ slap(1), slap(1.1), slap(0.92) };

fn hiss(comptime level: usize) []const Segment {
    return &segment.tremolo(.{
        .wave = .noise,
        .dur = 0.16 + 0.05 * @as(f32, @floatFromInt(level)),
        .freq = 13000,
        .vol = 0.7,
        .formants = .{ 1500, 3600 },
        .formant_q = 1.6,
        .soft = 0.55,
        .attack = 0.006,
    }, 23, 0.5);
}

const hisses = levels(hiss);

const Metal = struct {
    // two modes of the body; `q` how long they ring: the root is 10 db down after q / hz * 0.37 s
    hz: f32,
    ratio: f32,
    q: f32,
    ring: f32,
    vol: f32 = 1,
    strike: f32 = 0.007,
    // the blow's level under the ring's: lower lets the body sing over it
    blow: f32 = 1,
    // the blow itself: noise in it, and how much is heard past the body
    grit: f32 = 0.3,
    edge: f32 = 0.25,
    soft: f32 = 0.9,
    // the hand on it: how quickly the ring is shut
    choke: f32 = 0.012,
};

fn pane(comptime hz: f32, comptime q: f32, comptime ring: f32) Metal {
    return .{
        .hz = hz,
        .ratio = 2.32,
        .q = q,
        .strike = 0.004,
        .ring = ring,
        .choke = 0.006,
        .grit = 0.45,
        .edge = 0.3,
        .soft = 0.85,
    };
}

fn cents(comptime ratio: f32) f32 {
    return 1200 * std.math.log2(ratio);
}

fn struck(comptime metal: Metal) [3]Segment {
    const blow: Segment = .{
        .wave = .pulse,
        .dur = metal.strike,
        .freq = metal.hz,
        .vol = metal.vol * metal.blow,
        .vol_end = metal.vol * metal.blow,
        .detune = cents(metal.ratio),
        .breath = metal.grit,
        .formants = .{ metal.hz, metal.hz * metal.ratio },
        .formant_q = metal.q,
        .chest = metal.edge,
        .soft = metal.soft,
        .attack = 0.0005,
    };
    const ringing = segment.with(blow, .{
        .dur = metal.ring,
        .vol = metal.vol,
        .vol_end = metal.vol,
        .attack = 0.004,
        .freq = 0,
        .duty = 1,
        .detune = 0,
        .breath = 0,
        .chest = 0,
    });
    return .{ blow, ringing, segment.with(ringing, .{
        .dur = metal.choke,
        .vol_end = 0,
        .attack = 0,
    }) };
}

fn links(
    comptime metal: Metal,
    comptime gaps: []const f32,
    comptime fade: f32,
) [4 * gaps.len]Segment {
    var out: [4 * gaps.len]Segment = undefined;
    var vol = metal.vol;
    for (gaps, 0..) |gap, index| {
        var link = metal;
        // no two links of one length
        link.hz *= ([4]f32{ 1, 1.12, 0.93, 1.06 })[index % 4];
        link.vol = vol;
        link.ring = @min(metal.ring, gap - metal.strike - metal.choke);
        out[4 * index] = segment.rest(@max(gap - link.ring - link.strike - link.choke, 0.0005));
        out[4 * index + 1 ..][0..3].* = struck(link);
        vol *= fade;
    }
    return out;
}

const setting: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    const gaps = [_]f32{ 0.06, 0.05, 0.042, 0.034, 0.028, 0.022, 0.018 };
    const ratios = [_]f32{ 1, 1.26, 0.94, 1.41, 1.19, 1.59, 1.78 };
    var out: []const Segment = &.{};
    for (gaps, ratios, 1..) |gap, ratio, count| {
        var tick = pane(560 * ratio, 14, 0.008);
        tick.vol = 0.35 + 0.08 * @as(f32, count);
        out = out ++ links(tick, &.{gap}, 1);
    }
    break :blk out;
};

fn crack(comptime hz: f32, comptime dur: f32, comptime vol: f32) Segment {
    return .{
        .wave = .pulse,
        .dur = dur,
        .freq = hz,
        .freq_end = hz * 0.6,
        .vol = vol,
        .vol_end = vol * 0.8,
        .breath = 0.65,
        .soft = 0.7,
        .attack = 0.0005,
    };
}

fn cracked(comptime gaps: []const f32, comptime hz: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    comptime var out: []const Segment = &.{crack(300, 0.004, 0.8)};
    inline for (gaps, 0..) |gap, index| {
        const ratio = ([4]f32{ 1, 1.52, 0.8, 1.9 })[index % 4];
        var tick = pane(hz * ratio, 8, 0.003);
        tick.choke = 0.002;
        tick.grit = 0.75;
        tick.vol = if (gap > 0.025) 1 else 0.7;
        out = out ++ links(tick, &.{gap}, 1);
    }
    return out ++ struck(pane(hz * 0.75, 40, 0.05));
}

const cracks = [3][]const Segment{
    cracked(&.{ 0.034, 0.014, 0.012, 0.03, 0.011, 0.01, 0.012, 0.02 }, 620),
    cracked(&.{ 0.02, 0.012, 0.034, 0.012, 0.01, 0.016, 0.011, 0.026 }, 560),
    cracked(&.{ 0.014, 0.012, 0.011, 0.03, 0.012, 0.024, 0.01, 0.016 }, 680),
};

fn crash(comptime up: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    return joined(.{
        [_]Segment{crack(260 * up, 0.006, 1)},
        scrape(1100 * up, 2700 * up, 0.06, 1),
        struck(pane(392 * up, 26, 0.05)),
        scrape(1500 * up, 3500 * up, 0.12, 0.3),
    });
}

const crashes = [3][]const Segment{ crash(1), crash(1.12), crash(0.9) };

fn bell(comptime level: usize) []const Segment {
    return joined(.{
        struck(pane(588, 20, 0.01)),
        segment.ring(.{
            .wave = .triangle,
            .dur = 0.42 + 0.12 * @as(f32, @floatFromInt(level)),
            .freq = ([3]f32{ 440, 440, 349 })[level - 1],
            .vol = 1,
            .detune = ([3]f32{ cents(2.32), fifth, cents(1.6) })[level - 1],
            .soft = 0.6,
            .attack = 0.002,
        }, ([3]f32{ 0, 5, 9 })[level - 1], 0.35),
    });
}

const bells = levels(bell);

fn rain(comptime gaps: []const f32, comptime hz: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    comptime var out: []const Segment = &.{};
    inline for (gaps, 0..) |gap, index| {
        const ratio = ([5]f32{ 1, 1.5, 0.79, 1.26, 0.67 })[index * 3 % 5];
        var splinter = pane(hz * ratio, 24, 0.03);
        splinter.vol = 1 - 0.075 * @as(f32, @floatFromInt(index));
        out = out ++ links(splinter, &.{gap}, 1);
    }
    return out;
}

const rains = [3][]const Segment{
    rain(&.{ 0.018, 0.026, 0.02, 0.04, 0.03, 0.055, 0.045, 0.08, 0.07, 0.12 }, 660),
    rain(&.{ 0.024, 0.018, 0.034, 0.022, 0.05, 0.036, 0.07, 0.05, 0.1, 0.09 }, 590),
    rain(&.{ 0.02, 0.03, 0.018, 0.045, 0.026, 0.06, 0.038, 0.09, 0.06, 0.13 }, 740),
};

fn run_of_notes(
    comptime note: Segment,
    comptime ratios: []const f32,
    comptime gap: f32,
    comptime tail: f32,
    comptime fade: f32,
) []const Segment {
    @setEvalBranchQuota(1_000_000);
    comptime var out: []const Segment = &.{};
    comptime var level: f32 = note.vol;
    inline for (ratios, 1..) |ratio, count| {
        const last = count == ratios.len;
        const each = segment.with(note, .{ .freq = note.freq * ratio, .vol = level });
        out = out ++ if (last)
            segment.ring(segment.with(each, .{ .dur = tail }), 0, 0)
        else
            [_]Segment{segment.with(each, .{ .dur = gap, .vol_end = level * 0.4 })};
        level *= fade;
    }
    return out;
}

fn pop(comptime up: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    const flap: Segment = .{
        .wave = .pulse,
        .duty = 0.4,
        .dur = 0.03,
        .freq = 240 * up,
        .freq_end = 105 * up,
        .vol = 1,
        .vol_end = 0.8,
        .detune = 30,
        .breath = 0.4,
        .formants = .{ 430, 1100 },
        .formant_q = 1.8,
        .chest = 0.5,
        .soft = 0.55,
        .attack = 0.0008,
    };
    return joined(.{
        [_]Segment{
            crack(190 * up, 0.007, 1),
            flap,
            segment.with(flap, .{
                .dur = 0.1,
                .freq = 105 * up,
                .freq_end = 52 * up,
                .vol = 0.8,
                .vol_end = 0.1,
                .formants = .{ 260, 640 },
                .attack = 0,
            }),
        },
        run_of_notes(.{
            .wave = .triangle,
            .dur = 0,
            .freq = 262 * up,
            .vol = 0.35,
            .breath = 0.15,
            .soft = 0.45,
            .attack = 0.004,
        }, &.{ 1, 0.75, 1.19, 0.84 }, 0.045, 0.06, 0.8)[0..13].*,
    });
}

const pops = [3][]const Segment{ pop(1), pop(1.12), pop(0.9) };

const pipe_whoosh: []const Segment = blk: {
    const air: Segment = .{
        .wave = .triangle,
        .dur = 0.066,
        .freq = 130,
        .freq_end = 310,
        .vol = 0.1,
        .vol_end = 0.9,
        .breath = 0.45,
        .soft = 0.45,
        .attack = 0.01,
    };
    break :blk &.{ air, segment.with(air, .{
        .dur = 0.09,
        .freq = 310,
        .freq_end = 140,
        .vol = 0.9,
        .vol_end = 0,
        .attack = 0,
    }) };
};

fn clack(comptime hz: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    return joined(.{
        [_]Segment{crack(280, 0.004, 0.8)},
        struck(pane(hz * 1.5, 22, 0.018)),
        struck(pane(hz, 60, 0.16)),
    });
}

const clacks = [3][]const Segment{ clack(330), clack(311), clack(349) };

fn shell(comptime hz: f32, comptime vol: f32) Metal {
    return .{
        .hz = hz,
        .ratio = 1.74,
        .q = 6,
        .strike = 0.006,
        .ring = 0.03,
        .choke = 0.02,
        .grit = 0.4,
        .edge = 0.4,
        .soft = 0.75,
        .vol = vol,
    };
}

const gulp: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    const neck: Segment = .{
        .wave = .triangle,
        .dur = 0.05,
        .freq = 349,
        .freq_end = 175,
        .vol = 0.7,
        .vol_end = 0.9,
        .detune = octave,
        .breath = 0.1,
        .soft = 0.5,
        .attack = 0.004,
    };
    break :blk joined(.{
        [_]Segment{ neck, segment.with(neck, .{
            .dur = 0.045,
            .freq = 175,
            .freq_end = 262,
            .vol = 0.9,
            .vol_end = 0.4,
            .attack = 0,
        }) },
        struck(shell(390, 0.7)),
        struck(pane(294, 60, 0.16)),
    });
};

fn thud(
    comptime high: f32,
    comptime low: f32,
    comptime dur: f32,
    comptime vol: f32,
) [2]Segment {
    return .{
        .{
            .wave = .triangle,
            .dur = dur * 0.45,
            .freq = high,
            .freq_end = low * 1.15,
            .vol = vol,
            .vol_end = vol * 0.7,
            .breath = 0.08,
            .soft = 0.6,
            .attack = 0.001,
        },
        .{
            .wave = .triangle,
            .dur = dur * 0.55,
            .freq = low * 1.15,
            .freq_end = low,
            .vol = vol * 0.7,
            .soft = 0.6,
        },
    };
}

const home: []const Segment = joined(.{
    run_of_notes(.{
        .wave = .triangle,
        .dur = 0,
        .freq = 294,
        .vol = 0.6,
        .detune = cents(2.32),
        .soft = 0.55,
        .attack = 0.002,
    }, &.{ 1, 1.122, 1.26, 1.498, 1.682, 2, 2.245 }, 0.04, 0.1, 1.06)[0..16].*,
    thud(330, 131, 0.09, 0.8),
});

fn soft(comptime sound: []const Segment, comptime gain: f32) []const Segment {
    return &segment.at_gain(sound[0..sound.len].*, gain);
}
