//! his night heard, cold before it is dark: 1 rime on grass, 2 a pond's skin, 3 a lake that groans

const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;
const Mode = matter.Mode;

const rows = [_]words.Row{
    .{ .label = "swing", .say = swing, .number = 1, .seconds = &.{ 0.12, 0.13, 0.15 } },
    .{ .label = "rakes1", .say = rakes, .number = 1, .seconds = &.{ 0.35, 0.35, 0.35 } },
    .{ .label = "rakes2", .say = rakes, .number = 2, .seconds = &.{ 0.41, 0.41, 0.41 } },
    .{ .label = "rakes3", .say = rakes, .number = 3, .seconds = &.{ 0.45, 0.45, 0.45 } },
    .{ .label = "drags", .say = drags, .number = 1, .seconds = &.{ 1.57, 1.57, 1.57 } },
    .{ .label = "passes", .say = passes, .number = 1, .seconds = &.{ 0.08, 0.10, 0.18 } },
    .{ .label = "stops", .say = stops, .number = 1, .seconds = &.{ 0.10, 0.12, 0.20 } },
    .{ .label = "calls", .say = calls, .number = 1, .seconds = &.{ 0.32, 0.32, 0.32 } },
    .{ .label = "stands", .say = stands, .number = 1, .seconds = &.{ 0.19, 0.28, 0.41 } },
    .{ .label = "closes", .say = closes, .number = 1, .seconds = &.{ 0.56, 0.79, 1.00 } },
    .{ .label = "gathers1", .say = gathers, .number = 1, .seconds = &.{ 0.33, 0.33, 0.32 } },
    .{ .label = "gathers2", .say = gathers, .number = 2, .seconds = &.{ 0.38, 0.38, 0.38 } },
    .{ .label = "gathers3", .say = gathers, .number = 3, .seconds = &.{ 0.43, 0.43, 0.42 } },
    .{ .label = "throws", .say = throws, .number = 1, .seconds = &.{ 0.64, 0.64, 0.64 } },
};
pub const sounds = words.sounds("night", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub const ice = [3][]const Mode{
    &.{ .{ 1730, 1, 0.02 }, .{ 3260, 0.7, 0.012 }, .{ 860, 0.4, 0.02 } },
    &.{ .{ 690, 1, 0.05 }, .{ 1490, 0.9, 0.035 }, .{ 3420, 0.5, 0.014 } },
    &.{ .{ 208, 1, 0.16 }, .{ 547, 0.9, 0.09 }, .{ 1310, 0.7, 0.05 }, .{ 2900, 0.4, 0.02 } },
};

pub fn cracks(gpa: Gpa, seed: usize, level: usize, long: f32, count: usize) !Samples {
    return grist.tear(gpa, seed, long, count, ice[level - 1]);
}

// splinters that fall and lie still at once
fn falls(gpa: Gpa, seed: usize, long: f32, low: f32) !Samples {
    return matter.pieces(
        gpa,
        seed,
        long,
        &.{ .{ 0, 130 }, .{ long, 12 } },
        low,
        low * 3.1,
        0.013,
        &.{ .{ 0, 1 }, .{ long, 0.1 } },
    );
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    const air = try matter.rush(
        track.gpa,
        now.seed,
        0.12,
        &.{ .{ 0, 1700 }, .{ 0.12, 3300 } },
        1.4,
        &.{ .{ 0, 0 }, .{ 0.08, 1 }, .{ 0.12, 0 } },
    );
    try track.play(air, 0, 0.1, -2 * now.more());
}

fn rakes(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const hit = try grist.struck(gpa, 0.26, ice[now.level - 1], 0.0005);
    const flesh = try grist.struck(
        gpa,
        0.12,
        &.{ .{ 176 - 14 * n, 1, 0.07 }, .{ 390, 0.6, 0.03 } },
        0.002,
    );
    const runs = try cracks(gpa, now.seed, now.level, 0.07 + 0.04 * n, 5 + 4 * now.number);
    try track.play(
        try matter.sum(gpa, &.{ .{ hit, 0, 0.7 }, .{ flesh, 0, 0.7 }, .{ runs, 0.012, 0.7 } }),
        0,
        0.4 + 0.08 * n,
        -1.4 * num(now.before % 3),
    );
    try track.play(
        try falls(gpa, now.seed + 1, 0.2 + 0.05 * n, now.of(.{ 1500, 850, 420 })),
        0.12,
        0.17,
        0,
    );
}

// frost runs along behind him: it ticks under every stride, near and further off
fn drags(track: *Track, now: Cue) Track.Error!void {
    const long = 1.6;
    const low = now.of(.{ 1500, 700, 330 });
    const grows = try matter.pieces(
        track.gpa,
        now.seed,
        long,
        &.{ .{ 0, 30 }, .{ long * 0.5, 75 }, .{ long, 40 } },
        low,
        low * 3,
        0.012,
        &.{ .{ 0, 0.4 }, .{ long * 0.5, 1 }, .{ long, 0.2 } },
    );
    try track.play(grows, 0, 0.26, 0);
}

fn passes(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const flesh = try grist.struck(
        gpa,
        0.14,
        &.{ .{ now.of(.{ 230, 166, 118 }), 1, 0.08 }, .{ now.of(.{ 760, 420, 270 }), 0.7, 0.04 } },
        0.002,
    );
    try track.play(
        try matter.sum(
            gpa,
            &.{ .{ flesh, 0, 0.9 }, .{ try cracks(gpa, now.seed, now.level, 0.06, 6), 0, 0.7 } },
        ),
        0,
        0.44,
        0,
    );
}

fn stops(track: *Track, now: Cue) Track.Error!void {
    try track.play(try cracks(track.gpa, now.seed, now.level, 0.09, 4), 0, 0.2, 0);
}

// it tightens: the ice complains, slow, from under them
fn calls(track: *Track, now: Cue) Track.Error!void {
    const low = now.of(.{ 760, 390, 167 });
    const groans = try grist.grind(
        track.gpa,
        now.seed,
        0.32,
        &.{ .{ 0, 120 }, .{ 0.32, 230 } },
        0.6,
        &.{ .{ low, 1, 0.05 }, .{ low * 2.3, 0.8, 0.03 } },
        &.{ .{ 0, 0.2 }, .{ 0.3, 1 }, .{ 0.32, 0 } },
    );
    const fine = try cracks(track.gpa, now.seed, 1, 0.3, 9);
    try track.play(
        try matter.sum(track.gpa, &.{ .{ groans, 0, 0.8 }, .{ fine, 0, 0.5 } }),
        0,
        0.26,
        0,
    );
}

// spikes come up one by one, each out of its own crack
fn stands(track: *Track, now: Cue) Track.Error!void {
    for (0..3 + 2 * now.level) |k| {
        const one = try cracks(track.gpa, now.seed + k, now.level, 0.03, 3);
        try track.play(one, 0.033 * num(k) + 0.009 * num(k * 3 % 4), 0.25, 3 - num(k * 5 % 7));
    }
}

fn closes(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.more();
    const breaks = try cracks(gpa, now.seed, now.level, 0.05 + 0.06 * l, 12 + 9 * now.level);
    const slab = try grist.struck(
        gpa,
        0.4 + 0.15 * l,
        &.{
            .{ 122 - 15 * l, 1, 0.2 + 0.08 * l },
            .{ 331, 0.9, 0.13 },
            .{ 876, 0.8, 0.07 },
            .{ 2300, 0.6, 0.03 },
        },
        0.0005,
    );
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ slab, 0, 1 },
                    .{ breaks, 0, 0.8 },
                    .{ try grist.bite(gpa, 1, 3700, 0.04), 0, 0.6 },
                },
            ),
            1.8,
        ),
        0,
        0.92,
        0,
    );
    try track.play(
        try falls(gpa, now.seed + 2, 0.5 + 0.2 * l, now.of(.{ 1100, 620, 300 })),
        0.12,
        0.4,
        0,
    );
}

// his arms freeze over: each stage one layer more, thicker, so lower and longer
fn gathers(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const low = now.of(.{ 2100, 1250, 760 }) - now.of(.{ 480, 310, 190 }) * n;
    const layer = try grist.grind(
        track.gpa,
        now.seed,
        0.2 + 0.05 * n,
        &.{ .{ 0, 320 - 40 * n }, .{ 0.2 + 0.05 * n, 150 } },
        0.7,
        &.{ .{ low, 1, 0.02 + 0.015 * n }, .{ low * 2.2, 0.8, 0.012 } },
        &.{ .{ 0, 0.3 }, .{ 0.16 + 0.05 * n, 1 }, .{ 0.2 + 0.05 * n, 0 } },
    );
    const sets = try grist.struck(
        track.gpa,
        0.24,
        &.{ .{ low * 0.5, 1, 0.09 }, .{ low * 1.31, 0.7, 0.05 } },
        0.0008,
    );
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{ layer, 0, 0.7 },
                .{ sets, 0.2 + 0.05 * n, 0.9 },
                .{ try cracks(track.gpa, now.seed, 1, 0.2, 6 + 2 * now.number), 0.02, 0.45 },
            },
        ),
        0,
        0.27 + 0.06 * n,
        0,
    );
}

fn throws(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.more();
    // the lake splits: the crack runs away from him, then the slabs
    const splits = try grist.struck(
        gpa,
        0.7,
        &.{
            .{ 92 - 10 * l, 1, 0.4 },
            .{ 247, 1, 0.24 },
            .{ 618, 0.8, 0.12 },
            .{ 1660, 0.7, 0.05 },
            .{ 3700, 0.5, 0.02 },
        },
        0.0004,
    );
    const runs = try cracks(gpa, now.seed, now.level, 0.3, 26);
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ splits, 0, 1 },
                    .{ runs, 0.02, 0.6 },
                    .{ try matter.weight(gpa, 116, 40, 0.4), 0, 0.35 },
                },
            ),
            2,
        ),
        0,
        1,
        0,
    );
    for ([_]f32{ 0.2, 0.31, 0.47 }, 0..) |at, k| try track.play(
        try grist.struck(gpa, 0.3, ice[2], 0.0012),
        at,
        0.34 - 0.06 * num(k),
        -2.2 * num(k) - 1,
    );
}
