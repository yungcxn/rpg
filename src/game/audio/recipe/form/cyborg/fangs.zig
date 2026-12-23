//! the cyborg's fangs: jaws of steel that shut, a line of light; each pub []const Segment is an id

const std = @import("std");
const segment = @import("engine:audio/segment.zig");
const audio_synth = @import("engine:audio/synth.zig");
const Segment = audio_synth.Segment;

fn part(comptime strength: usize, comptime index: usize) []const Segment {
    const take = latch.hits[strength - 1][0];
    return if (index < take.len) take[index].segments else take[take.len - 1].segments;
}

fn strained(comptime level: usize) []const Segment {
    const long = 0.24;
    var line = kit_tone(ring_hz * 0.75, long, 0.12, kit_lights[level]);
    line.freq_end = ring_hz * 1.5;
    line.vol_end = 0.7;
    line.breath = 0.4;
    line.attack = 0.02;
    return &.{line};
}

// a round of the spinner; played a major step higher each turn
fn round(comptime level: usize) []const Segment {
    const long = 0.2;
    var cut = kit_tone(ring_hz * 0.75, long * 0.3, 0.2, kit_lights[level]);
    cut.freq_end = ring_hz;
    cut.vol_end = 0.85;
    cut.breath = 0.35;
    cut.attack = 0.006;
    var away = cut;
    away.dur = long * 0.4;
    away.freq = ring_hz;
    away.vol = 0.85;
    away.vol_end = 0;
    away.attack = 0;
    return &.{ cut, away };
}

pub const cyborg_fangs_snap: []const Segment = part(1, 0);
pub const cyborg_fangs_grit: []const Segment = part(1, 1);
pub const cyborg_fangs_home: []const Segment = part(3, 0);
pub const cyborg_fangs_deep: []const Segment = part(3, 1);
pub const cyborg_fangs_clap: []const Segment = clap;
pub const cyborg_fangs_driven: []const Segment = driven;
pub const cyborg_fangs_hooked: []const Segment = hooked;
pub const cyborg_fangs_plucked: []const Segment = plucked;
pub const cyborg_fangs_flung: []const Segment = flung;
pub const cyborg_fangs_lunge: []const Segment = lunge;
pub const cyborg_fangs_air: []const Segment = &kit_rush(700, 1700, 0.18, 0.95, 0.45);
pub const cyborg_fangs_zip: []const Segment = &kit_rush(620, 2300, 0.24, 0.95, 0.85);
pub const cyborg_fangs_pull1: []const Segment = strained(0);
pub const cyborg_fangs_pull2: []const Segment = strained(1);
pub const cyborg_fangs_pull3: []const Segment = strained(2);
pub const cyborg_fangs_turn1: []const Segment = round(0);
pub const cyborg_fangs_turn2: []const Segment = round(1);
pub const cyborg_fangs_turn3: []const Segment = round(2);
pub const cyborg_fangs_maw1: []const Segment = maws[0];
pub const cyborg_fangs_maw2: []const Segment = maws[1];
pub const cyborg_fangs_maw3: []const Segment = maws[2];

const SharedSegment = audio_synth.Segment;

/// one voice of a hit; a swing's later hits play it higher or lower
const SharedPart = struct {
    segments: []const SharedSegment,
    climb: enum { up, down, still },
    // the gain it is played at: the recipe itself is baked loud (an overdriven one at full
    // scale)
    level: f32 = 1,
    // the share of the level a swing's first hit has not yet: the strain that comes in with
    // depth
    grows: f32 = 0,
};

/// one way a hit can sound; the same hit has several, never one twice in a row
const SharedTake = []const SharedPart;

const SharedFamily = struct {
    // by strength: a bite, a later bite, the hit that lets go; 4: the felled body gives way
    hits: [4][]const SharedTake,
    // semitones over the first hit, by the hit's place in the swing; the last hit stands alone
    up: [shared_climb_steps]f32 = .{ 0, 2, 3.5, 4.5, 5.5, 6.3, 7 },
    down: [shared_climb_steps]f32 = .{ 0, -0.8, -1.6, -2.4, -3.2, -3.8, -4.4 },
    // what brings each strength to the loudness every weapon's hits share (lay.sh level)
    gain: [4]f32 = @splat(1),
};

const shared_climb_steps = 7;

/// a weapon's own size and matter; `saber` and `fist` are the two made here
const SharedBody = struct {
    pitch: f32,
    length: f32,
    soft: f32,
    metal: f32,
    weight: f32,
    // the weight falls as the press's rough dull stamp, not as a round hammer
    blunt: bool = false,
    gain: [4]f32 = @splat(1),
};

const shared_fifth = 702;

const shared_octave = 1200;

/// the crushed first ms of an action sound: a low square drowned in noise
fn shared_crack(comptime hz: f32, comptime dur: f32, comptime vol: f32) SharedSegment {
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

/// a weight coming down: a triangle falls quickly to `low`, then dies there
fn shared_thud(
    comptime high: f32,
    comptime low: f32,
    comptime dur: f32,
    comptime vol: f32,
) [2]SharedSegment {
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

/// the interval of a partial `ratio` times its root
fn shared_cents(comptime ratio: f32) f32 {
    return 1200 * std.math.log2(ratio);
}

const SharedMetal = struct {
    // two modes of the body; `q` how long they ring: the root is 10 db down after q / hz *
    // 0.37 s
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

/// real struck metal: a few ms of blow drive two resonances, then they ring on by themselves
/// and
/// are choked; the synth's throat is the body, a wave that stands still is no blow at all
fn shared_struck(comptime metal: SharedMetal) [3]SharedSegment {
    const blow: SharedSegment = .{
        .wave = .pulse,
        .dur = metal.strike,
        .freq = metal.hz,
        .vol = metal.vol * metal.blow,
        .vol_end = metal.vol * metal.blow,
        .detune = shared_cents(metal.ratio),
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

/// steel dragged over steel: rough noise in two broad bands, the crunch between blow and ring
fn shared_scrape(
    comptime low_hz: f32,
    comptime high_hz: f32,
    comptime dur: f32,
    comptime vol: f32,
) [2]SharedSegment {
    const rough: SharedSegment = .{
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
    return .{ rough, segment.with(rough, .{
        .dur = dur * 0.6,
        .vol = vol * 0.7,
        .vol_end = 0,
    }) };
}

/// a falling weight driven past what the amplifier holds: square and hard at the blow, round
/// as it
/// dies; baked at full scale: play it by its part's level
fn shared_hammer(
    comptime high: f32,
    comptime low: f32,
    comptime dur: f32,
    comptime drive: f32,
    comptime soft: f32,
) [4]SharedSegment {
    const shares = [4]f32{ 0.1, 0.2, 0.3, 0.4 };
    const levels = [5]f32{ 1, 0.8, 0.45, 0.17, 0 };
    var out: [4]SharedSegment = undefined;
    for (&out, shares, 0..) |*piece, share, index| piece.* = .{
        .wave = .triangle,
        .dur = dur * share,
        .freq = low + (high - low) * std.math.pow(f32, 0.36, index),
        .freq_end = low + (high - low) * std.math.pow(f32, 0.36, index + 1),
        .vol = levels[index],
        .vol_end = levels[index + 1],
        .breath = if (index == 0) 0.3 else 0.05,
        .formants = .{ 420, 1150 },
        .formant_q = 1.4,
        .chest = drive,
        .soft = soft,
        .attack = if (index == 0) 0.0008 else 0,
    };
    return out;
}

/// what falls under a hit, by the body: the overdriven hammer, or the press's stamp for a fist;
/// `turn`: which of the hit's takes, each falls a little otherwise
fn shared_weight(
    comptime body: SharedBody,
    comptime high: f32,
    comptime low: f32,
    comptime dur: f32,
    comptime drive: f32,
    comptime turn: usize,
) []const SharedSegment {
    const from = high * body.pitch * ([3]f32{ 1, 1.16, 0.88 })[turn];
    const long = dur * body.length * ([3]f32{ 1, 0.88, 1.12 })[turn];
    const to = low * ([3]f32{ 1, 1.22, 0.84 })[turn];
    // a machine's weight never lands on the very same ms
    const late = [_]SharedSegment{segment.rest(([3]f32{ 0.0005, 0.0035, 0.0065 })[turn])};
    if (!body.blunt) return &(late ++ shared_hammer(from, to, long, drive, 0.6));
    return &(late ++ segment.ring(.{
        .wave = .pulse,
        .dur = long,
        .freq = from * 0.8,
        .freq_end = to,
        .vol = 0.95,
        .detune = -30,
        .breath = 0.38,
        .soft = 0.42,
        .attack = 0.001,
    }, 0, 0));
}

/// one link of struck metal after another, `gaps` s apart, each `fade` as loud as the one
/// before
fn shared_links(
    comptime metal: SharedMetal,
    comptime gaps: []const f32,
    comptime fade: f32,
) [4 * gaps.len]SharedSegment {
    var out: [4 * gaps.len]SharedSegment = undefined;
    var vol = metal.vol;
    for (gaps, 0..) |gap, index| {
        var link = metal;
        // no two links of one length
        link.hz *= ([4]f32{ 1, 1.12, 0.93, 1.06 })[index % 4];
        link.vol = vol;
        link.ring = @min(metal.ring, gap - metal.strike - metal.choke);
        out[4 * index] = segment.rest(@max(gap - link.ring - link.strike - link.choke, 0.0005));
        out[4 * index + 1 ..][0..3].* = shared_struck(link);
        vol *= fade;
    }
    return out;
}

/// a sound put together from runs of segments
fn shared_joined(comptime runs: anytype) []const SharedSegment {
    comptime var out: []const SharedSegment = &.{};
    inline for (runs) |run| out = out ++ @as([]const SharedSegment, &run);
    return out;
}

fn kit_up(comptime semitones: f32) f32 {
    return std.math.pow(f32, 2, semitones / 12.0);
}

/// how a level's light sounds: its width, what stands beside it, how torn it is
const KitLight = struct { duty: f32, under: f32, breath: f32, soft: f32 };

const kit_lights = [3]KitLight{
    .{ .duty = 0.25, .under = 9, .breath = 0.06, .soft = 0.72 },
    .{ .duty = 0.25, .under = shared_fifth, .breath = 0.1, .soft = 0.74 },
    .{ .duty = 0.125, .under = shared_octave - 14, .breath = 0.24, .soft = 0.82 },
};

/// a struck note: a fourth under it for one video frame, then the note, dying
fn kit_ping(
    comptime hz: f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime light: KitLight,
) []const Segment {
    const note = kit_tone(hz, dur, vol, light);
    return &([_]Segment{segment.with(note, .{
        .dur = 0.016,
        .freq = hz * 0.75,
        .freq_end = hz * 0.75,
        .vol_end = vol * 0.9,
        .attack = 0.0008,
    })} ++ segment.ring(note, 0, 0));
}

fn kit_tone(hz: f32, dur: f32, vol: f32, l: KitLight) Segment {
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

/// a chord thrown open from the root up, a video frame a note; its top note rings
fn kit_fanfare(
    comptime base_hz: f32,
    comptime steps: []const f32,
    comptime dur: f32,
    comptime vol: f32,
    comptime light: KitLight,
) []const Segment {
    @setEvalBranchQuota(1_000_000);
    comptime var out: []const Segment = &.{};
    inline for (steps, 0..) |step, place| {
        const each = kit_tone(base_hz * kit_up(step), dur, vol, light);
        out = out ++ if (place + 1 == steps.len)
            segment.ring(each, 0, 0)
        else
            [_]Segment{segment.with(each, .{ .dur = 0.024, .vol_end = vol * 0.75 })};
    }
    return out;
}

const kit_pieces = 6;

/// air drawn from `low` to `high` hz: it swells to its `peak` (0 to 1 of its time) and is gone
fn kit_rush(low: f32, high: f32, dur: f32, vol: f32, peak: f32) [kit_pieces]Segment {
    var out: [kit_pieces]Segment = undefined;
    for (&out, 0..) |*piece, index| {
        const from = @as(f32, @floatFromInt(index)) / kit_pieces;
        const hz = low * std.math.pow(f32, high / low, from);
        piece.* = .{
            .wave = .noise,
            .dur = dur / kit_pieces,
            .freq = 14000,
            .vol = vol * kit_hump(from, peak),
            .vol_end = vol * kit_hump(from + 1.0 / @as(f32, kit_pieces), peak),
            .formants = .{ hz, hz * 2.4 },
            .formant_q = 2.2,
            .chest = 0.05,
            .soft = 0.72,
            .attack = if (index == 0) 0.004 else 0,
        };
    }
    return out;
}

fn kit_hump(at: f32, peak: f32) f32 {
    @setEvalBranchQuota(1_000_000);
    const share = if (at <= peak) at / @max(peak, 0.01) else (1 - at) / (1 - peak);
    return std.math.pow(f32, std.math.clamp(share, 0, 1), 1.3);
}

/// a sound each for level 1 to 3
fn parts_levels(comptime make: fn (comptime usize) []const Segment) [3][]const Segment {
    @setEvalBranchQuota(1_000_000);
    return .{ make(1), make(2), make(3) };
}

const LatchesSnap = struct { turn: usize, pawl: f32, ratio: f32, gap: f32, bolt_ratio: f32 };

const latches_snaps = [3]LatchesSnap{
    .{ .turn = 0, .pawl = 1250, .ratio = 1.83, .gap = 0.006, .bolt_ratio = 2.76 },
    .{ .turn = 1, .pawl = 1120, .ratio = 2.13, .gap = 0.009, .bolt_ratio = 3.27 },
    .{ .turn = 2, .pawl = 1390, .ratio = 1.61, .gap = 0.004, .bolt_ratio = 2.41 },
};

fn latches_snap(
    comptime body: SharedBody,
    comptime way: LatchesSnap,
    comptime hz: f32,
    comptime ring: f32,
) []const Segment {
    return shared_joined(.{
        [_]Segment{shared_crack(240 * body.pitch, 0.003, 0.55)},
        shared_scrape(1500 * body.pitch, 3300 * body.pitch, 0.007, 0.75 * body.metal),
        shared_struck(.{
            .hz = way.pawl * body.pitch,
            .ratio = way.ratio,
            .q = 7,
            .strike = 0.004,
            .ring = way.gap,
            .choke = 0.002,
            .grit = 0.6,
            .edge = 0.35,
            .soft = body.soft,
        }),
        shared_struck(.{
            .hz = hz * body.pitch,
            .ratio = way.bolt_ratio,
            .q = 36 * body.metal,
            .strike = 0.008,
            .blow = 0.75,
            .ring = ring * body.length,
            .grit = 0.35,
            .edge = 0.4,
            .soft = body.soft,
        }),
    });
}

/// the note a weapon's bite leaves: where the servo bogged down and ran out before
const LatchesNote = struct { hz: f32, light: KitLight, level: f32 = 0.5 };

fn latches_bite(
    comptime body: SharedBody,
    comptime way: LatchesSnap,
    comptime note: LatchesNote,
) SharedTake {
    return &.{
        .{ .segments = latches_snap(body, way, 385, 0.045), .climb = .up, .level = 0.9 },
        .{
            .segments = shared_weight(body, 210, 74, 0.085, 1.6, way.turn),
            .climb = .down,
            .level = 0.24 * body.weight,
        },
        .{
            .segments = kit_ping(note.hz, 0.06, 0.8, note.light),
            .climb = .up,
            .level = note.level * 0.8,
        },
    };
}

fn latches_deep_bite(
    comptime body: SharedBody,
    comptime way: LatchesSnap,
    comptime note: LatchesNote,
) SharedTake {
    return &.{
        .{ .segments = latches_snap(body, way, 370, 0.06), .climb = .up, .level = 1 },
        .{
            .segments = shared_weight(body, 200, 64, 0.11, 2.2, way.turn),
            .climb = .down,
            .level = 0.3 * body.weight,
        },
        .{
            .segments = kit_ping(note.hz, 0.08, 0.9, note.light),
            .climb = .up,
            .level = note.level,
        },
    };
}

fn latches_home(
    comptime body: SharedBody,
    comptime way: LatchesSnap,
    comptime note: LatchesNote,
) SharedTake {
    return &.{
        .{ .segments = latches_snap(body, way, 294, 0.12), .climb = .still, .level = 1 },
        .{
            .segments = shared_weight(body, 190, 52, 0.2, 3, way.turn),
            .climb = .still,
            .level = 0.32 * body.weight,
        },
        .{
            .segments = kit_fanfare(note.hz, &.{ 0, 7, 12 }, 0.24, 0.9, note.light),
            .climb = .still,
            .level = note.level * 1.3,
        },
    };
}

fn latches_burst(
    comptime body: SharedBody,
    comptime way: LatchesSnap,
    comptime note: LatchesNote,
) SharedTake {
    const shards: SharedMetal = .{
        .hz = 610 * body.pitch,
        .ratio = way.ratio,
        .q = 20,
        .strike = 0.004,
        .ring = 0.05,
        .soft = body.soft,
        .grit = 0.4,
        .edge = 0.3,
    };
    return &.{
        .{ .segments = latches_snap(body, way, 270, 0.12), .climb = .still, .level = 1 },
        .{
            .segments = &shared_links(shards, &.{ 0.05, 0.085, 0.13 }, 0.8),
            .climb = .still,
            .level = 0.8,
        },
        .{
            .segments = kit_fanfare(note.hz, &.{ 0, 4, 7 }, 0.16, 0.9, note.light),
            .climb = .still,
            .level = note.level,
        },
        .{
            .segments = shared_weight(body, 175, 58, 0.14, 2.4, way.turn),
            .climb = .still,
            .level = 0.26 * body.weight,
        },
    };
}

fn latches_family(comptime body: SharedBody, comptime note: LatchesNote) SharedFamily {
    @setEvalBranchQuota(1_000_000);
    return .{ .gain = body.gain, .up = .{ 0, 2, 4, 5, 7, 7, 7 }, .hits = .{
        &.{
            latches_bite(body, latches_snaps[0], note),
            latches_bite(body, latches_snaps[1], note),
            latches_bite(body, latches_snaps[2], note),
        },
        &.{
            latches_deep_bite(body, latches_snaps[0], note),
            latches_deep_bite(body, latches_snaps[1], note),
            latches_deep_bite(body, latches_snaps[2], note),
        },
        &.{
            latches_home(body, latches_snaps[0], note),
            latches_home(body, latches_snaps[1], note),
        },
        &.{
            latches_burst(body, latches_snaps[1], note),
            latches_burst(body, latches_snaps[2], note),
        },
    } };
}

// the Latch of a short hooked blade: small, quick, hard
const latch = latches_family(.{
    .pitch = 1.12,
    .length = 0.85,
    .soft = 0.88,
    .metal = 1,
    .weight = 1.1,
    .gain = .{ 0.46, 0.49, 0.6, 0.56 },
}, .{ .hz = ring_hz, .light = kit_lights[0], .level = 0.45 });

const ring_hz = 330;

// one jaw: a hollow knock and the other half on it, short and dry
fn jaw(comptime hz: f32, comptime gap: f32, comptime vol: f32) []const Segment {
    @setEvalBranchQuota(1_000_000);
    const half: SharedMetal = .{
        .hz = hz,
        .ratio = 2.32,
        .q = 8,
        .strike = 0.006,
        .ring = gap,
        .choke = 0.004,
        .grit = 0.4,
        .edge = 0.5,
        .soft = 0.8,
        .vol = vol * 0.8,
    };
    var other = half;
    other.hz = hz * 0.67;
    other.ring = 0.04;
    other.choke = 0.03;
    other.vol = vol;
    return shared_joined(.{
        [_]Segment{shared_crack(230, 0.004, 0.7)},
        shared_struck(half),
        shared_struck(other),
    });
}

const clap = jaw(370, 0.008, 1);

// the great clap: the same jaw deep, then a chord springs open out of the teeth: bare light, ice in
// fifths, gold torn wide
const maws = parts_levels(maw);

fn maw(comptime level: usize) []const Segment {
    const steps = ([3][]const f32{ &.{ 0, 7, 12 }, &.{ 0, 7, 14 }, &.{ 0, 4, 7, 12 } })[level - 1];
    const louder = 0.3 + 0.06 * @as(f32, @floatFromInt(level));
    return jaw(268, 0.01, 1) ++
        kit_fanfare(ring_hz, steps, louder, 0.8, kit_lights[level - 1]);
}

// a tooth of the row; the long jaws stand up with them, each closer behind the one before
const tooth: SharedMetal = .{
    .hz = 880,
    .ratio = 1.58,
    .q = 7,
    .strike = 0.004,
    .ring = 0.006,
    .choke = 0.004,
    .grit = 0.4,
    .edge = 0.3,
    .soft = 0.75,
};

fn stand(comptime level: usize) []const Segment {
    var one = tooth;
    one.hz = ([3]f32{ 740, 930, 620 })[level - 1];
    one.vol = 0.7;
    const gaps = [_]f32{ 0.026, 0.022, 0.019, 0.016, 0.015, 0.014, 0.014 };
    return &shared_links(one, gaps[0 .. 3 + level], 1.07);
}

// and a dull weight takes it
const hooked: []const Segment = shared_joined(.{shared_thud(180, 78, 0.07, 0.9)});

// the point goes in up to the grip: a short stab, the light in it trembles and stands
const driven: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk shared_joined(.{
        [_]Segment{shared_crack(260, 0.004, 0.8)},
        shared_scrape(1200, 2600, 0.018, 0.8),
        shared_struck(.{
            .hz = 520,
            .ratio = 1.83,
            .q = 10,
            .strike = 0.005,
            .ring = 0.018,
            .choke = 0.006,
            .grit = 0.45,
            .edge = 0.35,
            .soft = 0.8,
        }),
    }) ++ kit_ping(ring_hz * 1.5, 0.1, 0.6, kit_lights[0]);
};

// the line snaps tight: a dry pluck that rises and is held
const plucked: []const Segment = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk [_]Segment{shared_crack(240, 0.004, 0.8)} ++ kit_ping(
        ring_hz,
        0.1,
        0.9,
        kit_lights[1],
    );
};

// thrown: the hooked blade turns over in the air, two short cuts
const flung: []const Segment = blk: {
    const cut: Segment = .{
        .wave = .noise,
        .dur = 0.03,
        .freq = 12000,
        .vol = 0.1,
        .vol_end = 0.95,
        .formants = .{ 800, 2100 },
        .formant_q = 2.2,
        .chest = 0.04,
        .soft = 0.6,
        .attack = 0.004,
    };
    const away = segment.with(cut, .{ .dur = 0.045, .vol = 0.95, .vol_end = 0.1, .attack = 0 });
    break :blk &.{
        cut,
        away,
        segment.with(cut, .{ .vol_end = 0.55, .formants = .{ 950, 2500 } }),
        segment.with(away, .{ .vol = 0.55, .vol_end = 0, .formants = .{ 950, 2500 } }),
    };
};

// he throws himself forward, low
const lunge: []const Segment = blk: {
    const wind: Segment = .{
        .wave = .noise,
        .dur = 0.05,
        .freq = 9000,
        .vol = 0.1,
        .vol_end = 0.9,
        .formants = .{ 620, 1700 },
        .formant_q = 1.8,
        .chest = 0.04,
        .soft = 0.5,
        .attack = 0.008,
    };
    break :blk &.{ wind, segment.with(wind, .{
        .dur = 0.09,
        .vol = 0.9,
        .vol_end = 0,
        .attack = 0,
    }) };
};
