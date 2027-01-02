//! the flock's words: they answer behind him, the earth tears, they come, butt, fall; the dry bell

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const reach_ram = @import("ram.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;

const comes_long = [3]f32{ 0.9, 1.05, 1.3 };
const flock_long = [3]f32{ 1.1, 1.25, 1.5 };
const thunder_long = [3]f32{ 1.05, 1.3, 1.75 };

const said = [_]words.Row{
    .{ .label = "answers1", .say = answers, .number = 1, .seconds = &.{ 0.22, 0.3, 0.38 } },
    .{ .label = "answers2", .say = answers, .number = 2, .seconds = &.{ 0.4, 0.5, 0.6 } },
    .{ .label = "comes", .say = comes, .number = 1, .seconds = &comes_long },
    .{ .label = "flock", .say = flock, .number = 1, .seconds = &flock_long },
    .{ .label = "thunder", .say = thunder, .number = 1, .seconds = &thunder_long },
    .{ .label = "butt", .say = butt, .number = 1, .seconds = &.{
        0.18, 0.2, 0.26, 0.18, 0.2, 0.26,
    } },
    .{ .label = "sinks", .say = sinks, .number = 1, .seconds = &.{ 0.36, 0.38, 0.42 } },
    .{ .label = "tears1", .say = tears, .number = 1, .seconds = &.{ 0.26, 0.34, 0.42 } },
    .{ .label = "tears2", .say = tears, .number = 2, .seconds = &.{ 0.4, 0.55, 0.75 } },
    .{ .label = "falls", .say = falls, .number = 1, .seconds = &.{ 0.3, 0.36, 0.42 } },
    .{ .label = "rattle", .say = rattle, .number = 1, .seconds = &.{ 0.34, 0.38, 0.44 } },
};
pub const sounds = words.named("reach_", &said);

fn size(now: Cue) f32 {
    return now.of(.{ 0, 0.5, 1 });
}

fn heads(now: Cue, each: [3]usize) usize {
    return each[now.level - 1];
}

// hooves set down where they stand: `count` of them, never at once
fn stamps(gpa: Gpa, now: Cue, seed: usize, count: usize) !Samples {
    const out = try signal.silence(gpa, 0.12 + 0.075 * reach_ram.num(count));
    var rng = reach_ram.rng_of(seed);
    var at: f32 = 0;
    for (0..count) |k| {
        const one = try reach_ram.hoof(gpa, seed + k, size(now));
        signal.add(out, one, at, 0.6 + 0.4 * signal.chance(&rng));
        at += 0.045 + 0.05 * signal.chance(&rng);
    }
    return out;
}

/// behind him they answer the knock: once, then a breath and twice as many
fn answers(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const count = now.number * heads(now, .{ 1, 2, 3 });
    const late: f32 = if (now.number == 2) 0.12 else 0;
    const all = try matter.sum(gpa, &.{
        .{
            try reach_ram.snort(gpa, reach_ram.take(now), size(now)),
            0,
            if (now.number == 2) 0.7 else 0.25,
        },
        .{ try stamps(gpa, now, reach_ram.take(now), count), late, 0.8 },
    });
    matter.muffle(all, &.{.{ 0, 2400 }});
    const more: f32 = if (now.number == 2) 1 else 1.5;
    try track.speak(all, 0, more * now.of(.{ 0.36, 0.34, 0.36 }), 0);
}

/// out of the dust, past his hip, into them and out
fn comes(track: *Track, now: Cue) !void {
    const met = 0.43;
    const long = now.of(comes_long) - 0.12;
    const run = try reach_ram.gallop(track.gpa, now, long, .{
        .count = heads(now, .{ 1, 3, 6 }),
        .stride = now.of(.{ 0.31, 0.35, 0.4 }),
        .seed = reach_ram.take(now),
        .near = &.{
            .{ 0, 0.12 }, .{ 0.18, 0.55 }, .{ met - 0.1, 1 }, .{ met, 0.8 }, .{ long, 0.02 },
        },
    });
    try track.speak(run, 0, now.of(.{ 0.44, 0.46, 0.5 }), 0);
}

/// the field answers the bell on the ground: the bell is let speak first
fn flock(track: *Track, now: Cue) !void {
    const long = now.of(flock_long) - 0.12;
    const run = try reach_ram.gallop(track.gpa, now, long, .{
        .count = heads(now, .{ 3, 7, 11 }),
        .stride = now.of(.{ 0.31, 0.35, 0.4 }),
        .seed = reach_ram.take(now) + 11,
        .near = &.{
            .{ 0, 0.1 },     .{ 0.16, 0.35 }, .{ long * 0.35, 1 }, .{ long * 0.7, 0.45 },
            .{ long, 0.02 },
        },
    });
    try track.speak(run, 0, now.of(.{ 0.5, 0.5, 0.44 }), 0);
}

/// after the rounds: at 1 three gallops, at 2 a roll, at 3 it swells: one, a few, all, stragglers
fn thunder(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const long = now.of(thunder_long) - 0.12;
    const near = [_][2]f32{
        .{ 0, 0.25 },          .{ long * 0.18, 0.5 }, .{ long * 0.38, 1 }, .{ long * 0.6, 0.85 },
        .{ long * 0.8, 0.35 }, .{ long, 0.02 },
    };
    const run = try reach_ram.gallop(gpa, now, long, .{
        .count = heads(now, .{ 3, 7, 21 }),
        .stride = now.of(.{ 0.29, 0.32, 0.36 }),
        .seed = reach_ram.take(now) + 23,
        .near = &near,
    });
    try track.speak(run, 0, now.of(.{ 0.52, 0.54, 0.48 }), 0);
    // the last of them, alone, when the rest is through
    const late = try stamps(gpa, now, reach_ram.take(now) + 5, heads(now, .{ 1, 2, 4 }));
    matter.muffle(late, &.{.{ 0, 1700 }});
    try track.speak(late, long * 0.74, 0.16, 0);
}

fn butt(track: *Track, now: Cue) !void {
    const horn = try reach_ram.butt(track.gpa, now, reach_ram.take(now) + 2);
    try track.play(horn, 0, now.of(.{ 0.62, 0.48, 0.42 }), 0);
}

/// the bell's tone runs away behind him and goes into the ground
fn sinks(track: *Track, now: Cue) !void {
    const long = now.of(.{ 0.34, 0.36, 0.4 });
    const hum = now.of(.{ 880, 392, 196 });
    const out = try signal.silence(track.gpa, long);
    var low: f32 = 0;
    var high: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / long;
        const hz = hum * (1 - 0.34 * share * share);
        const loud = @min(share / 0.12, 1) * (1 - share) * (1 - share);
        sample.* = loud * (signal.sine(signal.turn(&low, hz)) +
            0.4 * (1 - share) * signal.sine(signal.turn(&high, hz * 2.41)));
    }
    matter.muffle(out, &.{ .{ 0, 3200 }, .{ long, 260 } });
    try track.speak(out, 0, now.of(.{ 0.16, 0.2, 0.26 }), 0);
}

/// the ground opens behind him: roots give, clods fall back. 1 under the heavy, 2 after the rounds
fn tears(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const wide = now.number == 2;
    const long = now.of(if (wide) .{ 0.38, 0.53, 0.72 } else .{ 0.24, 0.32, 0.4 });
    const roots = now.of(.{ 1450, 880, 520 });
    const all = try matter.sum(gpa, &.{
        .{ try reach_ram.turf(gpa, now, reach_ram.take(now) + 6, long * 0.9), 0, 0.8 },
        .{ try grist.tear(gpa, reach_ram.take(now) + 9, long * 0.5, heads(now, .{ 7, 12, 18 }), &.{
            .{ roots, 1, 0.016 }, .{ roots * 2.3, 0.7, 0.009 }, .{ roots * 0.45, 0.9, 0.03 },
        }), 0.01, 0.55 },
        .{
            try matter.weight(gpa, 140, now.of(.{ 84, 72, 60 }), long * 0.6),
            0.015,
            now.of(.{ 0.16, 0.3, 0.42 }),
        },
    });
    const share = now.of(if (wide) .{ 0.34, 0.36, 0.38 } else .{ 0.24, 0.28, 0.32 });
    const dug = grist.press(all, 1.3);
    // earth, not gravel: no edge in it, the longer it gives the duller
    matter.muffle(dug, &.{ .{ 0, 3800 }, .{ long, 1500 } });
    try track.speak(dug, 0, share * 1.15, 0);
}

/// one goes down on its knees: they drag through earth, wool after it
fn falls(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const all = try matter.sum(gpa, &.{
        .{ try reach_ram.dull(gpa, now, reach_ram.take(now)), 0, 0.8 },
        .{ try reach_ram.hoof(gpa, reach_ram.take(now) + 2, size(now)), 0.055, 0.6 },
        .{ try reach_ram.turf(gpa, now, reach_ram.take(now) + 4, 0.24), 0.03, 0.5 },
    });
    matter.muffle(all, &.{.{ 0, 2600 }});
    try track.speak(all, 0, now.of(.{ 0.34, 0.34, 0.36 }), 0);
}

/// nobody hit: the tongue falls from side to side in a bell that gives no tone, slower and slower
fn rattle(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const out = try signal.silence(gpa, now.of(.{ 0.33, 0.37, 0.43 }));
    var at: f32 = 0;
    var loud: f32 = 1;
    for (0..5) |k| {
        signal.add(out, try reach_ram.dead(gpa, now, reach_ram.take(now) + k), at, loud);
        at += now.of(.{ 0.05, 0.056, 0.064 }) * (1 + 0.16 * reach_ram.num(k));
        loud *= if (k % 2 == 0) 0.55 else 0.85;
    }
    try track.play(out, 0, now.of(.{ 0.24, 0.3, 0.36 }), 0);
}
