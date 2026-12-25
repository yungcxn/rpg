//! the werewolf's change, hide and joints: he comes out of too small a skin, back it empties

const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "bends", .say = bends, .number = 1, .seconds = &.{ 0.09, 0.26, 0.26 } },
    .{ .label = "cramps1", .say = cramps, .number = 1, .seconds = &.{ 0.11, 0.11, 0.11 } },
    .{ .label = "cramps2", .say = cramps, .number = 2, .seconds = &.{ 0.20, 0.20, 0.20 } },
    .{ .label = "cramps3", .say = cramps, .number = 3, .seconds = &.{ 0.32, 0.32, 0.32 } },
    .{ .label = "bursts", .say = bursts, .number = 1, .seconds = &.{ 0.28, 0.36, 0.47 } },
    .{ .label = "lands", .say = lands, .number = 1, .seconds = &.{ 0.46, 0.46, 0.46 } },
    .{ .label = "roars", .say = roars, .number = 1, .seconds = &.{ 0.31, 0.44, 0.64 } },
    .{ .label = "lies", .say = lies, .number = 1, .seconds = &.{ 0.20, 0.20, 0.20 } },
    .{ .label = "opens", .say = opens, .number = 1, .seconds = &.{ 0.32, 0.40, 0.52 } },
    .{ .label = "leaves", .say = leaves, .number = 1, .seconds = &.{ 0.30, 0.30, 0.30 } },
    .{ .label = "tears1", .say = tears, .number = 1, .seconds = &.{ 0, 0.42, 0.42 } },
    .{ .label = "tears2", .say = tears, .number = 2, .seconds = &.{ 0, 0, 0.50 } },
    .{ .label = "sheds", .say = sheds, .number = 1, .seconds = &.{ 0, 0, 0.65 } },
};
pub const sounds = words.sounds("change", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

fn joint(gpa: Gpa, now: Cue, seed: usize, size: f32) !Samples {
    const low = now.of(.{ 560, 420, 300 }) / size;
    const crack = try grist.struck(
        gpa,
        0.1,
        &.{ .{ low, 1, 0.026 }, .{ low * 2.7, 0.9, 0.012 }, .{ 3300, 0.5, 0.005 } },
        0.0004,
    );
    return matter.sum(
        gpa,
        &.{
            .{ crack, 0, 1 },
            .{ try grist.bite(gpa, seed, 3000, 0.007), 0, 0.5 },
            .{ crack, 0.017 + 0.004 * num(seed % 3), 0.4 },
        },
    );
}

fn skin(gpa: Gpa, now: Cue, seed: usize, long: f32, cracks: usize) !Samples {
    const low = now.of(.{ 880, 610, 420 });
    const goes = try grist.tear(
        gpa,
        seed,
        long,
        cracks,
        &.{ .{ low, 1, 0.013 }, .{ low * 2.3, 0.9, 0.008 }, .{ 3500, 0.6, 0.004 } },
    );
    const wet = try matter.pieces(
        gpa,
        seed + 1,
        long + 0.1,
        &.{ .{ 0, 260 }, .{ long, 60 } },
        330,
        1500,
        0.011,
        &.{ .{ 0, 0.5 }, .{ long * 0.6, 1 }, .{ long + 0.1, 0 } },
    );
    return matter.sum(gpa, &.{ .{ goes, 0, 1 }, .{ wet, 0.01, 0.5 } });
}

fn mass(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const low = now.of(.{ 236, 154, 98 });
    return grist.struck(
        gpa,
        0.14 + 0.1 * heavy,
        &.{
            .{ low, 1, 0.06 + 0.05 * heavy },
            .{ low * 1.8, 0.7, 0.05 },
            .{ low * 4.3, 0.8, 0.022 },
            .{ low * 9.5, 0.6, 0.009 },
        },
        0.003,
    );
}

fn bends(track: *Track, now: Cue) Track.Error!void {
    // 1 a neck that cracks, 2 a back that creaks, 3 both, slow, from deep inside
    if (now.level != 2) try track.play(try joint(track.gpa, now, 1, 0.7), 0.05, 0.2, 0);
    if (now.level == 1) return;
    const creaks = try grist.grind(
        track.gpa,
        now.seed,
        0.26,
        &.{ .{ 0, 120 }, .{ 0.26, 200 } },
        0.7,
        &.{ .{ now.of(.{ 720, 720, 340 }), 1, 0.012 }, .{ 1900, 0.7, 0.006 } },
        &.{ .{ 0, 0.2 }, .{ 0.2, 1 }, .{ 0.26, 0 } },
    );
    try track.play(creaks, 0, 0.17, 0);
}

// each one a bigger joint, and more of them
fn cramps(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    for (0..now.number + 1) |k| try track.play(
        try joint(track.gpa, now, now.seed + k, 0.8 + 0.2 * n),
        0.055 * num(k) + 0.012 * num(k * k),
        0.25 + 0.06 * n - 0.04 * num(k),
        -1.5 * num(k),
    );
    try track.play(try mass(track.gpa, now, 0.2 * n), 0, 0.1 + 0.03 * n, 0);
}

fn tears(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{ try skin(track.gpa, now, now.seed, 0.26 + 0.05 * n, 22 + 5 * now.level), 0, 1 },
                .{ try mass(track.gpa, now, 0.6), 0, 0.7 },
                .{ try joint(track.gpa, now, 7, 1.4), 0, 0.8 },
            },
        ),
        0,
        0.8,
        -n,
    );
}

// the whole back at once, and what was under it pushes
fn bursts(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    try track.play(
        try matter.sum(
            gpa,
            &.{
                .{
                    try skin(
                        gpa,
                        now,
                        now.seed + 5,
                        now.of(.{ 0.16, 0.24, 0.34 }),
                        16 + 8 * now.level,
                    ),
                    0,
                    1,
                },
                .{ try mass(gpa, now, 1.2), 0, 0.8 },
                .{ try joint(gpa, now, 4, 1.8), 0, 0.9 },
            },
        ),
        0,
        0.66,
        -1,
    );
}

// four paws and all of him
fn lands(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const all = try matter.sum(
        gpa,
        &.{
            .{ try mass(gpa, now, 2.2), 0, 1 },
            .{ try mass(gpa, now, 1), 0.05, 0.6 },
            .{ try matter.weight(gpa, 112, 40, 0.4), 0, 0.5 },
            .{ try skin(gpa, now, 3, 0.16, 14), 0.02, 0.5 },
            .{ try grist.bite(gpa, 1, 2500, 0.02), 0, 0.5 },
        },
    );
    try track.play(grist.press(all, 2), 0, 1, 0);
    try track.play(
        try matter.pieces(
            gpa,
            now.seed,
            0.4,
            &.{ .{ 0, 40 }, .{ 0.4, 8 } },
            350,
            1700,
            0.02,
            &.{ .{ 0, 1 }, .{ 0.4, 0.1 } },
        ),
        0.12,
        0.26,
        0,
    );
}

// the last joint falls into place, along the whole back
fn roars(track: *Track, now: Cue) Track.Error!void {
    // two or three, no two gaps alike, the last one heavy
    const when = [3][]const f32{ &.{ 0, 0.21 }, &.{ 0, 0.09, 0.34 }, &.{ 0, 0.16, 0.23, 0.55 } };
    const each = when[now.level - 1];
    for (each, 0..) |at, k| {
        const heavy = k + 1 == each.len;
        try track.play(
            try joint(track.gpa, now, k, if (heavy) 1.9 else 1 + 0.2 * num(k * 3 % 2)),
            at,
            if (heavy) 0.55 else 0.3,
            0,
        );
        if (heavy) try track.play(try mass(track.gpa, now, 0.9), at, 0.34, 0);
    }
}

fn sheds(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try skin(track.gpa, now, now.seed, now.of(.{ 0.08, 0.15, 0.26 }), 8 + 6 * now.level),
        0,
        0.42,
        2,
    );
    const flaps = try matter.rush(
        track.gpa,
        now.seed,
        0.12,
        &.{ .{ 0, 1500 }, .{ 0.12, 600 } },
        0.9,
        &.{ .{ 0, 1 }, .{ 0.12, 0 } },
    );
    for (0..now.level) |k| try track.play(
        flaps,
        0.2 + (0.11 + 0.03 * num(k)) * num(k),
        0.18 - 0.04 * num(k),
        0,
    );
}

fn lies(track: *Track, now: Cue) Track.Error!void {
    try track.play(try mass(track.gpa, now, 1), 0, 0.27, 0);
    try track.play(try joint(track.gpa, now, 2, 1.5), 0.16, 0.2, 0);
}

// the hide opens along the back, slow, and he comes out of it
fn opens(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try skin(track.gpa, now, now.seed, now.of(.{ 0.24, 0.34, 0.46 }), 9 + 4 * now.level),
        0,
        0.4,
        1,
    );
}

// it is empty: only fur that falls
fn leaves(track: *Track, now: Cue) Track.Error!void {
    const falls = try matter.rush(
        track.gpa,
        now.seed,
        0.32,
        &.{ .{ 0, now.of(.{ 2300, 1500, 900 }) }, .{ 0.32, now.of(.{ 700, 480, 300 }) } },
        0.9,
        &.{ .{ 0, 0.4 }, .{ 0.05, 1 }, .{ 0.32, 0 } },
    );
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ falls, 0, 0.8 }, .{ try mass(track.gpa, now, 0.2), 0.12, 0.6 } },
        ),
        0,
        0.22,
        0,
    );
}
