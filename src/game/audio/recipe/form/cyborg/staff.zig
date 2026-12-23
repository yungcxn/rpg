//! the cyborg's staff: a bright steel rod; each pub []const Segment here is an id

const std = @import("std");
const segment = @import("engine:audio/segment.zig");
const audio_synth = @import("engine:audio/synth.zig");
const Segment = audio_synth.Segment;

pub const cyborg_staff_plant1: []const Segment = plants[1][0];
pub const cyborg_staff_plant2: []const Segment = plants[1][1];
pub const cyborg_staff_plant3: []const Segment = plants[1][2];
pub const cyborg_staff_plant4: []const Segment = plants[1][3];
pub const cyborg_staff_plant5: []const Segment = plants[1][4];
pub const cyborg_staff_leaf1: []const Segment = talls[1][0];
pub const cyborg_staff_leaf2: []const Segment = talls[1][1];
pub const cyborg_staff_leaf3: []const Segment = talls[1][2];
pub const cyborg_staff_leaf4: []const Segment = talls[1][3];
pub const cyborg_staff_leaf5: []const Segment = talls[1][4];
pub const cyborg_staff_bend1: []const Segment = bends[0];
pub const cyborg_staff_bend2: []const Segment = bends[1];
pub const cyborg_staff_bend3: []const Segment = bends[2];
pub const cyborg_staff_bend4: []const Segment = bends[3];
pub const cyborg_staff_bend5: []const Segment = bends[4];
pub const cyborg_staff_slam1: []const Segment = struck_whole[0];
pub const cyborg_staff_slam2: []const Segment = struck_whole[1];
pub const cyborg_staff_slam3: []const Segment = struck_whole[2];
pub const cyborg_staff_again1: []const Segment = leaves[0];
pub const cyborg_staff_again2: []const Segment = leaves[1];
pub const cyborg_staff_again3: []const Segment = leaves[2];
pub const cyborg_staff_lock: []const Segment = locks;
pub const cyborg_staff_thrust: []const Segment = thrust;
pub const cyborg_staff_spring: []const Segment = spring;
pub const cyborg_staff_out: []const Segment = shoots;
pub const cyborg_staff_home: []const Segment = homes;
pub const cyborg_staff_catch: []const Segment = caught;
pub const cyborg_staff_soil: []const Segment = parts.soils[0];
pub const cyborg_staff_land: []const Segment = parts.thuds[0];

const pole_note = 262;

// the row of the leaps: a major chord climbed
const scale = [_]f32{ 0, 4, 7, 12, 16 };

// a steel rod set on its foot: the knock, then its own note jumps up into place
fn rod(comptime step: f32, comptime ring: f32, comptime light: kit.Light) []const Segment {
    @setEvalBranchQuota(1_000_000);
    return shared.joined(.{
        [_]Segment{shared.crack(260, 0.004, 0.8)},
        shared.struck(.{
            .hz = pole_note * 2.76 * kit.up(step / 2),
            .ratio = 1.96,
            .q = 13,
            .strike = 0.004,
            .ring = 0.012,
            .choke = 0.006,
            .grit = 0.4,
            .edge = 0.3,
            .soft = 0.82,
            .vol = 0.8,
        }),
    }) ++ kit.ping(pole_note * kit.up(step), ring, 0.85, light);
}

const plants = blk: {
    @setEvalBranchQuota(4_000_000);
    var out: [3][scale.len][]const Segment = undefined;
    for (&out, kit.lights) |*level, light| for (level, scale) |*each, step| {
        each.* = rod(step, 0.16, light);
    };
    break :blk out;
};

const bends = blk: {
    @setEvalBranchQuota(4_000_000);
    var out: [scale.len][]const Segment = undefined;
    for (&out, scale) |*each, step| each.* = rod(step, 0.07, kit.lights[0]);
    break :blk out;
};

// a piece snaps into its collar
const locks: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk &shared.links(.{
        .hz = 930,
        .ratio = 1.71,
        .q = 9,
        .strike = 0.004,
        .ring = 0.014,
        .choke = 0.01,
        .grit = 0.45,
        .edge = 0.3,
        .soft = 0.8,
    }, &.{ 0.02, 0.034 }, 1.15);
};

// the whole pole on the ground: the chord thrown open to the note over the last leaf,
// in fifths, torn
const struck_whole = parts.levels(whole);

fn whole(comptime level: usize) []const Segment {
    const all = [_]f32{ 0, 7, 12, 16, 19 };
    const steps = all[0 .. 2 + level];
    const long = 0.34 + 0.08 * @as(f32, @floatFromInt(level));
    return shared.joined(.{shared.scrape(1100, 2800, 0.02, 0.9)}) ++
        kit.fanfare(pole_note, steps, long, 0.95, kit.lights[level - 1]);
}

// the leaf stands up out of the ground: a short draw of air up into its note
fn standing(comptime step: f32, comptime ring: f32, comptime light: kit.Light) []const Segment {
    @setEvalBranchQuota(1_000_000);
    const note = kit.tone(pole_note * kit.up(step), ring, 0.9, light);
    return &([_]Segment{segment.with(note, .{
        .dur = 0.028,
        .freq = note.freq * 0.5,
        .vol = 0.3,
        .vol_end = 0.9,
        .breath = 0.45,
        .attack = 0.003,
    })} ++ segment.ring(note, 0, 0));
}

const talls = blk: {
    @setEvalBranchQuota(4_000_000);
    var out: [3][scale.len][]const Segment = undefined;
    for (&out, kit.lights) |*level, light| for (level, scale) |*each, step| {
        each.* = standing(step, 0.24, light);
    };
    break :blk out;
};

// a leaf of the staff shoots off: air drawn long, its level's matter in it
const leaves = parts.levels(flying);

fn flying(comptime level: usize) []const Segment {
    const hz = ([3]f32{ 440, 392, 330 })[level - 1];
    const duty = ([3]f32{ 0.25, 0.5, 0.125 })[level - 1];
    const cut: Segment = .{
        .wave = .pulse,
        .duty = duty,
        .dur = 0.025,
        .freq = hz * 0.8,
        .freq_end = hz * 1.9,
        .vol = 0.2,
        .vol_end = 0.95,
        .detune = ([3]f32{ 20, shared.fifth, 95 })[level - 1],
        .breath = 0.55,
        .soft = 0.6,
        .attack = 0.004,
    };
    return &.{ cut, segment.with(cut, .{
        .dur = 0.14,
        .freq = hz * 1.9,
        .freq_end = hz * 1.7,
        .vol = 0.95,
        .vol_end = 0,
        .soft = 0.5,
        .attack = 0,
    }) };
}

// air pushed by a pole: low and round, no blade in it
fn air(low: f32, high: f32, vol: f32, vol_end: f32) Segment {
    return .{
        .wave = .noise,
        .dur = 0,
        .freq = 10000,
        .vol = vol,
        .vol_end = vol_end,
        .formants = .{ low, high },
        .formant_q = 2,
        .chest = 0.03,
        .soft = 0.66,
        .attack = 0.02,
    };
}

// the last bit of a blow's way: it swells into the contact
const thrust: []const Segment = &.{
    segment.with(air(620, 1750, 0.05, 1), .{ .dur = 0.055, .attack = 0.008 }),
    segment.with(air(620, 1750, 1, 0), .{ .dur = 0.09, .attack = 0 }),
};

// let go: the pole whips straight, air and the octave
const spring: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk shared.joined(.{
        [_]Segment{shared.crack(230, 0.006, 0.9)},
        kit.rush(500, 2300, 0.07, 0.95, 0.6),
    }) ++ kit.fanfare(pole_note, &.{ 7, 12, 19 }, 0.2, 0.85, kit.lights[0]);
};

// it runs into the turning light and goes round with it
const caught: []const Segment = shared.joined(.{
    shared.struck(.{
        .hz = 440,
        .ratio = 1.5,
        .q = 11,
        .strike = 0.006,
        .ring = 0.03,
        .choke = 0.03,
        .grit = 0.4,
        .edge = 0.4,
        .soft = 0.7,
    }),
});

// the pieces run out on their cords, and home again: collar, collar, collar
const shoots: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk shared.joined(.{
        shared.scrape(900, 2100, 0.05, 0.75),
        shared.links(.{
            .hz = 620,
            .ratio = 1.71,
            .q = 9,
            .strike = 0.004,
            .ring = 0.012,
            .choke = 0.008,
            .grit = 0.45,
            .edge = 0.3,
            .soft = 0.8,
        }, &.{ 0.024, 0.03 }, 0.9),
    });
};

const homes: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk shared.joined(.{
        shared.scrape(900, 1900, 0.035, 0.45),
        shared.links(.{
            .hz = 560,
            .ratio = 1.71,
            .q = 11,
            .strike = 0.005,
            .ring = 0.022,
            .choke = 0.012,
            .grit = 0.45,
            .edge = 0.35,
            .soft = 0.8,
        }, &.{ 0.04, 0.044, 0.05 }, 1.15),
    });
};

const parts = struct {
    // a sound each for level 1 to 3
    pub fn levels(comptime make: fn (comptime usize) []const Segment) [3][]const Segment {
        @setEvalBranchQuota(1_000_000);
        return .{ make(1), make(2), make(3) };
    }

    // a shell of a crab or a big one's plate: hollow, dry
    pub fn shell(comptime hz: f32, comptime vol: f32) shared.Metal {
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

    // a body falls on its back in the grass: weight, then its shell settles
    const thuds = [3][]const Segment{ thump(118), thump(106), thump(127) };

    fn thump(comptime hz: f32) []const Segment {
        @setEvalBranchQuota(1_000_000);
        return shared.joined(.{
            shared.thud(hz, 46, 0.12, 0.8),
            [_]Segment{segment.rest(0.03)},
            shared.struck(shell(330, 0.35)),
        });
    }

    // steel into earth: the point goes in, clods and small stones come out
    const soils = [3][]const Segment{ soil(1), soil(1.13), soil(0.9) };

    fn soil(comptime up: f32) []const Segment {
        @setEvalBranchQuota(1_000_000);
        return shared.joined(.{
            shared.scrape(620 * up, 1500 * up, 0.02, 0.8),
            shared.thud(150 * up, 52, 0.11, 0.8),
            shared.links(.{
                .hz = 640 * up,
                .ratio = 1.55,
                .q = 3.5,
                .strike = 0.004,
                .ring = 0.006,
                .choke = 0.006,
                .grit = 0.8,
                .edge = 0.3,
                .soft = 0.55,
                .vol = 0.4,
            }, &.{0.12}, 0.7),
        });
    }
};

const kit = struct {
    pub fn up(comptime semitones: f32) f32 {
        return std.math.pow(f32, 2, semitones / 12.0);
    }

    // how a level's light sounds: its width, what stands beside it, how torn it is
    pub const Light = struct { duty: f32, under: f32, breath: f32, soft: f32 };

    pub const lights = [3]Light{
        .{ .duty = 0.25, .under = 9, .breath = 0.06, .soft = 0.72 },
        .{ .duty = 0.25, .under = shared.fifth, .breath = 0.1, .soft = 0.74 },
        .{ .duty = 0.125, .under = shared.octave - 14, .breath = 0.24, .soft = 0.82 },
    };

    // a struck note: a fourth under it for one video frame, then the note, dying
    pub fn ping(
        comptime hz: f32,
        comptime dur: f32,
        comptime vol: f32,
        comptime light: Light,
    ) []const Segment {
        const note = tone(hz, dur, vol, light);
        return &([_]Segment{segment.with(note, .{
            .dur = 0.016,
            .freq = hz * 0.75,
            .freq_end = hz * 0.75,
            .vol_end = vol * 0.9,
            .attack = 0.0008,
        })} ++ segment.ring(note, 0, 0));
    }

    pub fn tone(hz: f32, dur: f32, vol: f32, l: Light) Segment {
        return .{
            .wave = .pulse,
            .duty = l.duty,
            .dur = dur,
            .freq = hz,
            .freq_end = hz,
            .vol = vol,
            .detune = l.under,
            .breath = l.breath,
            .soft = l.soft,
            .attack = 0.001,
        };
    }

    // a chord thrown open from the root up, a video frame a note; its top note rings
    fn fanfare(
        comptime root: f32,
        comptime steps: []const f32,
        comptime dur: f32,
        comptime vol: f32,
        comptime light: Light,
    ) []const Segment {
        @setEvalBranchQuota(1_000_000);
        comptime var out: []const Segment = &.{};
        inline for (steps, 0..) |step, place| {
            const each = tone(root * up(step), dur, vol, light);
            out = out ++ if (place + 1 == steps.len)
                segment.ring(each, 0, 0)
            else
                [_]Segment{segment.with(each, .{ .dur = 0.024, .vol_end = vol * 0.75 })};
        }
        return out;
    }

    const pieces = 6;

    // air drawn from `low` to `high` hz: it swells to its `peak` (0 to 1 of its time) and is gone
    pub fn rush(low: f32, high: f32, dur: f32, vol: f32, peak: f32) [pieces]Segment {
        var out: [pieces]Segment = undefined;
        for (&out, 0..) |*piece, index| {
            const from = @as(f32, @floatFromInt(index)) / pieces;
            const hz = low * std.math.pow(f32, high / low, from);
            piece.* = .{
                .wave = .noise,
                .dur = dur / pieces,
                .freq = 14000,
                .vol = vol * hump(from, peak),
                .vol_end = vol * hump(from + 1.0 / @as(f32, pieces), peak),
                .formants = .{ hz, hz * 2.4 },
                .formant_q = 2.2,
                .chest = 0.05,
                .soft = 0.72,
                .attack = if (index == 0) 0.004 else 0,
            };
        }
        return out;
    }

    fn hump(at: f32, peak: f32) f32 {
        const share = if (at <= peak) at / @max(peak, 0.01) else (1 - at) / (1 - peak);
        return std.math.pow(f32, std.math.clamp(share, 0, 1), 1.3);
    }
};

const shared = struct {
    pub const fifth = 702;

    pub const octave = 1200;

    // the crushed first ms of an action sound: a low square drowned in noise
    pub fn crack(comptime hz: f32, comptime dur: f32, comptime vol: f32) Segment {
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

    // a weight coming down: a triangle falls quickly to `low`, then dies there
    pub fn thud(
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

    // the interval of a partial `ratio` times its root
    pub fn cents(comptime ratio: f32) f32 {
        return 1200 * std.math.log2(ratio);
    }

    pub const Metal = struct {
        // two modes of the body; `q` how long they ring: 10 db down after q / hz * 0.37 s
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

    // real struck metal: a few ms of blow drive two resonances, then they ring on by themselves and
    // are choked; the synth's throat is the body, a wave that stands still is no blow at all
    pub fn struck(comptime metal: Metal) [3]Segment {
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

    // steel dragged over steel: rough noise in two broad bands, the crunch between blow and ring
    pub fn scrape(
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
        const end = segment.with(rough, .{ .dur = dur * 0.6, .vol = vol * 0.7, .vol_end = 0 });
        return .{ rough, end };
    }

    // one link of struck metal after another, `gaps` s apart, each `fade` as loud as the one before
    pub fn links(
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

    // a sound put together from runs of segments
    pub fn joined(comptime runs: anytype) []const Segment {
        comptime var out: []const Segment = &.{};
        inline for (runs) |run| out = out ++ @as([]const Segment, &run);
        return out;
    }
};
