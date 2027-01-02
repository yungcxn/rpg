//! level 3: teasel heads catch in what treads in, and burst on it like wet pods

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
    .{ .label = "clings1", .say = clings, .number = 1, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "clings2", .say = clings, .number = 2, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "clings3", .say = clings, .number = 3, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "clings4", .say = clings, .number = 4, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "clings5", .say = clings, .number = 5, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "sheds", .say = sheds, .number = 1, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "pops1", .say = pops, .number = 1, .seconds = &.{ 0, 0, 0.24 } },
    .{ .label = "pops2", .say = pops, .number = 2, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "pops3", .say = pops, .number = 3, .seconds = &.{ 0, 0, 0.28 } },
    .{ .label = "pops4", .say = pops, .number = 4, .seconds = &.{ 0, 0, 0.34 } },
    .{ .label = "pops5", .say = pops, .number = 5, .seconds = &.{ 0, 0, 0.32 } },
    .{ .label = "pods", .say = pods, .number = 1, .seconds = &.{ 0, 0, 0.75 } },
};
pub const sounds = words.named("fallow_", &said);

// little hooks take hold: a rip of fine barbs that crowds and stops
fn burr(gpa: Gpa, seed: usize, long: f32) !Samples {
    const barbs = try matter.pieces(
        gpa,
        seed,
        long + 0.02,
        &.{ .{ 0, 130 }, .{ long, 520 } },
        900,
        2600,
        0.006,
        &.{ .{ 0, 0.25 }, .{ long * 0.85, 1 }, .{ long, 0.6 }, .{ long + 0.02, 0 } },
    );
    matter.muffle(barbs, &.{.{ 0, 3400 }});
    return barbs;
}

// a pod's skin gives, hollow for a moment, then what was in it: `low` 1 a small one, 0.6 the last
fn pod(gpa: Gpa, seed: usize, low: f32, wet: f32) !Samples {
    const hollow = try grist.struck(
        gpa,
        0.12,
        &.{
            .{ 232 * low, 1, 0.055 },
            .{ 341 * low, 0.9, 0.045 },
            .{ 563 * low, 0.8, 0.032 },
            .{ 1010 * low, 0.4, 0.018 },
        },
        0.0024,
    );
    const skin = try grist.bite(gpa, seed, 1500 * low, 0.016);
    const splash = try reaped.squirt(gpa, seed, wet);
    return matter.sum(gpa, &.{ .{ hollow, 0, 1 }, .{ skin, 0, 0.42 }, .{ splash, 0.018, 0.34 } });
}

// one head more each time: a longer rip, a heavier foot, a drop as it goes
fn clings(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 8);
    const many = reaped.num(now.number);
    const long = 0.04 + 0.009 * many;
    const hooks = try burr(gpa, seed, long);
    const pat = try grist.struck(
        gpa,
        0.09,
        &.{
            .{ 305 - 16 * many, 1, 0.04 },
            .{ 447 - 21 * many, 0.8, 0.032 },
            .{ 790, 0.5, 0.02 },
        },
        0.003,
    );
    const foot = try reaped.turf(gpa, seed, 0.1 + 0.06 * many);
    const drop = try reaped.squirt(gpa, seed, 0.04 + 0.03 * many);
    const all = try matter.sum(gpa, &.{
        .{ hooks, 0, 0.62 },
        .{ pat, long, 0.6 },
        .{ foot, long, 0.6 },
        .{ drop, long + 0.05, 0.26 },
    });
    try track.play(all, 0, 0.27 + 0.018 * many, 0);
}

fn sheds(track: *Track, now: Cue) !void {
    const foot = try reaped.turf(track.gpa, reaped.take(now, 5), 0.2);
    const drop = try reaped.squirt(track.gpa, reaped.take(now, 5), 0.3);
    const all = try matter.sum(track.gpa, &.{ .{ foot, 0, 0.7 }, .{ drop, 0.05, 0.3 } });
    try track.play(all, 0, 0.24, 0);
}

// one after the other, no two alike, the way down not a scale
fn pops(track: *Track, now: Cue) !void {
    const low = ([_]f32{ 1.16, 0.92, 1.05, 0.8, 0.9 })[now.number - 1];
    const wet = ([_]f32{ 0.12, 0.3, 0.2, 0.42, 0.34 })[now.number - 1];
    const share = ([_]f32{ 0.4, 0.5, 0.45, 0.58, 0.54 })[now.number - 1];
    const one = try pod(track.gpa, reaped.take(now, 4), low, wet);
    try track.play(one, 0, share * 0.8, 0);
}

// the lowest and last: its knees go in it, the ones still lying go off thinner, away from him
fn pods(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = reaped.take(now, 4);
    const last = try pod(gpa, seed, 0.62, 0.9);
    const falls = try reaped.turf(gpa, seed + 1, 1);
    const gush = try reaped.squirt(gpa, seed + 2, 1);
    const one = try pod(gpa, seed + 3, 1.2, 0.1);
    const two = try pod(gpa, seed + 4, 1.42, 0.05);
    const three = try pod(gpa, seed + 5, 1.31, 0);
    matter.muffle(two, &.{.{ 0, 3000 }});
    matter.muffle(three, &.{.{ 0, 1900 }});
    const all = try matter.sum(gpa, &.{
        .{ last, 0, 1.25 },
        .{ falls, 0.012, 1.6 },
        .{ gush, 0.06, 0.4 },
        .{ one, 0.15, 0.3 },
        .{ two, 0.235, 0.2 },
        .{ three, 0.375, 0.13 },
    });
    try track.play(grist.press(all, 1.3), 0, 0.47, 0);
}
