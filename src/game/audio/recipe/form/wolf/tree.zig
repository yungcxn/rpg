//! the werewolf's tree, hollow: a blow booms in it, wind stands in it, its leaves are paper

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;

const rows = [_]words.Row{
    .{ .label = "swing", .say = swing, .number = 1, .seconds = &.{ 0.16, 0.19, 0.26 } },
    .{ .label = "pounds1", .say = pounds, .number = 1, .seconds = &.{ 0.35, 0.37, 0.65 } },
    .{ .label = "pounds2", .say = pounds, .number = 2, .seconds = &.{ 0.40, 0.42, 0.65 } },
    .{ .label = "pounds3", .say = pounds, .number = 3, .seconds = &.{ 0.51, 0.54, 0.65 } },
    .{ .label = "loads1", .say = loads, .number = 1, .seconds = &.{ 0.27, 0.27, 0.27 } },
    .{ .label = "loads2", .say = loads, .number = 2, .seconds = &.{ 0.27, 0.27, 0.27 } },
    .{ .label = "loads3", .say = loads, .number = 3, .seconds = &.{ 0.27, 0.27, 0.27 } },
    .{ .label = "plants", .say = plants, .number = 1, .seconds = &.{ 0.84, 0.84, 0.89 } },
    .{ .label = "shoves", .say = shoves, .number = 1, .seconds = &.{ 0.10, 0.12, 0.19 } },
    .{ .label = "falls", .say = falls, .number = 1, .seconds = &.{ 0.42, 0.42, 0.45 } },
    .{ .label = "lands", .say = lands, .number = 1, .seconds = &.{ 0.96, 0.96, 0.96 } },
    .{ .label = "clods", .say = clods, .number = 1, .seconds = &.{ 0.23, 0.33, 0.43 } },
    .{ .label = "takes", .say = takes, .number = 1, .seconds = &.{ 0.30, 0.30, 0.45 } },
    .{ .label = "rolls", .say = rolls, .number = 1, .seconds = &.{ 0.99, 1.00, 0.99 } },
    .{ .label = "climbs1", .say = climbs, .number = 1, .seconds = &.{ 0.18, 0.18, 0.20 } },
    .{ .label = "climbs2", .say = climbs, .number = 2, .seconds = &.{ 0.17, 0.17, 0.18 } },
    .{ .label = "climbs3", .say = climbs, .number = 3, .seconds = &.{ 0.15, 0.15, 0.17 } },
    .{ .label = "ploughs2", .say = ploughs, .number = 2, .seconds = &.{ 0.38, 0.41, 0.43 } },
};
pub const sounds = words.sounds("tree", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub fn boom(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const low = now.of(.{ 236, 143, 88 });
    const skin = try grist.struck(
        gpa,
        0.2 + 0.14 * heavy,
        &.{
            .{ low, 0.8, 0.09 + 0.07 * heavy },
            .{ low * 2.13, 0.8, 0.07 },
            .{ low * 5.9, 0.9, 0.03 },
            .{ low * 13, 0.4, 0.008 },
        },
        0.0018,
    );
    const inside = try matter.hollow(
        gpa,
        skin,
        now.of(.{ 0.35, 0.8, 1.7 }),
        0.7,
        0.08 + 0.05 * heavy,
    );
    return grist.press(
        try matter.sum(
            gpa,
            &.{ .{ inside, 0, 1 }, .{ try grist.bite(gpa, now.seed, 2500, 0.012), 0, 0.6 } },
        ),
        1.6,
    );
}

pub fn leaves(gpa: Gpa, seed: usize, long: f32, most: f32) !Samples {
    const paper = try matter.pieces(
        gpa,
        seed,
        long,
        &.{ .{ 0, most * 0.3 }, .{ long * 0.25, most * 0.36 }, .{ long, most * 0.03 } },
        1100,
        4400,
        0.009,
        &.{ .{ 0, 0.5 }, .{ long * 0.3, 1 }, .{ long, 0.1 } },
    );
    const brush = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 2600 }, .{ long * 0.3, 3700 }, .{ long, 2100 } },
        0.8,
        &.{ .{ 0, 0.2 }, .{ long * 0.3, 1 }, .{ long, 0 } },
    );
    return matter.sum(gpa, &.{ .{ paper, 0, 0.9 }, .{ brush, 0, 0.1 } });
}

// a crow leaves: three beats, heavy, further each time
pub fn crow(track: *Track, now: Cue, at: f32, share: f32) !void {
    for (0..4) |k| {
        const beat = try matter.rush(
            track.gpa,
            now.seed + k,
            0.085,
            &.{ .{ 0, 1050 }, .{ 0.085, 420 } },
            0.8,
            &.{ .{ 0, 0.3 }, .{ 0.02, 1 }, .{ 0.085, 0 } },
        );
        try track.play(
            beat,
            at + 0.125 * num(k) + 0.008 * num(k * k),
            share * (1 - 0.2 * num(k)),
            0,
        );
    }
}

// a rope over a bough: it turns, it stops
pub fn rope(gpa: Gpa, seed: usize, long: f32) !Samples {
    return grist.grind(
        gpa,
        seed,
        long,
        &.{ .{ 0, 110 }, .{ long * 0.5, 155 }, .{ long, 108 } },
        0.7,
        &.{ .{ 590, 1, 0.012 }, .{ 1330, 0.7, 0.007 } },
        &.{ .{ 0, 0 }, .{ long * 0.5, 1 }, .{ long, 0 } },
    );
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    // air over an open trunk
    const long = now.of(.{ 0.16, 0.2, 0.26 });
    const low = now.of(.{ 236, 143, 88 }) * 2;
    const blows = try matter.rush(
        track.gpa,
        now.seed,
        long,
        &.{ .{ 0, low }, .{ long, low * 1.25 } },
        5,
        &.{ .{ 0, 0 }, .{ long * 0.8, 1 }, .{ long, 0 } },
    );
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ blows, 0, 0.7 }, .{ try leaves(track.gpa, now.seed, long, 160), 0, 0.5 } },
        ),
        0,
        0.2,
        0,
    );
}

fn pounds(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    try track.play(try boom(track.gpa, now, 0.5 * n), 0, 0.54 + 0.08 * n, 3 - 2 * n);
    if (now.number > 1) try track.play(
        try grist.tear(
            track.gpa,
            now.seed,
            0.03 * n,
            4 * now.number,
            &.{ .{ 610, 1, 0.03 }, .{ 1700, 0.9, 0.014 }, .{ 3200, 0.5, 0.006 } },
        ),
        0,
        0.2 + 0.05 * n,
        0,
    );
    try track.play(
        try leaves(track.gpa, now.seed, 0.26 + 0.06 * n, 220),
        0.05,
        0.2,
        -num(now.level),
    );
    if (now.level == 3) try crow(track, now, 0.12, 0.2);
}

fn ploughs(track: *Track, now: Cue) Track.Error!void {
    const sweeps = try leaves(track.gpa, now.seed + 1, 0.42, 420);
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ try boom(track.gpa, now, 0.3), 0, 0.9 }, .{ sweeps, 0, 0.8 } },
        ),
        0,
        0.54,
        2 - num(now.level),
    );
}

// earth fills the hollow: the same knock, closer to shut each time
fn loads(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const low = now.of(.{ 236, 143, 88 }) * (0.9 + 0.55 * n);
    const fills = try grist.struck(
        track.gpa,
        0.2,
        &.{ .{ low, 1, 0.15 - 0.03 * n }, .{ low * 2.4, 0.6, 0.05 } },
        0.003,
    );
    const trickles = try matter.pieces(
        track.gpa,
        now.seed,
        0.24,
        &.{ .{ 0, 120 }, .{ 0.24, 20 } },
        700,
        2600,
        0.008,
        &.{ .{ 0, 1 }, .{ 0.24, 0.1 } },
    );
    try track.play(
        try matter.sum(track.gpa, &.{ .{ fills, 0, 0.8 }, .{ trickles, 0.04, 0.5 } }),
        0,
        0.2 + 0.05 * n,
        0,
    );
}

fn plants(track: *Track, now: Cue) Track.Error!void {
    try track.play(try boom(track.gpa, now, 2), 0, 0.42, -1);
    try track.play(try leaves(track.gpa, now.seed, 0.7, 260), 0.08, 0.26, -2);
    if (now.level == 3) {
        try crow(track, now, 0.16, 0.26);
        try track.play(try rope(track.gpa, now.seed, 0.5), 0.4, 0.17, 0);
    }
}

fn shoves(track: *Track, now: Cue) Track.Error!void {
    try track.play(try boom(track.gpa, now, 0.6), 0, 0.5, 3);
}

// a groan out of the hollow, like a door in an empty house, and the crown begins to rush
fn falls(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    // from the push to the ground, the middle of what the loads take
    const long = 0.42;
    const low = now.of(.{ 330, 205, 128 });
    const door = try grist.grind(
        gpa,
        now.seed,
        long * 0.85,
        &.{ .{ 0, 108 }, .{ long * 0.6, 185 }, .{ long * 0.85, 140 } },
        0.35,
        &.{ .{ low, 1, 0.05 }, .{ low * 2.7, 0.9, 0.025 }, .{ low * 6.1, 0.5, 0.01 } },
        &.{ .{ 0, 0.3 }, .{ long * 0.6, 1 }, .{ long * 0.85, 0 } },
    );
    const rushes = try matter.rush(
        gpa,
        now.seed,
        long,
        &.{ .{ 0, 1300 }, .{ long, 3300 } },
        0.8,
        &.{ .{ 0, 0 }, .{ long * 0.95, 1 }, .{ long, 0 } },
    );
    try track.play(try matter.hollow(gpa, door, now.of(.{ 0.4, 0.9, 1.8 }), 0.6, 0.1), 0, 0.17, 0);
    try track.play(rushes, 0, 0.09, 0);
}

fn lands(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.more();
    const breaks = try grist.tear(
        gpa,
        now.seed,
        0.12 + 0.05 * l,
        14 + 7 * now.level,
        &.{ .{ 420, 1, 0.035 }, .{ 1130, 1, 0.02 }, .{ 2700, 0.6, 0.008 } },
    );
    const all = try matter.sum(
        gpa,
        &.{
            .{ try boom(gpa, now, 3), 0, 1 },
            .{ breaks, 0, 0.8 },
            .{ try matter.weight(gpa, 100, 38, 0.4), 0, 0.4 },
        },
    );
    try track.play(grist.press(all, 2), 0, 1, 0);
    try track.play(try leaves(gpa, now.seed, 0.9, 420), 0.04, 0.42, -1.5);
    if (now.level == 3) try crow(track, now, 0.2, 0.3);
}

fn clods(track: *Track, now: Cue) Track.Error!void {
    for (0..1 + now.level) |k| {
        const knock = try grist.struck(
            track.gpa,
            0.14,
            &.{ .{ 190 + 37 * num(k * 3 % 4), 1, 0.05 }, .{ 520, 0.7, 0.025 } },
            0.0035,
        );
        try track.play(
            try matter.sum(
                track.gpa,
                &.{
                    .{ knock, 0, 0.9 },
                    .{ try leaves(track.gpa, now.seed + k, 0.14, 200), 0, 0.4 },
                },
            ),
            0.1 * num(k),
            0.3,
            0,
        );
    }
}

fn takes(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{ try boom(track.gpa, now, 0.1), 0, 0.6 },
                .{ try leaves(track.gpa, now.seed, 0.36, 300), 0.03, 0.7 },
            },
        ),
        0,
        0.3,
        2,
    );
    if (now.level == 3) try track.play(try rope(track.gpa, now.seed, 0.36), 0.12, 0.18, 1);
}

// a barrel that rolls: a low hum that turns, a lid that knocks
fn rolls(track: *Track, now: Cue) Track.Error!void {
    // system/weapon/Tree/din.zig starts it over a little before it ends
    const until = 1.0;
    const low = now.of(.{ 330, 215, 140 });
    const turn = now.of(.{ 0.2, 0.28, 0.36 });
    const hums = try matter.rush(
        track.gpa,
        now.seed,
        until,
        &.{ .{ 0, low }, .{ until, low * 1.1 } },
        3,
        &.{ .{ 0, 0 }, .{ 0.2, 1 }, .{ until - 0.1, 1 }, .{ until, 0 } },
    );
    for (hums, 0..) |*sample, i| {
        sample.* *= 0.6 + 0.4 * @sin(std.math.tau * signal.seconds_at(i) / turn);
    }
    try track.play(hums, 0, 0.3, 0);
    var at: f32 = 0;
    while (at < until) : (at += turn) try track.play(try boom(track.gpa, now, 0.05), at, 0.2, 1);
}

fn climbs(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{ try boom(track.gpa, now, 0.1), 0, 0.8 },
                .{ try leaves(track.gpa, now.seed, 0.2, 200), 0.02, 0.5 },
            },
        ),
        0,
        0.27 + 0.05 * now.nth(),
        1.6 * now.nth(),
    );
}
