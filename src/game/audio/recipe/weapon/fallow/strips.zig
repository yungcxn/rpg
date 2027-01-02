//! the light: stalks raked in and laid, each step on them breaks one, who followed goes down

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
    .{ .label = "draws1", .say = draws, .number = 1, .seconds = &.{ 0.4, 0.42, 0.42 } },
    .{ .label = "draws2", .say = draws, .number = 2, .seconds = &.{ 0.4, 0.42, 0.42 } },
    .{ .label = "hauls", .say = hauls, .number = 1, .seconds = &.{ 0.38, 0.38, 0.38 } },
    .{ .label = "hauled", .say = hauled, .number = 1, .seconds = &.{ 0.36, 0.42, 0 } },
    .{ .label = "treads", .say = treads, .number = 1, .seconds = &.{
        0.26, 0.3, 0.3, 0.26, 0.3, 0.3,
    } },
    .{ .label = "pays", .say = pays, .number = 1, .seconds = &.{ 0.4, 0.5, 0.5 } },
    .{ .label = "bursts", .say = bursts, .number = 1, .seconds = &.{ 0.45, 0.55, 0.6 } },
};
pub const sounds = words.named("fallow_", &said);

// the point goes into the turf: short and dull
fn bite(gpa: Gpa, now: Cue, heavy: f32) !Samples {
    const low = now.of(.{ 196, 158, 121 });
    const point = try grist.struck(
        gpa,
        0.16,
        &.{
            .{ low, 1, 0.07 },
            .{ low * 1.43, 0.9, 0.06 },
            .{ low * 2.17, 0.8, 0.04 },
            .{ low * 4.4, 0.35, 0.02 },
        },
        0.002,
    );
    const clod = try grist.bite(gpa, reaped.take(now, 5), now.of(.{ 1050, 760, 560 }), 0.03);
    return matter.sum(gpa, &.{ .{ point, 0, 0.6 + 0.3 * heavy }, .{ clod, 0, 0.45 } });
}

const near_by = [_]reaped.Knock{
    .{ 0.012, 0.35, 4 },
    .{ 0.05, 0.45, 2 },
    .{ 0.078, 0.6, 3 },
    .{ 0.1, 0.75, 1 },
    .{ 0.13, 1, 0 },
};

// laid across the way one after the other, nearer each time, the last at his boots
fn rake(track: *Track, now: Cue, share: f32, lead: f32) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 5);
    const air = try reaped.reap(gpa, seed, lead - 0.025, lead + 0.05, now.of(.{ 1, 0.78, 0.6 }));
    const point = try bite(gpa, now, 0.5);
    const laid = try reaped.knocks(gpa, seed, now.level, 0.24, &near_by);
    const earth = try reaped.scrape(
        gpa,
        seed,
        0.2,
        now.of(.{ 520, 390, 290 }),
        &.{ .{ 0, 0.3 }, .{ 0.11, 1 }, .{ 0.2, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ air, 0, 0.28 },
        .{ point, lead, 2.4 },
        .{ earth, lead + 0.01, 0.24 },
        .{ laid, lead + 0.005, now.of(.{ 0.36, 0.42, 0.42 }) },
    });
    try track.play(all, 0, share, 0);
}

// a stalk under a foot: it bends, breaks, and a little poison spits out of it
fn snap(gpa: Gpa, now: Cue, seed: usize, wet: f32) !Samples {
    const crack = try reaped.knocks(gpa, seed, now.level, 0.15, &.{
        .{ 0.001, 1, seed % 3 },
        .{ 0.009, 0.7, (seed + 2) % 5 },
        .{ 0.024, 0.45, 3 },
        .{ 0.052, 0.25, 4 },
    });
    const spit = try reaped.squirt(gpa, seed, wet);
    const foot = try reaped.turf(gpa, seed, now.of(.{ 0.1, 0.25, 0.4 }));
    return matter.sum(gpa, &.{ .{ crack, 0, 0.85 }, .{ foot, 0, 1.1 }, .{ spit, 0.045, 0.24 } });
}

fn draws(track: *Track, now: Cue) !void {
    const back: f32 = if (now.number == 2) 0.88 else 1;
    try rake(track, now, now.of(.{ 0.44, 0.5, 0.56 }) * back, 0.12);
}

// the third goes in deep, then the hook hauls: it stretches until the foe gives
fn hauls(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 5);
    const lead = 0.15;
    const air = try reaped.reap(
        gpa,
        seed,
        lead - 0.025,
        lead + 0.05,
        now.of(.{ 0.9, 0.7, 0.54 }),
    );
    const point = try bite(gpa, now, 1);
    const long = 0.18;
    const pull = try reaped.scrape(
        gpa,
        seed,
        long,
        now.of(.{ 470, 350, 260 }),
        &.{ .{ 0, 0.25 }, .{ long * 0.8, 1 }, .{ long, 0.3 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ air, 0, 0.3 },
        .{ point, lead, 2.4 },
        .{ pull, lead + 0.02, 0.36 },
    });
    try track.play(all, 0, now.of(.{ 0.5, 0.56, 0.62 }), 0);
}

// over all he laid, on its back: the whole heap breaks under it
fn hauled(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 9);
    const heap = try reaped.row(
        gpa,
        seed,
        now.level,
        0.3,
        &.{ .{ 0, now.of(.{ 300, 200, 150 }) }, .{ 0.05, 110 }, .{ 0.3, 12 } },
        &.{ .{ 0, 1 }, .{ 0.04, 0.7 }, .{ 0.3, 0.12 } },
    );
    const body = try reaped.turf(gpa, seed, now.of(.{ 0.5, 0.75, 1 }));
    const wet = try reaped.squirt(gpa, seed, now.of(.{ 0.25, 0.55, 0.8 }));
    const all = try matter.sum(gpa, &.{
        .{ heap, 0, 0.6 },
        .{ body, 0, 1.8 },
        .{ wet, 0.06, 0.24 },
    });
    try track.play(grist.press(all, 1.3), 0, now.of(.{ 0.41, 0.46, 0.52 }), 0);
}

// it pays: each step a stalk, wetter the more it has taken
fn treads(track: *Track, now: Cue) !void {
    const worse = @min(reaped.num(now.before) * 0.05, 0.25);
    const one = try snap(track.gpa, now, reaped.take(now, 6), now.of(.{ 0.05, 0.2, 0.32 }) + worse);
    try track.play(one, 0, now.of(.{ 0.34, 0.36, 0.38 }) + worse * 0.2, 0);
}

// the last step: its knees go, all the poison it walked into itself comes out
fn pays(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 4);
    const last = try snap(gpa, now, seed, 0.3);
    const falls = try reaped.turf(gpa, seed + 1, now.of(.{ 0.55, 0.8, 1 }));
    const gush = try reaped.squirt(gpa, seed + 2, now.of(.{ 0.7, 0.9, 1 }));
    const all = try matter.sum(gpa, &.{
        .{ last, 0, 0.8 },
        .{ falls, 0.008, 1.7 },
        .{ gush, 0.075, 0.36 },
    });
    try track.play(grist.press(all, 1.2), 0, now.of(.{ 0.39, 0.42, 0.46 }), 0);
}

/// the poisoned foe bursts into drops: one soft pop, then they come down all round
fn bursts(track: *Track, now: Cue) !void {
    const seed = reaped.take(now, 6);
    const pop = try reaped.turf(track.gpa, seed, 0.25);
    const wet = try reaped.squirt(track.gpa, seed, now.of(.{ 0.55, 0.8, 1 }));
    const all = try matter.sum(track.gpa, &.{ .{ pop, 0, 0.6 }, .{ wet, 0.01, 0.8 } });
    try track.speak(all, 0, now.of(.{ 0.24, 0.29, 0.34 }), 0);
}
