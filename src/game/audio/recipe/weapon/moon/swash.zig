//! ebb and flood: loose stones drawn in to his feet, pushed out again; the stone's own blows

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const basalt = @import("basalt.zig");
const shingle = @import("shingle.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;

const said = [_]words.Row{
    .{ .label = "reaps", .say = reaps, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "turns", .say = turns, .number = 1, .seconds = &.{ 0.17, 0.18, 0.2 } },
    .{ .label = "scoops", .say = scoops, .number = 1, .seconds = &.{ 0.2, 0.23, 0.27 } },
    .{ .label = "cleaves", .say = cleaves, .number = 1, .seconds = &.{ 0.2, 0.21, 0.23 } },
    .{ .label = "struck", .say = struck, .number = 1, .seconds = &.{
        0.2, 0.25, 0.32, 0.2, 0.25, 0.32,
    } },
    .{ .label = "digs1", .say = digs, .number = 1, .seconds = &.{ 0.25, 0.35, 0.45 } },
    .{ .label = "digs2", .say = digs, .number = 2, .seconds = &.{ 0.35, 0.45, 0.55 } },
    .{ .label = "ebb1", .say = ebb, .number = 1, .seconds = &.{ 0.465, 0.465, 0.465 } },
    .{ .label = "ebb2", .say = ebb, .number = 2, .seconds = &@as([6]f32, @splat(0.465)) },
    .{ .label = "tow1", .say = tow, .number = 1, .seconds = &.{ 0.52, 0.52, 0.52 } },
    .{ .label = "tow2", .say = tow, .number = 3, .seconds = &.{ 0.52, 0.52, 0.52 } },
    .{ .label = "home", .say = home, .number = 1, .seconds = &.{ 0, 0, 0.75 } },
    .{ .label = "flood", .say = flood, .number = 1, .seconds = &@as([6]f32, @splat(0.55)) },
};
pub const sounds = words.named("moon_", &said);

/// the long low draw: the stone's edge goes through the grass, nobody is touched
fn reaps(track: *Track, now: Cue) !void {
    const long = 0.24;
    const edge = try grist.grind(
        track.gpa,
        basalt.take(now),
        long,
        &.{ .{ 0, 480 }, .{ 0.13, 760 }, .{ long, 260 } },
        1,
        &.{
            .{ now.of(.{ 1240, 890, 520 }), 1, 0.012 },
            .{ now.of(.{ 2870, 2140, 1290 }), 0.8, 0.008 },
            .{ now.of(.{ 5100, 4300, 2900 }), 0.5, 0.004 },
        },
        &.{ .{ 0, 0.05 }, .{ 0.11, 1 }, .{ 0.15, 0.5 }, .{ long, 0 } },
    );
    const way = try basalt.air(track.gpa, basalt.take(now) + 1, .{
        .peak = 0.112,
        .gone = now.of(.{ 0.07, 0.09, 0.12 }),
        .low = now.of(.{ 520, 420, 300 }),
        .top = now.of(.{ 1900, 1700, 1150 }),
        .edge = now.of(.{ 0.1, 0.5, 0.25 }),
    });
    const both = try matter.sum(track.gpa, &.{ .{ edge, 0, 0.45 }, .{ way, 0, 0.6 } });
    try track.speak(both, 0, 0.26, 0);
    try basalt.weigh(track, -28.5 + 0.5 * now.more());
}

fn turns(track: *Track, now: Cue) !void {
    const way = try basalt.air(track.gpa, basalt.take(now) + 3, .{
        .peak = 0.108,
        .gone = now.of(.{ 0.05, 0.06, 0.08 }),
        .low = now.of(.{ 800, 640, 430 }),
        .top = now.of(.{ 2300, 3100, 1350 }),
        .edge = now.of(.{ 0, 1.2, 0.3 }),
        .steep = 3.2,
    });
    try track.speak(way, 0, 0.24, 0);
    try basalt.weigh(track, -28 + 0.5 * now.more());
}

/// from below and up through them: it lifts what will be the wave
fn scoops(track: *Track, now: Cue) !void {
    const way = try basalt.air(track.gpa, basalt.take(now) + 7, .{
        .peak = 0.112,
        .gone = now.of(.{ 0.08, 0.11, 0.15 }),
        .low = now.of(.{ 260, 210, 160 }),
        .top = now.of(.{ 1500, 1250, 860 }),
        .edge = now.of(.{ 0, 0.3, 0.15 }),
        .steep = 2,
    });
    try track.speak(way, 0, 0.26, 0);
    try basalt.weigh(track, -28 + 0.5 * now.more());
}

fn cleaves(track: *Track, now: Cue) !void {
    const way = try basalt.air(track.gpa, basalt.take(now) + 8, .{
        .peak = 0.142,
        .gone = now.of(.{ 0.05, 0.06, 0.08 }),
        .low = now.of(.{ 300, 230, 150 }),
        .top = now.of(.{ 1700, 1300, 900 }),
        .edge = now.of(.{ 0.05, 0.3, 0.15 }),
        .steep = 3,
    });
    try track.speak(way, 0, 0.3, 0);
    try basalt.weigh(track, -27 + 0.5 * now.more());
}

/// the stone's back meets who lies at his feet
fn struck(track: *Track, now: Cue) !void {
    const blow = try basalt.knock(track.gpa, basalt.take(now) + 4, .{
        .low = now.of(.{ 390, 285, 196 }),
        .weight = now.of(.{ 0.4, 0.6, 0.7 }),
        .crack = 0.7,
        .long = now.of(.{ 0.06, 0.1, 0.15 }),
    });
    try track.play(blow, 0, now.of(.{ 0.5, 0.44, 0.42 }), 0);
    try basalt.weigh(track, -21.5 + 0.5 * now.more());
}

fn digs(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const m = shingle.matters[now.level - 1];
    const held: f32 = if (now.number == 2) 1 else 0;
    const knock = try basalt.knock(gpa, basalt.take(now) + 1, .{
        .low = now.of(.{ 270, 205, 148 }) * (1 - 0.12 * held),
        .weight = 0.55 + 0.25 * held,
        .crack = 0.8,
        .long = now.of(.{ 0.07, 0.11, 0.16 }) * (1 + 0.3 * held),
    });
    // it goes into a heap of loose stones: they give, then what flew up comes down
    const s = now.of(.{ 0.1, 0.13, 0.17 }) * (1 + 0.7 * held);
    const heap = try shingle.heap(gpa, basalt.take(now) + 2, .{
        .seconds = s,
        .many = &.{ .{ 0, m.many * 8 }, .{ s, m.many } },
        .size = &.{ .{ 0, m.near * 0.9 }, .{ s, m.near * 1.5 } },
        .near = &.{.{ 0, 12000 }},
        .vol = &.{ .{ 0, 1 }, .{ 0.03, 0.5 }, .{ s * 0.5, 0.3 + 0.2 * held }, .{ s, 0.1 } },
        .wide = m.wide * 1.2,
        .ring = m.ring,
        .rolls = 0.2,
        .clear = m.clear * 0.7,
        .chips = m.chips,
        .dense = m.dense,
    });
    try track.play(try matter.sum(gpa, &.{
        .{ knock, 0, 1 },
        .{ heap, 0.003, 0.46 + 0.06 * held },
    }), 0, 0.56 - 0.06 * held, 0);
    try basalt.weigh(track, -22 + now.more() + now.nth());
}

fn ebb(track: *Track, now: Cue) !void {
    const first = now.number == 1;
    const way: Tide = if (first)
        .{ .seconds = 0.41, .far = 0.6, .mass = 0.3, .ends = 1 }
    else
        .{ .seconds = 0.41, .far = 0.2, .mass = 0.6, .ends = 1.15 };
    const all = try ebbs(track.gpa, now, basalt.take(now) + 2, way);
    try track.speak(
        all,
        0,
        now.of(.{ 0.44, 0.33, 0.44 }) * @as(f32, if (first) 1 else 1.1),
        0,
    );
    try basalt.weigh(track, -26 + 0.5 * (now.more() + now.nth()));
}

/// three long ones for the held heavy, each from nearer, with more in it
fn tow(track: *Track, now: Cue) !void {
    const n = basalt.num(now.number) - 1;
    const all = try ebbs(track.gpa, now, basalt.take(now) + 5, .{
        .seconds = 0.465,
        .far = 1 - 0.4 * n,
        .mass = 0.3 + 0.5 * n,
        .ends = 0.45 + 0.4 * n,
    });
    try track.speak(all, 0, now.of(.{ 0.32, 0.26, 0.32 }) + 0.05 * n, 0);
    try basalt.weigh(track, -28.5 + now.nth() + 0.5 * now.more());
}

/// level 3: it comes by itself, from far out, slow, with him in it
fn home(track: *Track, now: Cue) !void {
    const all = try ebbs(track.gpa, now, basalt.take(now) + 9, .{
        .seconds = 0.63,
        .far = 1,
        .mass = 1,
        .ends = 1.25,
    });
    const wide = try basalt.hall(track.gpa, all, 6, 0.14);
    try track.speak(wide, 0, 0.56, 0);
    try basalt.weigh(track, -23);
}

fn flood(track: *Track, now: Cue) !void {
    const all = try floods(track.gpa, now, basalt.take(now) + 6, 0.4);
    try track.speak(all, 0, now.of(.{ 0.54, 0.46, 0.44 }), 0);
    try basalt.weigh(track, -24.5 + 0.5 * now.more());
}

const Tide = struct {
    seconds: f32,
    // 0 to 1: how far out it starts, how much comes along, how hard it ends
    far: f32,
    mass: f32,
    ends: f32,
};

/// in: from far, thin and dull, to near, big and clear, faster and faster; then it lies still
fn ebbs(gpa: Gpa, now: Cue, seed: usize, way: Tide) !Samples {
    const m = shingle.matters[now.level - 1];
    const s = way.seconds;
    const quiet = 0.15 - 0.08 * way.far;
    const stones = try shingle.heap(gpa, seed, .{
        .seconds = s,
        .many = &.{
            .{ 0, m.many * 0.6 },
            .{ s * 0.5, m.many },
            .{ s, m.many * (1.7 + way.mass) },
        },
        .size = &.{ .{ 0, m.far }, .{ s * 0.55, (m.far + m.near) * 0.5 }, .{ s, m.near } },
        .near = &.{ .{ 0, 2600 - 1100 * way.far }, .{ s * 0.6, 5200 }, .{ s, 12000 } },
        .vol = &.{ .{ 0, quiet }, .{ s * 0.45, quiet + 0.16 }, .{ s * 0.8, 0.62 }, .{ s, 1 } },
        .wide = m.wide,
        .ring = m.ring,
        .rolls = m.rolls,
        .clear = m.clear,
        .chips = m.chips,
        .dense = m.dense,
    });
    // they run up on each other at his feet, and that is the end of it
    const stops = try shingle.heap(gpa, seed + 3, .{
        .seconds = 0.035,
        .many = &.{ .{ 0, 260 }, .{ 0.035, 120 } },
        .size = &.{ .{ 0, m.near * 0.8 }, .{ 0.035, m.near * 0.62 } },
        .near = &.{.{ 0, 12000 }},
        .vol = &.{ .{ 0, 1 }, .{ 0.035, 0.7 } },
        .wide = 0.45,
        .ring = m.ring * 0.8,
        .rolls = 0,
        .clear = m.clear,
        .chips = m.chips,
        .dense = m.dense,
    });
    const feet = try grist.struck(gpa, 0.12, &.{
        .{ now.of(.{ 260, 205, 118 }), 1, 0.05 },
        .{ now.of(.{ 610, 447, 251 }), 0.8, 0.035 },
        .{ now.of(.{ 1390, 1010, 590 }), 0.5, 0.025 },
    }, 0.0012);
    const dragged = switch (now.level) {
        // the grass is combed: a thin dry thing, no wind
        1 => try shingle.grass(gpa, seed + 5, s, true),
        2 => try shingle.pots(gpa, seed, &.{
            .{ s * 0.42, 0.35 }, .{ s * 0.71, 0.6 }, .{ s * 0.96, 1 },
        }),
        else => try shingle.hauled(gpa, seed + 5, s, true),
    };
    const all = try matter.sum(gpa, &.{
        .{ stones, 0, now.of(.{ 0.7, 0.75, 0.75 }) },
        .{ dragged, 0, now.of(.{ 0.22, 0.3, 0.42 }) * (0.7 + 0.5 * way.mass) },
        .{ stops, s - 0.016, 0.8 * way.ends },
        .{ feet, s - 0.004, now.of(.{ 0.3, 0.5, 0.75 }) * way.ends },
    });
    const still = all[0..@min(all.len, signal.samples_in(s + 0.055))];
    signal.ends(still, 0, 0.03);
    return still;
}

/// out: the push first, all of it at once, then what rolls furthest, further apart and further off
fn floods(gpa: Gpa, now: Cue, seed: usize, seconds: f32) !Samples {
    const m = shingle.matters[now.level - 1];
    const s = seconds * 1.12;
    const stones = try shingle.heap(gpa, seed, .{
        .seconds = s,
        .many = &.{
            .{ 0, m.many * 2.6 },
            .{ 0.05, m.many * 1.2 },
            .{ s * 0.4, m.many * 0.45 },
            .{ s, 9 },
        },
        .size = &.{ .{ 0, m.near * 0.8 }, .{ s * 0.3, m.near * 1.35 }, .{ s, m.far * 1.15 } },
        .near = &.{ .{ 0, 13000 }, .{ s * 0.35, 6500 }, .{ s, 2700 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.06, 0.62 }, .{ s * 0.4, 0.3 }, .{ s, 0.09 } },
        .wide = m.wide,
        .ring = m.ring * 1.25,
        .rolls = 0.8,
        .clear = m.clear,
        .chips = m.chips,
        .dense = m.dense,
    });
    const goes = switch (now.level) {
        1 => try shingle.grass(gpa, seed + 5, s * 0.7, false),
        2 => try shingle.pots(gpa, seed + 2, &.{
            .{ 0.05, 1 }, .{ s * 0.33, 0.5 }, .{ s * 0.52, 0.28 },
        }),
        else => try shingle.hauled(gpa, seed + 5, s * 0.6, false),
    };
    return matter.sum(gpa, &.{
        .{ stones, 0, 0.8 },
        .{ goes, 0, now.of(.{ 0.22, 0.34, 0.34 }) },
    });
}
