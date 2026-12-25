//! jaw b, rust: it groans open, falls shut like a cellar door: a hinge, a bolt, an iron gate

const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;
const Mode = matter.Mode;

const rows = [_]words.Row{
    .{ .label = "swing", .say = swing, .number = 1, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "bites1", .say = bites, .number = 1, .seconds = &.{ 0.13, 0.13, 0.13 } },
    .{ .label = "bites2", .say = bites, .number = 2, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "bites3", .say = bites, .number = 3, .seconds = &.{ 0.20, 0.20, 0.20 } },
    .{ .label = "winds1", .say = winds, .number = 1, .seconds = &.{ 0.22, 0.22, 0.25 } },
    .{ .label = "winds2", .say = winds, .number = 2, .seconds = &.{ 0.26, 0.26, 0.29 } },
    .{ .label = "winds3", .say = winds, .number = 3, .seconds = &.{ 0.30, 0.30, 0.34 } },
    .{ .label = "lets1", .say = lets, .number = 1, .seconds = &.{ 0.22, 0.22, 0.22 } },
    .{ .label = "lets2", .say = lets, .number = 2, .seconds = &.{ 0.28, 0.28, 0.28 } },
    .{ .label = "lets3", .say = lets, .number = 3, .seconds = &.{ 0.34, 0.34, 0.34 } },
    .{ .label = "strikes", .say = strikes, .number = 1, .seconds = &.{ 0.11, 0.11, 0.11 } },
    .{ .label = "digs", .say = digs, .number = 1, .seconds = &.{ 0.33, 0.34, 0.34 } },
    .{ .label = "leaps1", .say = leaps, .number = 1, .seconds = &.{ 0.40, 0.40, 0.40 } },
    .{ .label = "leaps2", .say = leaps, .number = 2, .seconds = &.{ 0.40, 0.40, 0.40 } },
    .{ .label = "leaps3", .say = leaps, .number = 3, .seconds = &.{ 0.40, 0.40, 0.40 } },
    .{ .label = "snaps1", .say = snaps, .number = 1, .seconds = &.{ 0.58, 0.58, 0.81 } },
    .{ .label = "snaps2", .say = snaps, .number = 2, .seconds = &.{ 0.73, 0.73, 0.86 } },
    .{ .label = "snaps3", .say = snaps, .number = 3, .seconds = &.{ 0.88, 0.88, 0.91 } },
};
pub const sounds = words.sounds("jaw", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub const plate = [3][]const Mode{
    &.{ .{ 531, 1, 0.03 }, .{ 1270, 0.6, 0.015 } },
    &.{ .{ 287, 1, 0.05 }, .{ 713, 0.8, 0.03 }, .{ 1690, 0.4, 0.012 } },
    &.{ .{ 119, 1, 0.12 }, .{ 283, 1, 0.07 }, .{ 661, 0.6, 0.04 }, .{ 1480, 0.4, 0.014 } },
};

// rust over rust: stick, slip, stick; `strain` how hard it is held
pub fn groan(gpa: Gpa, now: Cue, seed: usize, long: f32, strain: f32) !Samples {
    const slow = 105 + 24 * strain;
    const low = now.of(.{ 620, 330, 178 }) * (1 - 0.04 * strain);
    return grist.grind(
        gpa,
        seed,
        long,
        &.{ .{ 0, slow }, .{ long * 0.7, slow * 1.9 }, .{ long, slow * 1.2 } },
        0.65,
        &.{ .{ low, 1, 0.03 }, .{ low * 1.73, 0.8, 0.02 }, .{ low * 4.1, 0.6, 0.008 } },
        &.{ .{ 0, 0.3 }, .{ long * 0.75, 1 }, .{ long, 0 } },
    );
}

pub fn flakes(gpa: Gpa, seed: usize, long: f32) !Samples {
    return matter.pieces(
        gpa,
        seed,
        long,
        &.{ .{ 0, 170 }, .{ long, 15 } },
        1300,
        4200,
        0.006,
        &.{ .{ 0, 1 }, .{ long, 0.1 } },
    );
}

pub fn door(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const shut = try grist.struck(gpa, 0.2 + 0.1 * heavy, plate[now.level - 1], 0.0022);
    const behind = try grist.struck(
        gpa,
        0.2 + 0.1 * heavy,
        &.{ .{ 138 - 12 * heavy, 1, 0.1 + 0.04 * heavy }, .{ 243, 0.7, 0.07 } },
        0.004,
    );
    return matter.sum(
        gpa,
        &.{
            .{ shut, 0, 1 },
            .{ shut, now.of(.{ 0.05, 0.012, 0.03 }), now.of(.{ 0.7, 0.4, 0.6 }) },
            .{ behind, 0, 0.45 },
            .{ try flakes(gpa, now.seed, 0.12 + 0.05 * heavy), 0.002, 0.7 },
        },
    );
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    try track.play(try groan(track.gpa, now, now.seed, 0.12, 1), 0, 0.09, 0);
}

fn bites(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    try track.play(
        try door(track.gpa, now, 0.4 * n),
        0,
        0.34 + 0.05 * n,
        ([3]f32{ 0, 2, -2 })[now.number - 1],
    );
}

fn winds(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const long = 0.13 + 0.04 * n;
    const falls_in = try grist.struck(track.gpa, 0.14, plate[now.level - 1], 0.0014);
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{ try groan(track.gpa, now, now.seed, long, n * 1.6), 0, 0.8 },
                .{ falls_in, long - 0.01, 0.8 },
                .{ try flakes(track.gpa, now.seed, long + 0.08), 0, 0.4 },
            },
        ),
        0,
        0.24 + 0.05 * n,
        0,
    );
}

// it breaks loose all at once
fn lets(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const loose = try grist.tear(gpa, now.seed, 0.045, 5, plate[now.level - 1]);
    const slides = try groan(gpa, now, now.seed + 1, 0.12 + 0.06 * now.nth(), 2 + now.nth());
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{ loose, 0, 0.9 },
                .{ slides, 0.04, 0.6 },
                .{ try flakes(gpa, 3, 0.2), 0.03, 0.5 },
            },
        ),
        0,
        0.23,
        0,
    );
}

fn strikes(track: *Track, now: Cue) Track.Error!void {
    const scrapes = try groan(track.gpa, now, now.seed, 0.12, 3);
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ try door(track.gpa, now, 0.3), 0, 1 }, .{ scrapes, 0.01, 0.7 } },
        ),
        0,
        0.27,
        3.5 - num(now.before % 4),
    );
}

fn digs(track: *Track, now: Cue) Track.Error!void {
    try track.play(try groan(track.gpa, now, now.seed, 0.3, 0), 0, 0.27, -2);
}

fn leaps(track: *Track, now: Cue) Track.Error!void {
    try lets(track, now);
    try track.play(try groan(track.gpa, now, now.seed + 9, 0.34, 2), 0.08, 0.13, 1);
}

// it falls shut: a dull, short, dead blow with a room behind it, and dust of rust for a while
fn snaps(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const l = now.more();
    const vault = try matter.hollow(gpa, try door(gpa, now, 2), 2 + 3 * l, 0.6, 0.12 + 0.16 * l);
    const all = try matter.sum(
        gpa,
        &.{
            .{ vault, 0, 1 },
            .{ try matter.weight(gpa, 104, 40, 0.3 + 0.08 * n), 0, 0.25 + 0.1 * n },
            .{ try grist.bite(gpa, 7, 2500, 0.03), 0, 0.6 },
        },
    );
    try track.play(grist.press(all, 1.3 + 0.6 * n), 0, 0.8 + 0.066 * n, 1.5 - n);
    try track.play(try flakes(gpa, now.seed + 4, 0.3 + 0.14 * n), 0.1, 0.22, -2);
    try track.play(try groan(gpa, now, now.seed + 6, 0.26, 0), 0.24, 0.16, -3);
}
