//! the werewolf's bone, dry: hard, light, old, higher the sharper it is; a thigh, a jaw, a spine

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("Cue.zig");
const Track = @import("Track.zig");
const grist = @import("grist.zig");
const words = @import("words.zig");

const Gpa = Track.Gpa;
const Samples = Track.Samples;
const Mode = matter.Mode;

const rows = [_]words.Row{
    .{ .label = "swing", .say = swing, .number = 1, .seconds = &.{ 0.13, 0.13, 0.13 } },
    .{ .label = "knocks1", .say = knocks, .number = 1, .seconds = &.{ 0.06, 0.06, 0.07 } },
    .{ .label = "knocks2", .say = knocks, .number = 2, .seconds = &.{ 0.05, 0.04, 0.06 } },
    .{ .label = "chips1", .say = chips, .number = 1, .seconds = &.{ 0.25, 0.22, 0.23 } },
    .{ .label = "chips2", .say = chips, .number = 2, .seconds = &.{ 0.25, 0.22, 0.23 } },
    .{ .label = "gnaws", .say = gnaws, .number = 1, .seconds = &.{ 0.66, 0.66, 0.66 } },
    .{ .label = "through", .say = through, .number = 1, .seconds = &.{ 0.13, 0.13, 0.22 } },
    .{ .label = "breaks", .say = breaks, .number = 1, .seconds = &.{ 0.36, 0.41, 0.46 } },
    .{ .label = "mends", .say = mends, .number = 1, .seconds = &.{ 0.10, 0.12, 0.14 } },
    .{ .label = "buries", .say = buries, .number = 1, .seconds = &.{ 0.12, 0.14, 0.19 } },
    .{ .label = "comes1", .say = comes, .number = 1, .seconds = &.{ 0.20, 0.24, 0.30 } },
    .{ .label = "comes2", .say = comes, .number = 2, .seconds = &.{ 0.19, 0.23, 0.29 } },
    .{ .label = "comes3", .say = comes, .number = 3, .seconds = &.{ 0.18, 0.22, 0.28 } },
    .{ .label = "shuts", .say = shuts, .number = 1, .seconds = &.{ 0.33, 0.37, 0.44 } },
    .{ .label = "sinks", .say = sinks, .number = 1, .seconds = &.{ 0.76, 0.76, 0.76 } },
    .{ .label = "tugs1", .say = tugs, .number = 1, .seconds = &.{ 0.16, 0.16, 0.16 } },
    .{ .label = "tugs2", .say = tugs, .number = 2, .seconds = &.{ 0.23, 0.23, 0.23 } },
    .{ .label = "tugs3", .say = tugs, .number = 3, .seconds = &.{ 0.32, 0.32, 0.32 } },
    .{ .label = "heaves", .say = heaves, .number = 1, .seconds = &.{ 0.23, 0.35, 0.45 } },
    .{ .label = "arm", .say = arm, .number = 1, .seconds = &.{ 0.45, 0.48, 0.54 } },
};
pub const sounds = words.sounds("bone", &rows);

fn num(whole: usize) f32 {
    return @floatFromInt(whole);
}

pub const bones = [3][]const Mode{
    &.{ .{ 455, 1, 0.045 }, .{ 1240, 0.9, 0.024 }, .{ 2480, 0.5, 0.01 } },
    &.{ .{ 268, 1, 0.06 }, .{ 790, 1, 0.035 }, .{ 1870, 0.7, 0.016 }, .{ 3400, 0.4, 0.006 } },
    &.{ .{ 152, 1, 0.09 }, .{ 463, 1, 0.05 }, .{ 1130, 0.8, 0.026 }, .{ 2700, 0.6, 0.009 } },
};

pub fn meat(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const low = now.of(.{ 201, 156, 113 });
    return grist.struck(
        gpa,
        0.12 + 0.08 * heavy,
        &.{ .{ low, 1, 0.05 + 0.04 * heavy }, .{ low * 2.2, 0.6, 0.03 } },
        0.0025,
    );
}

// what is loose on it: 1 nothing, 2 two teeth, 3 joints of a spine, never a row at one pace
pub fn rattle(gpa: Gpa, now: Cue, more: usize, long: f32) !Samples {
    const count = ([3]usize{ 1, 2, 4 })[now.level - 1] + more;
    const out = try signal.silence(gpa, long + 0.1);
    for (0..count) |k| {
        const one = try grist.struck(
            gpa,
            0.09,
            &.{
                .{
                    now.of(.{ 1500, 1130, 540 }) * (1 - 0.09 * num(k * 5 % 4)),
                    1,
                    now.of(.{ 0.012, 0.016, 0.03 }),
                },
                .{ 2900, 0.6, 0.006 },
            },
            0.0004,
        );
        const share = num(k) / num(count);
        const at = long * share * (0.55 + 0.45 * share) + 0.021 * num((k * k + now.seed) % 4);
        signal.add(out, one, at, 0.45 + 0.55 * num((k * 3 + 2) % 4) / 3);
    }
    signal.level(out, 0.9);
    return out;
}

fn swing(track: *Track, now: Cue) Track.Error!void {
    const air = try matter.rush(
        track.gpa,
        now.seed,
        0.13,
        &.{ .{ 0, 500 }, .{ 0.1, now.of(.{ 2100, 1450, 950 }) }, .{ 0.13, 900 } },
        1.3,
        &.{ .{ 0, 0 }, .{ 0.09, 1 }, .{ 0.13, 0 } },
    );
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ air, 0, 0.8 }, .{ try rattle(track.gpa, now, 0, 0.09), 0, 0.2 } },
        ),
        0,
        0.14,
        0,
    );
}

fn knocks(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const n = now.nth();
    const hard = try grist.struck(gpa, 0.2, bones[now.level - 1], 0.0005);
    const all = try matter.sum(
        gpa,
        &.{
            .{ hard, 0, 1 },
            .{ try meat(gpa, now, 0.5), 0, 1.3 - 0.35 * n },
            .{
                try grist.bite(gpa, now.seed, 2300 + 700 * n, 0.006 + 0.006 * n),
                0,
                0.2 + 0.4 * n,
            },
            .{
                try grist.struck(
                    gpa,
                    0.08,
                    &.{
                        .{ now.of(.{ 1500, 1100, 760 }) * (0.7 + 0.5 * n), 1, 0.02 },
                        .{ 3700, 0.7, 0.007 },
                    },
                    0.0003,
                ),
                0,
                0.35 * n,
            },
        },
    );
    try track.play(grist.press(all, 1.5), 0, 0.46 + 0.07 * n, 2.2 * (n - 1));
}

// it splits: what falls off is small, what stays is sharper
fn chips(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const splits = try grist.tear(
        track.gpa,
        now.seed,
        0.03,
        3 + now.number,
        &.{
            .{ now.of(.{ 1900, 1150, 640 }) * (0.8 + 0.3 * n), 1, now.of(.{ 0.009, 0.016, 0.03 }) },
            .{ 3500, 0.7, 0.006 },
        },
    );
    const bits = try matter.pieces(
        track.gpa,
        now.seed,
        0.22,
        &.{ .{ 0, 90 }, .{ 0.22, 12 } },
        now.of(.{ 1700, 1000, 600 }),
        3800,
        now.of(.{ 0.006, 0.012, 0.022 }),
        &.{ .{ 0, 1 }, .{ 0.22, 0.1 } },
    );
    try track.play(
        try matter.sum(track.gpa, &.{ .{ splits, 0, 0.9 }, .{ bits, 0.04, 0.45 } }),
        0,
        0.4 + 0.06 * n,
        0,
    );
}

// the spike: in, a short wet way, out
fn through(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    // 3: every joint of the spine goes through by itself
    if (now.level == 3) for ([_]f32{ 0.06, 0.1, 0.17 }) |at| try track.play(
        try grist.struck(gpa, 0.1, bones[1], 0.0006),
        at,
        0.26,
        -2,
    );
    const slides = try matter.rush(
        gpa,
        now.seed,
        0.12,
        &.{ .{ 0, 900 }, .{ 0.12, now.of(.{ 2900, 2200, 1500 }) } },
        1.5,
        &.{ .{ 0, 1 }, .{ 0.08, 0.6 }, .{ 0.12, 0 } },
    );
    const parts = try grist.tear(
        gpa,
        now.seed,
        0.05,
        6,
        &.{ .{ now.of(.{ 620, 430, 290 }), 1, 0.02 }, .{ 1900, 0.8, 0.01 } },
    );
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ try meat(gpa, now, 1.2), 0, 1 },
                    .{ parts, 0, 0.8 },
                    .{ slides, 0.01, 0.6 },
                },
            ),
            1.6,
        ),
        0,
        0.42,
        0,
    );
}

// it breaks on the last of them
fn breaks(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const crack = try grist.struck(gpa, 0.24, bones[now.level - 1], 0.0003);
    const goes = try grist.tear(gpa, now.seed, 0.09, 9, bones[now.level - 1]);
    try track.play(
        grist.press(
            try matter.sum(
                gpa,
                &.{
                    .{ crack, 0, 1 },
                    .{ goes, 0.006, 0.9 },
                    .{ try meat(gpa, now, 1.6), 0, 0.7 },
                    .{ try grist.bite(gpa, 5, 3800, 0.02), 0, 0.7 },
                },
            ),
            2,
        ),
        0,
        0.74,
        1,
    );
    try track.play(try rattle(gpa, now, 2, 0.34), 0.13, 0.3, 0);
}

// a fresh one between his teeth
fn mends(track: *Track, now: Cue) Track.Error!void {
    const set = try grist.struck(track.gpa, 0.16, bones[now.level - 1], 0.0012);
    try track.play(set, 0, 0.3, -1);
    try track.play(set, 0.07, 0.2, 1);
}

// teeth work along it: three strokes, between them he turns it
fn gnaws(track: *Track, now: Cue) Track.Error!void {
    for ([_]f32{ 0, 0.29, 0.52 }, 0..) |at, k| {
        const long = 0.2 - 0.03 * num(k);
        const low = now.of(.{ 1450, 930, 560 }) * (1 + 0.1 * num(k));
        const gnaw = try grist.grind(
            track.gpa,
            now.seed + k,
            long,
            &.{ .{ 0, 190 }, .{ long, 130 } },
            0.8,
            &.{ .{ low, 1, 0.012 }, .{ low * 2.3, 0.8, 0.007 } },
            &.{ .{ 0, 0.3 }, .{ long * 0.6, 1 }, .{ long, 0 } },
        );
        try track.play(gnaw, at, 0.27, 0);
    }
}

fn buries(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const dull = try grist.struck(
        gpa,
        0.24,
        &.{ .{ 126, 1, 0.12 }, .{ 268, 0.8, 0.07 }, .{ 700, 0.4, 0.025 } },
        0.003,
    );
    const all = try matter.sum(
        gpa,
        &.{
            .{ dull, 0, 1 },
            .{ try grist.struck(gpa, 0.2, bones[now.level - 1], 0.001), 0, 0.7 },
            .{ try rattle(gpa, now, 0, 0.12), 0.03, 0.4 },
        },
    );
    try track.play(grist.press(all, 1.6), 0, 0.42, -1);
}

// ribs come up one by one round the place
fn comes(track: *Track, now: Cue) Track.Error!void {
    for (0..2 + now.level) |k| {
        const rib = try grist.struck(track.gpa, 0.14, bones[(k + now.level - 1) % 3], 0.0011);
        const earth = try matter.pieces(
            track.gpa,
            now.seed + k,
            0.1,
            &.{ .{ 0, 220 }, .{ 0.1, 30 } },
            400,
            1900,
            0.01,
            &.{ .{ 0, 1 }, .{ 0.1, 0.1 } },
        );
        try track.play(
            try matter.sum(track.gpa, &.{ .{ rib, 0, 0.8 }, .{ earth, 0, 0.5 } }),
            0.055 * num(k) + 0.012 * num(k * k % 3),
            0.25 + 0.03 * now.nth(),
            1.5 * num(k) - 5 + 3 * now.nth(),
        );
    }
}

fn tugs(track: *Track, now: Cue) Track.Error!void {
    const n = now.nth();
    const joint = try grist.grind(
        track.gpa,
        now.seed,
        0.1 + 0.05 * n,
        &.{ .{ 0, 140 }, .{ 0.1 + 0.05 * n, 240 } },
        0.8,
        bones[now.level - 1],
        &.{ .{ 0, 1 }, .{ 0.1 + 0.05 * n, 0 } },
    );
    try track.play(
        try matter.sum(
            track.gpa,
            &.{ .{ joint, 0, 0.7 }, .{ try meat(track.gpa, now, 0.4 * n), 0, 0.8 } },
        ),
        0,
        0.27 + 0.06 * n,
        -1.5 * n,
    );
}

// the cage closes: rib on rib from both ends to the middle, and it holds
fn shuts(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const cage = try grist.tear(gpa, now.seed, 0.07, 7 + 3 * now.level, bones[now.level - 1]);
    const all = try matter.sum(
        gpa,
        &.{
            .{ cage, 0, 1 },
            .{ try grist.struck(gpa, 0.36, bones[2], 0.0006), 0, 1 },
            .{ try matter.weight(gpa, 116, 46, 0.32), 0, 0.4 },
            .{ try grist.bite(gpa, 3, 3500, 0.02), 0, 0.6 },
        },
    );
    try track.play(grist.press(all, 2), 0, 0.92, 0);
    try track.play(try rattle(gpa, now, 1, 0.3), 0.14, 0.3, -2);
}

fn heaves(track: *Track, now: Cue) Track.Error!void {
    try track.play(
        try matter.sum(
            track.gpa,
            &.{
                .{
                    try grist.tear(
                        track.gpa,
                        now.seed,
                        now.of(.{ 0.16, 0.26, 0.34 }),
                        4 + 2 * now.level,
                        bones[now.level - 1],
                    ),
                    0,
                    0.8,
                },
                .{ try meat(track.gpa, now, 1.4), 0, 0.8 },
            },
        ),
        0,
        0.36,
        -3,
    );
}

// a giant's arm falls over them: the long bone, then hand and fingers
fn arm(track: *Track, now: Cue) Track.Error!void {
    const gpa = track.gpa;
    const l = now.more();
    const long_bone = try grist.struck(
        gpa,
        0.5 + 0.1 * l,
        &.{
            .{ 118 - 14 * l, 1, 0.2 + 0.06 * l },
            .{ 331 - 30 * l, 1, 0.12 },
            .{ 870, 0.9, 0.05 },
            .{ 2300, 0.6, 0.016 },
        },
        0.0006,
    );
    const all = try matter.sum(
        gpa,
        &.{
            .{ long_bone, 0, 1 },
            .{ try grist.tear(gpa, now.seed, 0.1, 14, bones[now.level - 1]), 0, 0.6 },
            .{ try matter.weight(gpa, 104, 36, 0.46), 0, 0.55 },
        },
    );
    try track.play(grist.press(all, 2), 0, 1, 0);
    // 1 one bone, bounces once; 2 a hand on it, five loose fingers; 3 the elbow, then the hand
    const after = [3][]const f32{
        &.{0.21},
        &.{ 0.1, 0.17, 0.2, 0.31, 0.45 },
        &.{ 0.26, 0.4, 0.43, 0.5 },
    };
    for (after[now.level - 1], 0..) |at, k| {
        const big = now.level != 2 and k == 0;
        const part = try grist.struck(
            gpa,
            if (big) 0.3 else 0.14,
            if (big) bones[now.level - 1] else bones[k % 2],
            0.0008,
        );
        try track.play(
            part,
            at,
            if (big) 0.62 else 0.4 - 0.05 * num(k),
            if (big) -4 else num(k * 3 % 5) - 2,
        );
    }
}

// it is dust: bones lie down, smaller and smaller
fn sinks(track: *Track, now: Cue) Track.Error!void {
    const falls = try matter.pieces(
        track.gpa,
        now.seed,
        0.8,
        &.{ .{ 0, 55 }, .{ 0.8, 8 } },
        now.of(.{ 900, 640, 420 }),
        2900,
        0.02,
        &.{ .{ 0, 1 }, .{ 0.8, 0.1 } },
    );
    try track.play(falls, 0, 0.3, 0);
}
