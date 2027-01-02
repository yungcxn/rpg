//! the heavy: three reaps, what is cut stands up, a breath, then all of it falls

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const reaped = @import("reaped.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;

const said = [_]words.Row{
    .{ .label = "low", .say = cuts_low, .number = 1, .seconds = &.{ 0.27, 0.27, 0.27 } },
    .{ .label = "again", .say = back, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "hang", .say = hang, .number = 1, .seconds = &.{ 0.25, 0.25, 0.25 } },
    .{ .label = "reaps", .say = reaps, .number = 1, .seconds = &.{ 0.45, 0.45, 0.45 } },
    .{ .label = "falls", .say = falls, .number = 1, .seconds = &.{ 0.7, 0.8, 0.85 } },
    .{ .label = "round", .say = round, .number = 1, .seconds = &.{ 0.7, 0.8, 0.85 } },
    .{ .label = "runs", .say = runs, .number = 1, .seconds = &.{ 0, 0, 0.6 } },
    .{ .label = "stage1", .say = stage, .number = 1, .seconds = &.{ 0.3, 0.33, 0.36 } },
    .{ .label = "stage2", .say = stage, .number = 2, .seconds = &.{ 0.3, 0.33, 0.36 } },
    .{ .label = "stage3", .say = stage, .number = 3, .seconds = &.{ 0.3, 0.33, 0.36 } },
    .{ .label = "turn1", .say = turn, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "turn2", .say = turn, .number = 2, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "turn3", .say = turn, .number = 3, .seconds = &.{ 0, 0.24, 0.24 } },
    .{ .label = "turn4", .say = turn, .number = 4, .seconds = &.{ 0, 0, 0.24 } },
    .{ .label = "stands", .say = stands, .number = 1, .seconds = &.{ 0.2, 0.2, 0.2 } },
    .{ .label = "rises", .say = rises, .number = 1, .seconds = &.{ 0.3, 0.3, 0.3 } },
};
pub const sounds = words.named("fallow_", &said);

const Cut = struct {
    word: usize,
    lead: f32,
    pitch: f32,
    share: f32,
    tail: f32 = 0.07,
    stands: f32 = 0,
};

// the blade's top lies 25 ms before the contact, the stalks part at it, then they shoot up
fn cut(track: *Track, now: Cue, how: Cut) !void {
    const seed = reaped.take(now, how.word);
    const gpa = track.gpa;
    const lead = how.lead;
    const air = try reaped.reap(
        gpa,
        seed,
        lead - 0.025,
        lead + how.tail,
        how.pitch * now.of(.{ 1.12, 0.86, 0.68 }),
    );
    const part = try reaped.row(
        gpa,
        seed,
        now.level,
        how.tail + 0.005,
        &.{ .{ 0, now.of(.{ 330, 210, 150 }) }, .{ how.tail, 60 } },
        &.{ .{ 0, 1 }, .{ 0.02, 0.8 }, .{ how.tail, 0.15 } },
    );
    const push = try reaped.turf(gpa, seed, now.of(.{ 0.1, 0.35, 0.6 }));
    const up = try rustle(gpa, seed + 9, now, 0.11);
    const all = try matter.sum(gpa, &.{
        .{ air, 0, 0.26 },
        .{ part, lead, 0.8 },
        .{ push, lead, now.of(.{ 0.6, 0.9, 1.1 }) },
        .{ up, lead + 0.05, how.stands },
    });
    try track.play(all, 0, how.share * 0.68, 0);
}

// stalks rise side by side: it swells to its end and stops short
fn rustle(gpa: Gpa, seed: usize, now: Cue, long: f32) !Samples {
    const thick = now.of(.{ 260, 170, 120 });
    const stalks = try reaped.row(
        gpa,
        seed,
        now.level,
        long,
        &.{ .{ 0, thick * 0.3 }, .{ long * 0.7, thick }, .{ long, thick * 0.6 } },
        &.{ .{ 0, 0.15 }, .{ long * 0.45, 0.45 }, .{ long * 0.8, 1 }, .{ long, 0.2 } },
    );
    const high = now.of(.{ 1500, 980, 700 });
    const leaves = try matter.rush(
        gpa,
        seed + 1,
        long + 0.03,
        &.{ .{ 0, high * 0.55 }, .{ long * 0.8, high }, .{ long + 0.03, high * 0.7 } },
        0.6,
        &.{
            .{ 0, 0 },
            .{ long * 0.25, 0.4 },
            .{ long * 0.4, 0.25 },
            .{ long * 0.8, 1 },
            .{ long + 0.03, 0 },
        },
    );
    return matter.sum(gpa, &.{ .{ stalks, 0, 0.7 }, .{ leaves, 0, 0.5 } });
}

// what the row weighs as it lies: sheaves, wet stems, trunks
fn ground(gpa: Gpa, now: Cue, long: f32, size: f32) !Samples {
    const low = now.of(.{ 101, 86, 69 }) * size;
    return grist.struck(
        gpa,
        long * 1.2,
        &.{
            .{ low, 1, long },
            .{ low * 1.58, 0.9, long * 0.8 },
            .{ low * 2.71, 0.7, long * 0.5 },
            .{ low * 4.3, 0.4, long * 0.25 },
        },
        0.004,
    );
}

const Fall = struct {
    word: usize,
    // seconds from the first lean until it lies
    far: f32,
    // seconds between the ranks that lie down after it
    ranks: f32,
    share: f32,
    // 1 a wall of it at once, less: it opens outward
    dense: f32,
};

// seconds a row takes to lie (system/weapon/Fallow.zig falls_ticks)
const goes_over = 10.0 / 60.0;

fn fall(track: *Track, now: Cue, how: Fall) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, how.word);
    const level = now.level;
    const far = how.far;
    const thick = now.of(.{ 420, 250, 170 });
    // nothing at all until the lean is seen, then it gives stalk by stalk
    const leans = try reaped.row(
        gpa,
        seed,
        level,
        far * 0.62,
        &.{ .{ 0, thick * 0.15 }, .{ far * 0.62, thick * 0.8 } },
        &.{ .{ 0, 0.04 }, .{ far * 0.36, 0.25 }, .{ far * 0.62, 0.7 } },
    );
    const air = try matter.rush(
        gpa,
        seed,
        far + 0.1,
        &.{ .{ 0, 420 }, .{ far, now.of(.{ 1400, 980, 680 }) }, .{ far + 0.1, 380 } },
        0.6,
        &.{
            .{ 0, 0 },
            .{ far * 0.5, 0.08 },
            .{ far * 0.75, 0.4 },
            .{ far - 0.01, 1 },
            .{ far + 0.1, 0 },
        },
    );
    var parts: [12]matter.Part = undefined;
    parts[0] = .{ leans, far * 0.38, 0.4 };
    parts[1] = .{ air, 0, 0.32 };
    // rank behind rank, each a little farther and duller, at uneven gaps
    const gaps = [_]f32{ 0, 0.8, 2.1 };
    const weights = [_]f32{ 1, 0.62, 0.55 };
    const sizes = [_]f32{ 1, 1.17, 0.88 };
    for (gaps, weights, sizes, 0..) |gap, weight, size, k| {
        const at = far + how.ranks * gap;
        const lies = try reaped.row(
            gpa,
            seed + 3 + k * 11,
            level,
            0.42,
            &.{
                .{ 0, thick * 2 * how.dense },
                .{ 0.07, thick },
                .{ 0.2, thick * 0.25 },
                .{ 0.42, 9 },
            },
            &.{ .{ 0, 1 }, .{ 0.03, 0.6 }, .{ 0.16, 0.22 }, .{ 0.42, 0.08 } },
        );
        const near = 1 - 0.24 * reaped.num(k);
        matter.muffle(lies, &.{.{ 0, 9000 * near * near }});
        parts[2 + k * 2] = .{ lies, at, 0.5 * near };
        const weighs = try ground(gpa, now, 0.23 - 0.03 * reaped.num(k), size);
        const share = weight * if (k == 0) 1 else how.dense;
        parts[3 + k * 2] = .{ weighs, at, now.of(.{ 1.35, 2, 1.6 }) * share };
    }
    const flat = try matter.rush(
        gpa,
        seed + 1,
        0.26,
        &.{ .{ 0, now.of(.{ 1050, 760, 560 }) }, .{ 0.07, 460 }, .{ 0.26, 240 } },
        0.5,
        &.{ .{ 0, 0 }, .{ 0.003, 1 }, .{ 0.07, 0.6 }, .{ 0.26, 0 } },
    );
    parts[8] = .{ flat, far, 0.62 };
    parts[9] = switch (level) {
        // sheaves shake out their grain
        1 => .{ try reaped.row(
            gpa,
            seed + 5,
            1,
            0.5,
            &.{ .{ 0, 30 }, .{ 0.1, 120 }, .{ 0.5, 14 } },
            &.{ .{ 0, 0.2 }, .{ 0.12, 1 }, .{ 0.5, 0.2 } },
        ), far + 0.12, 0.13 },
        2 => .{ try reaped.squirt(gpa, seed + 5, 1), far + 0.07, 0.42 },
        else => .{ try trunks(gpa), far + 0.02, 0.8 },
    };
    parts[10] = .{ try reaped.squirt(gpa, seed + 7, 0.8), far + 0.2, now.of(.{ 0, 0.26, 0.14 }) };
    parts[11] = .{ try reaped.turf(gpa, seed + 8, 0.6), far + 0.17, 0.5 };
    const all = try matter.sum(gpa, &parts);
    // nothing is heard before the lean is seen: it starts there
    const seen = all[signal.samples_in(far - goes_over)..];
    signal.ends(seen, 0.004, 0);
    try track.play(grist.press(seen, 1.5), 0, how.share, 0);
}

// dead wood on dead wood as it comes to rest, hollow, no two alike
fn trunks(gpa: Gpa) !Samples {
    const out = try signal.silence(gpa, 0.6);
    const lands = [_][3]f32{
        .{ 0, 1, 1 },
        .{ 0.057, 0.7, 1.31 },
        .{ 0.138, 0.8, 0.86 },
        .{ 0.176, 0.45, 1.52 },
        .{ 0.291, 0.5, 1.13 },
        .{ 0.45, 0.28, 0.95 },
    };
    for (lands) |one| {
        const wood = try grist.struck(
            gpa,
            0.13,
            &.{
                .{ 143 * one[2], 1, 0.075 },
                .{ 226 * one[2], 0.9, 0.06 },
                .{ 387 * one[2], 0.9, 0.05 },
                .{ 702 * one[2], 0.6, 0.03 },
                .{ 1290 * one[2], 0.3, 0.014 },
            },
            0.0016,
        );
        signal.add(out, wood, one[0], one[1]);
    }
    return out;
}

fn cuts_low(track: *Track, now: Cue) !void {
    const share = now.of(.{ 0.44, 0.5, 0.57 });
    try cut(track, now, .{
        .word = 3,
        .lead = 0.13,
        .pitch = 0.92,
        .share = share,
        .stands = 0.16,
    });
}

// the same steel a hand later, higher and thinner
fn back(track: *Track, now: Cue) !void {
    const share = now.of(.{ 0.36, 0.42, 0.48 });
    try cut(track, now, .{ .word = 4, .lead = 0.1, .pitch = 1.22, .share = share, .stands = 0.2 });
}

// the blade hangs over his shoulder: the handle bends in his hands, stalks lean on each other
fn hang(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 4);
    const long = 0.2;
    const bends = try grist.tear(gpa, seed, long * 0.8, 6 + now.level, &.{
        .{ now.of(.{ 236, 196, 158 }), 1, 0.03 },
        .{ now.of(.{ 371, 311, 243 }), 0.9, 0.026 },
        .{ now.of(.{ 655, 540, 433 }), 0.7, 0.018 },
        .{ now.of(.{ 1180, 960, 790 }), 0.3, 0.01 },
    });
    matter.muffle(bends, &.{.{ 0, 1300 }});
    const ticks = try reaped.knocks(gpa, seed, now.level, long, &.{
        .{ 0.02, 0.8, seed % 5 },
        .{ long * 0.47, 0.5, (seed + 2) % 5 },
        .{ long * 0.66, 0.7, (seed + 4) % 5 },
    });
    const all = try matter.sum(gpa, &.{ .{ bends, 0, 0.8 }, .{ ticks, 0, 0.3 } });
    try track.speak(all, 0, now.of(.{ 0.46, 0.5, 0.5 }), 0);
}

// twice as long and deep, then nothing at all
fn reaps(track: *Track, now: Cue) !void {
    const share = now.of(.{ 0.56, 0.62, 0.7 });
    try cut(
        track,
        now,
        .{ .word = 5, .lead = 0.25, .pitch = 0.66, .share = share, .tail = 0.11, .stands = 0.14 },
    );
}

fn falls(track: *Track, now: Cue) !void {
    const share = now.of(.{ 0.52, 0.41, 0.55 });
    try fall(track, now, .{
        .word = 5,
        .far = 0.26,
        .ranks = 0.05,
        .share = share,
        .dense = 1,
    });
}

// away from him to all sides: soft, no wall, the ranks wide apart
fn round(track: *Track, now: Cue) !void {
    const share = now.of(.{ 0.48, 0.38, 0.52 });
    try fall(track, now, .{
        .word = 8,
        .far = 0.19,
        .ranks = 0.075,
        .share = share,
        .dense = 0.7,
    });
}

// the fall goes on over the grass, away from him: stalk on stalk, each heap farther and duller
fn runs(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const at = [_]f32{ 0.01, 0.072, 0.15, 0.202, 0.29, 0.36, 0.45 };
    var parts: [at.len * 2]matter.Part = undefined;
    for (at, 0..) |when, k| {
        const near = 1 - 0.1 * reaped.num(k);
        const heap = try reaped.row(
            gpa,
            reaped.take(now, 4) + k * 7,
            now.level,
            0.12,
            &.{ .{ 0, 170 }, .{ 0.12, 30 } },
            &.{ .{ 0, 1 }, .{ 0.12, 0.15 } },
        );
        matter.muffle(heap, &.{.{ 0, 5200 * near * near }});
        parts[k * 2] = .{ heap, when, 0.55 * near };
        const heavy = 0.35 + 0.1 * reaped.num(k * 3 % 4);
        const earth = try reaped.turf(gpa, reaped.take(now, 4) + k, heavy);
        parts[k * 2 + 1] = .{ earth, when, 0.5 * near };
    }
    const all = try matter.sum(gpa, &parts);
    try track.play(all, 0, now.of(.{ 0.24, 0.28, 0.32 }), 0);
}

// a stage more: the grass bends lower under the blade, one, two, three stalks give in it
fn stage(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 5);
    const n = now.number;
    const deep = reaped.num(n - 1);
    const bend = try reaped.scrape(
        gpa,
        seed,
        0.13 + 0.03 * deep,
        now.of(.{ 560, 420, 310 }) * (1 - 0.2 * deep),
        &.{ .{ 0, 0.2 }, .{ 0.05, 1 }, .{ 0.13 + 0.03 * deep, 0.1 } },
    );
    const each = [_]reaped.Knock{ .{ 0.001, 1, 1 }, .{ 0.036, 0.8, 3 }, .{ 0.058, 0.9, 0 } };
    const give = try reaped.knocks(gpa, seed, now.level, 0.14, each[0..n]);
    const press = try reaped.turf(gpa, seed, now.of(.{ 0.1, 0.35, 0.6 }) + 0.17 * deep);
    const all = try matter.sum(gpa, &.{
        .{ bend, 0, 0.5 },
        .{ give, 0.05, 0.7 },
        .{ press, 0.05, 0.35 + 0.3 * deep },
    });
    try track.play(all, 0, now.of(.{ 0.24, 0.28, 0.33 }) * (1 + 0.16 * deep), 0);
}

// a breath a turn, each a little higher and stronger
fn turn(track: *Track, now: Cue) !void {
    const n = reaped.num(now.number - 1);
    const share = now.of(.{ 0.48, 0.52, 0.58 }) * (0.92 + 0.05 * n);
    const pitch = 0.6 * (1 + 0.09 * n);
    try cut(track, now, .{
        .word = 4,
        .lead = 0.115,
        .pitch = pitch,
        .share = share,
        .tail = 0.05,
    });
}

// the round comes up about him, once round him, then it holds its breath
fn stands(track: *Track, now: Cue) !void {
    const all = try rustle(track.gpa, reaped.take(now, 6), now, 0.17);
    try track.play(all, 0, now.of(.{ 0.26, 0.28, 0.3 }), 0);
}

// what lay there gets up again
fn rises(track: *Track, now: Cue) !void {
    const all = try rustle(track.gpa, reaped.take(now, 5), now, 0.26);
    try track.play(all, 0, now.of(.{ 0.24, 0.27, 0.3 }), 0);
}
