//! his claws heard, what tears: 1 old dry canvas, 2 wet leather, 3 a carcass opened, cords snap

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "swing1", .say = swing, .number = 1, .seconds = &.{ 0.14, 0.14, 0.14 } },
    .{ .label = "swing2", .say = swing, .number = 2, .seconds = &.{ 0.16, 0.16, 0.16 } },
    .{ .label = "swing3", .say = swing, .number = 3, .seconds = &.{ 0.18, 0.18, 0.18 } },
    .{
        .label = "light1",
        .say = light,
        .number = 1,
        .seconds = &.{ 0.11, 0.13, 0.16, 0.11, 0.13, 0.18 },
    },
    .{
        .label = "light2",
        .say = light,
        .number = 2,
        .seconds = &.{ 0.19, 0.22, 0.26, 0.19, 0.22, 0.27 },
    },
    .{
        .label = "light3",
        .say = light,
        .number = 3,
        .seconds = &.{ 0.32, 0.37, 0.44, 0.32, 0.37, 0.44 },
    },
    .{ .label = "stays1", .say = stays, .number = 1, .seconds = &.{ 0.15, 0.18, 0.08 } },
    .{ .label = "stays2", .say = stays, .number = 2, .seconds = &.{ 0.17, 0.20, 0.09 } },
    .{ .label = "stays3", .say = stays, .number = 3, .seconds = &.{ 0.19, 0.22, 0.09 } },
    .{ .label = "stays4", .say = stays, .number = 4, .seconds = &.{ 0.21, 0.24, 0.10 } },
    .{ .label = "stays5", .say = stays, .number = 5, .seconds = &.{ 0.23, 0.26, 0.10 } },
    .{ .label = "loose", .say = loose, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "torn", .say = torn, .seconds = &.{ 0.44, 0.60, 0.75 } },
    .{ .label = "rises1", .say = rises, .number = 1, .seconds = &.{ 0.17, 0.23, 0.29 } },
    .{ .label = "rises2", .say = rises, .number = 2, .seconds = &.{ 0.21, 0.27, 0.33 } },
    .{ .label = "sinks", .say = sinks, .seconds = &.{ 0.34, 0.36, 0.38 } },
    .{ .label = "last", .say = last, .seconds = &.{ 0.33, 0.42, 0.52 } },
    .{ .label = "fall1", .say = fall, .number = 1, .seconds = &.{ 0.22, 0.27, 0.32 } },
    .{ .label = "fall2", .say = fall, .number = 2, .seconds = &.{ 0.33, 0.38, 0.42 } },
    .{ .label = "fall3", .say = fall, .number = 3, .seconds = &.{ 0.44, 0.49, 0.53 } },
    .{ .label = "rears", .say = rears, .seconds = &.{ 0.40, 0.43, 0.45 } },
    .{ .label = "swat", .say = swat, .seconds = &.{ 0.22, 0.22, 0.22, 0.24, 0.23, 0.24 } },
};
pub const sounds = words.sounds("claws", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

/// a cord under load that breaks: a hard crack, both ends whip back, the tone falls with the load
pub fn snaps(gpa: Gpa, seed: usize, hz: f32, ring: f32) !Samples {
    const out = try signal.silence(gpa, ring + 0.03);
    var string: signal.Delay(1024) = .{};
    var dull: f32 = 0;
    const kick = try grist.bite(gpa, seed, 2200, 0.004);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const load = 0.62 + 0.38 * @exp(-now / (ring * 0.22));
        const back = string.read(signal.rate / (hz * load));
        dull += (back - dull) * 0.42;
        const in = if (i < kick.len) kick[i] else 0;
        string.write(in - dull * 0.93);
        sample.* = (dull + in * 0.7) * signal.decay(now, ring);
    }
    signal.no_offset(out);
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.02);
    return out;
}

/// hide parts under the claws: 1 thread by thread, dry; 2 in one long wet pull; 3 thick, in jerks
pub fn hide(gpa: Gpa, seed: usize, level: usize, long: f32) !Samples {
    const fibres = switch (level) {
        1 => try matter.pieces(
            gpa,
            seed,
            long,
            &.{ .{ 0, 210 }, .{ long, 520 } },
            1100,
            3900,
            0.005,
            &.{ .{ 0, 0.8 }, .{ long * 0.8, 1 }, .{ long, 0.2 } },
        ),
        2 => try matter.pieces(
            gpa,
            seed,
            long,
            &.{ .{ 0, 420 }, .{ long, 160 } },
            480,
            2300,
            0.009,
            &.{ .{ 0, 1 }, .{ long, 0.25 } },
        ),
        else => try matter.pieces(
            gpa,
            seed,
            long,
            &.{
                .{ 0, 300 },
                .{ long * 0.3, 60 },
                .{ long * 0.5, 330 },
                .{ long * 0.75, 50 },
                .{ long * 0.85, 280 },
                .{ long, 60 },
            },
            260,
            1900,
            0.014,
            &.{
                .{ 0, 1 },
                .{ long * 0.3, 0.25 },
                .{ long * 0.5, 0.9 },
                .{ long * 0.75, 0.2 },
                .{ long * 0.85, 0.7 },
                .{ long, 0.1 },
            },
        ),
    };
    const top = ([3]f32{ 3100, 1500, 900 })[level - 1];
    const pull = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, top * 0.6 }, .{ long * 0.6, top * 1.5 }, .{ long, top * 0.7 } },
        0.8,
        &.{ .{ 0, 0.8 }, .{ long * 0.5, 1 }, .{ long, 0 } },
    );
    return matter.sum(gpa, &.{ .{ fibres, 0, 0.8 }, .{ pull, 0, 0.45 } });
}

/// the body under it: a slack skin with something soft behind
pub fn flank(gpa: Gpa, level: usize, heavy: f32) !Samples {
    const low = ([3]f32{ 196, 148, 112 })[level - 1];
    return grist.struck(
        gpa,
        0.13 + 0.07 * heavy,
        &.{
            .{ low, 1, 0.06 + 0.04 * heavy },
            .{ low * 1.59, 0.8, 0.05 + 0.02 * heavy },
            .{ low * 2.65, 0.5, 0.03 },
        },
        0.003,
    );
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    const long = 0.12 + 0.02 * now.nth();
    const low = ([3]f32{ 520, 380, 260 })[now.level - 1];
    const air = try matter.rush(
        track.gpa,
        now.seed,
        long,
        &.{ .{ 0, low }, .{ long * 0.7, low * 2.2 }, .{ long, low } },
        0.9,
        &.{ .{ 0, 0 }, .{ long * 0.7, 1 }, .{ long, 0 } },
    );
    try track.play(air, 0, 0.1 + 0.025 * now.nth(), 0);
}

// low it nicks, half up it opens, from above it is ripped the whole way down
fn light(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const level = now.level;
    const long = ([3]f32{ 0.1, 0.18, 0.31 })[now.number - 1] * (0.8 + 0.2 * num(level));
    const rip = try hide(gpa, now.seed + now.before, level, long);
    try track.play(try matter.sum(gpa, &.{
        .{ try flank(gpa, level, now.nth() / 2), 0, 0.8 },
        .{ try grist.bite(gpa, now.seed, 3600 - 500 * num(level), 0.012), 0, 0.6 },
        .{ rip, 0.012, 0.85 },
    }), 0, 0.36 + 0.03 * now.nth(), 0);
    if (now.number == 3 or level == 3) try track.play(
        try snaps(gpa, now.seed, 250 - 40 * num(level), 0.16),
        long * 0.8,
        0.24,
        -num(now.before % 3),
    );
}

// a peg driven into leather that is already stretched: each one draws it tighter, it creaks higher
fn stays(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const l = now.level - 1;
    const low = ([3]f32{ 390, 230, 142 })[l];
    const peg = try grist.struck(
        gpa,
        0.09 + 0.03 * num(l),
        &.{
            .{ low * (1 - 0.03 * n), 1, (0.03 + 0.02 * num(l)) * (1.2 - 0.12 * n) },
            .{ low * 2.6, 0.6, 0.02 },
        },
        ([3]f32{ 0.0012, 0.0024, 0.0034 })[l],
    );
    const long = 0.1 + 0.02 * n + 0.03 * num(l);
    const creak = switch (l) {
        0 => try hide(gpa, now.seed, 1, long),
        1 => try grist.grind(
            gpa,
            now.seed,
            long,
            &.{ .{ 0, 190 }, .{ long, 140 } },
            0.5,
            &.{ .{ 610, 1, 0.012 }, .{ 1500, 0.7, 0.008 } },
            &.{ .{ 0, 1 }, .{ long, 0 } },
        ),
        else => try snaps(gpa, now.seed, 118, long),
    };
    try track.play(
        try matter.sum(gpa, &.{ .{ peg, 0, 0.8 }, .{ creak, 0.035, 0.6 } }),
        0,
        0.16 + 0.04 * n,
        0,
    );
}

// stretched as far as it goes
fn loose(track: *Track, now: Cue) Track.Error!void {
    const l = now.level - 1;
    const low = ([3]f32{ 980, 640, 330 })[l];
    const creak = try grist.grind(
        track.gpa,
        now.seed,
        0.24,
        &.{ .{ 0, 120 + 40 * num(2 - l) }, .{ 0.24, 260 } },
        0.4,
        &.{ .{ low, 1, 0.014 + 0.012 * num(l) }, .{ low * 2.3, 0.8, 0.008 } },
        &.{ .{ 0, 0.3 }, .{ 0.22, 1 }, .{ 0.24, 0 } },
    );
    try track.play(creak, 0, 0.18, 0);
}

// five cords, no two alike, the last one takes the hide with it
fn torn(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const more = num(l);
    const opens = try hide(gpa, now.seed, now.level, 0.42 + 0.16 * more);
    const body = try flank(gpa, now.level, 3.5);
    try track.play(grist.press(try matter.sum(gpa, &.{
        .{ body, 0, 1 },
        .{ try snaps(gpa, 1, 150 - 22 * more, 0.34), 0, 0.9 },
        .{ try grist.bite(gpa, 2, 3000, 0.05), 0, 0.7 },
        .{ opens, 0.02, 0.22 },
        .{
            try grist.tear(
                gpa,
                now.seed + 2,
                0.05,
                12 + 5 * l,
                &.{ .{ 420 - 70 * more, 1, 0.03 }, .{ 1300, 1, 0.016 }, .{ 2900, 0.7, 0.007 } },
            ),
            0,
            1,
        },
        .{ try matter.weight(gpa, 118, 42, 0.36), 0, 0.3 },
    }), 3), 0, 1, 0);
    for ([_]f32{ 0.05, 0.13, 0.17, 0.29 }, [_]f32{ 262, 187, 331, 148 }, 0..) |at, hz, k| {
        try track.play(
            try snaps(gpa, 7 + k, hz * (1 - 0.12 * more), 0.2 + 0.04 * more),
            at,
            0.42 - 0.05 * num(k),
            0,
        );
    }
}

fn rises(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const low = ([3]f32{ 610, 380, 205 })[l] * (if (now.number == 2) @as(f32, 0.78) else 1);
    const long = 0.13 + 0.06 * num(l) + 0.04 * now.nth();
    const skin = try grist.grind(
        gpa,
        now.seed + now.number,
        long,
        &.{ .{ 0, 125 }, .{ long * 0.6, 200 }, .{ long, 130 } },
        0.55,
        &.{
            .{ low, 1, 0.012 + 0.012 * num(l) },
            .{ low * 2.7, 0.7, 0.008 },
            .{ 3300, 0.25, 0.004 },
        },
        &.{ .{ 0, 0.2 }, .{ long * 0.6, 1 }, .{ long, 0 } },
    );
    try track.play(skin, 0, 0.08 + 0.04 * now.nth(), 0);
}

fn sinks(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const low = ([3]f32{ 520, 330, 170 })[l];
    const roots = try grist.tear(
        gpa,
        now.seed,
        0.34,
        9 + 6 * l,
        &.{ .{ low, 1, 0.02 + 0.02 * num(l) }, .{ low * 2.8, 0.8, 0.012 } },
    );
    try track.play(roots, 0, 0.24, 0);
}

fn last(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const more = now.more();
    const long = 0.34 + 0.1 * more;
    const rip = try hide(gpa, now.seed, now.level, long);
    try track.play(try matter.sum(gpa, &.{
        .{ try flank(gpa, now.level, 2.2), 0, 0.95 },
        .{ try grist.bite(gpa, 4, 3500, 0.04), 0, 0.7 },
        .{ rip, 0.01, 0.9 },
        .{ try snaps(gpa, 3, 205 - 30 * more, 0.26), long * 0.7, 0.7 },
    }), 0, 0.42, 1);
}

// all of him on it: what is inside gives, then the skin around it
fn fall(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const high = now.nth();
    const more = now.more();
    const ground = try grist.struck(
        gpa,
        0.14 + 0.13 * high,
        &.{ .{ 116 - 11 * high, 1, 0.1 * high }, .{ 207, 0.8, 0.07 * high }, .{ 452, 0.4, 0.04 } },
        0.0035,
    );
    const bones = try grist.tear(
        gpa,
        now.seed + 1,
        0.05 + 0.06 * high,
        3 + 4 * now.number,
        &.{ .{ 410, 1, 0.03 }, .{ 1130, 0.9, 0.02 }, .{ 2700, 0.5, 0.008 } },
    );
    const rip = try hide(gpa, now.seed, now.level, 0.08 + 0.11 * high + 0.05 * more);
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ ground, 0, 1 },
                .{ try grist.bite(gpa, 5, 2500, 0.03), 0, 0.6 },
                .{ bones, 0.008, 0.8 },
                .{ rip, 0.03, 0.25 },
            },
        ),
        0,
        0.4 + 0.2 * high,
        0,
    );
    if (now.number == 3) for (0..now.level) |k| {
        try track.play(
            try snaps(gpa, 20 + k, 176 - 26 * num(k), 0.3),
            0.2 + 0.09 * num(k),
            0.27,
            0,
        );
    };
}

fn rears(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const skin = try grist.grind(
        gpa,
        now.seed,
        0.38,
        &.{ .{ 0, 105 }, .{ 0.25, 170 }, .{ 0.38, 115 } },
        0.6,
        &.{ .{ 330, 1, 0.02 }, .{ 870, 0.8, 0.012 } },
        &.{ .{ 0, 0.2 }, .{ 0.25, 1 }, .{ 0.38, 0 } },
    );
    try track.play(skin, 0, 0.32, -num(now.level));
}

// a slap with the open paw, wet, and what it takes along
fn swat(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const slap = try matter.rush(
        gpa,
        now.seed,
        0.09,
        &.{ .{ 0, 2400 }, .{ 0.09, 700 } },
        0.7,
        &.{ .{ 0, 1 }, .{ 0.02, 0.5 }, .{ 0.09, 0 } },
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ try flank(gpa, now.level, 3), 0, 1 },
                .{ slap, 0, 0.7 },
                .{ try hide(gpa, now.seed, now.level, 0.16), 0.06, 0.6 },
            },
        ),
        0,
        0.44,
        -1.5 * num(now.before % 2),
    );
}
