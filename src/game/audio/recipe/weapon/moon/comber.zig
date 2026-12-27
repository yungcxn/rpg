//! the wave: it stands up and rolls, holds its breath, falls over; frost runs up its crest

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
    .{ .label = "rolls1", .say = rolls, .number = 1, .seconds = &.{ 0.32, 0.39, 0.45 } },
    .{ .label = "rolls2", .say = rolls, .number = 2, .seconds = &.{ 0.32, 0.39, 0.45 } },
    .{ .label = "rolls3", .say = rolls, .number = 3, .seconds = &.{ 0.39, 0.49, 0.59 } },
    .{ .label = "rolls4", .say = rolls, .number = 4, .seconds = &.{ 0.52, 0.62, 0.72 } },
    .{ .label = "rolls5", .say = rolls, .number = 5, .seconds = &.{ 0.17, 0.2, 0.26 } },
    .{ .label = "rolls6", .say = rolls, .number = 6, .seconds = &.{ 0.2, 0.3, 0.36 } },
    .{ .label = "bump", .say = bump, .number = 1, .seconds = &.{ 0.15, 0.15, 0.15 } },
    .{ .label = "breaks1", .say = breaks, .number = 1, .seconds = &.{ 0.45, 0.8, 1.05 } },
    .{ .label = "breaks2", .say = breaks, .number = 2, .seconds = &.{ 0.5, 0.95, 1.2 } },
    .{ .label = "breaks3", .say = breaks, .number = 3, .seconds = &.{ 0.55, 0.95, 1.25 } },
    .{ .label = "breaks4", .say = breaks, .number = 4, .seconds = &.{ 0.6, 1.05, 1.45 } },
    .{ .label = "frost1", .say = frost, .number = 1, .seconds = &.{ 0, 0, 0.6 } },
    .{ .label = "frost2", .say = frost, .number = 2, .seconds = &.{ 0, 0, 0.73 } },
    .{ .label = "frost3", .say = frost, .number = 3, .seconds = &.{ 0, 0, 0.37 } },
};
pub const sounds = words.named("moon_", &said);

// seconds from its rise to its fall by level (art/weapon/moon/Tide.zig): the light, held, the
// heavy, charged; seen from above it goes less far, the light and the heavy
const stands_for = [6][3]f32{
    .{ 0.5, 0.567, 0.633 }, .{ 0.5, 0.567, 0.633 },   .{ 0.567, 0.667, 0.767 },
    .{ 0.7, 0.8, 0.9 },     .{ 0.333, 0.367, 0.433 }, .{ 0.367, 0.467, 0.533 },
};
// nothing of it is heard so long before it falls
const breath = 0.2;
// the crescent on its crest at level 3: the heavy, charged, the heavy seen from above
const rides_for = [3]f32{ 0.567, 0.7, 0.333 };

/// it rolls as long as it stands; a held breath before it falls, nothing in it
fn rolls(track: *Track, now: Cue) !void {
    const long = stands_for[now.number - 1][now.level - 1] - breath;
    const high = ([6]f32{ 0, 0.3, 0.7, 1, 0.2, 0.8 })[now.number - 1];
    const all = try turns_over(track.gpa, now, long, high);
    try track.speak(all, 0, now.of(.{ 0.48, 0.27, 0.3 }) * (1 + 0.25 * high), 0);
    try basalt.weigh(track, -27 + 3 * high + 0.5 * now.more());
}

/// the bank stands up and rolls: big stones turn over in it, slower and slower, then nothing
fn turns_over(gpa: Gpa, now: Cue, seconds: f32, high: f32) !Samples {
    const m = shingle.matters[now.level - 1];
    const s = seconds;
    const stones = try shingle.heap(gpa, basalt.take(now) + 11, .{
        .seconds = s,
        .many = &.{
            .{ 0, m.many * 2.4 },
            .{ 0.07, m.many * 1.5 },
            .{ s * 0.7, m.many },
            .{ s, m.many * 0.5 },
        },
        .size = &.{
            .{ 0, m.near },
            .{ s * 0.5, m.near * 0.72 },
            .{ s, m.near * (1.25 + 0.2 * high) },
        },
        .near = &.{ .{ 0, 9000 }, .{ 0.1, 3600 }, .{ s, 5200 } },
        .vol = &.{
            .{ 0, 1 },
            .{ 0.09, 0.5 },
            .{ s * 0.75, 0.66 },
            .{ s * 0.94, 0.5 },
            .{ s, 0.1 },
        },
        .wide = m.wide,
        .ring = m.ring,
        .rolls = 0.6,
        .clear = m.clear,
        .chips = m.chips,
        .dense = m.dense,
    });
    const under = try grist.grind(
        gpa,
        basalt.take(now) + 12,
        s,
        &.{ .{ 0, 330 }, .{ s, 120 } },
        1,
        &.{
            .{ now.of(.{ 420, 262, 141 }), 1, 0.03 },
            .{ now.of(.{ 930, 610, 318 }), 0.8, 0.018 },
            .{ now.of(.{ 2100, 1390, 803 }), 0.4, 0.008 },
        },
        &.{ .{ 0, 0.3 }, .{ s * 0.35, 1 }, .{ s * 0.85, 0.7 }, .{ s, 0 } },
    );
    // it turns over: each turn a swell, no two as long
    for ([_]Samples{ stones, under }) |samples| {
        for (samples, 0..) |*sample, i| {
            const t = signal.seconds_at(i);
            const turn = 5.2 * t + 0.9 * @sin(3.1 * t + basalt.num(basalt.take(now) % 7));
            sample.* *= 0.62 + 0.38 * @cos(std.math.tau * turn);
        }
    }
    const all = try matter.sum(gpa, &.{
        .{ stones, 0, 0.8 },
        .{ under, 0, now.of(.{ 0.2, 0.32, 0.5 }) * (0.8 + 0.3 * high) },
    });
    signal.ends(all, 0.001, 0.02);
    return all;
}

/// it takes someone up: soft, inside of it
fn bump(track: *Track, now: Cue) !void {
    const soft = try grist.struck(track.gpa, 0.12, &.{
        .{ now.of(.{ 233, 188, 142 }), 1, 0.045 },
        .{ now.of(.{ 517, 398, 311 }), 0.7, 0.03 },
        .{ now.of(.{ 1210, 930, 720 }), 0.35, 0.02 },
    }, 0.0016);
    try track.speak(soft, 0, now.of(.{ 0.17, 0.2, 0.22 }), 0);
    try basalt.weigh(track, -31 + 0.5 * now.more());
}

/// the wave falls over: what is deep first, then the white of it, then what it carried rolls out
fn breaks(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const m = shingle.matters[now.level - 1];
    const heavy = now.number > 2;
    const held = now.number % 2 == 0;
    // tap light, held light, tap heavy, held heavy
    const big = ([4]f32{ 0, 0.5, 0.65, 1 })[now.number - 1];
    // the held light at level 1 has little mist to fall: all of it at once
    const loud: f32 = if (now.level == 1 and now.number == 2) 0.95 else @max(
        0.56 + 0.44 * big,
        now.of(.{ 0, 0, 0.68 }),
    );
    const wall = try topples(gpa, now.number, now.of(.{
        150,
        98,
        71,
    }) * (1.12 - 0.17 * big), if (held)
        &.{ .{ 0, 1 }, .{ 0.024, 0.32 }, .{ 0.057, 0.12 }, .{ 0.128, 0.24 }, .{ 0.19, 0.12 } }
    else
        &.{
            .{ 0, 1 },
            .{ 0.031, 0.42 },
            .{ 0.083, 0.14 },
        }, now.of(.{ 0.08, 0.15, 0.21 }) * (0.8 + 0.4 * big));
    const crack = try matter.pieces(
        gpa,
        basalt.take(now) + 2,
        0.09,
        &.{ .{ 0, 260 }, .{ 0.09, 40 } },
        now.of(.{ 900, 560, 430 }),
        now.of(.{ 4200, 3200, 3600 }),
        now.of(.{ 0.006, 0.022, 0.02 }),
        &.{ .{ 0, 1 }, .{ 0.09, 0.2 } },
    );
    var deep = try matter.sum(gpa, &.{
        .{ wall, 0, now.of(.{ 1, 1.1, 1.25 }) },
        .{ crack, 0, now.of(.{ 0.7, 0.62, 0.55 }) },
        .{ try grist.bite(gpa, basalt.take(now), now.of(.{ 2600, 1900, 1300 }), 0.02), 0, 0.3 },
    });
    if (now.level == 3) deep = try basalt.hall(gpa, deep, 8, 0.14 + 0.08 * big);
    signal.no_offset(deep);
    // the first of it is the blow, the rest only follows
    for (deep, 0..) |*sample, i| sample.* *= 0.42 + 0.58 * @exp(-signal.seconds_at(i) / 0.045);
    try track.play(grist.press(deep, 1.5), 0, loud, 0);

    // the white: spray that is grains, thrown ahead, a breath of his mist in it
    const long = now.of(.{ 0.2, 0.34, 0.44 }) * (1 + 0.45 * big);
    const spray = try matter.pieces(
        gpa,
        basalt.take(now) + 4,
        long,
        &.{ .{ 0, 200 }, .{ 0.05, 620 }, .{ long * 0.5, 170 }, .{ long, 16 } },
        now.of(.{ 3400, 2700, 2300 }),
        now.of(.{ 8200, 7800, 7000 }),
        now.of(.{ 0.003, 0.011, 0.007 }),
        &.{ .{ 0, 0.1 }, .{ 0.045, 1 }, .{ long * 0.45, 0.32 }, .{ long, 0.03 } },
    );
    const white = try matter.sum(gpa, &.{
        .{ spray, 0, 0.75 },
        .{
            try basalt.mist(gpa, basalt.take(now), long, 0.06, now.of(.{ 4600, 3600, 2500 })),
            0,
            0.2,
        },
    });
    try track.speak(white, 0.034, now.of(.{ 0.3, 0.32, 0.44 }) + 0.1 * big, 0);

    const s = now.of(.{ 0.3, 0.62, 0.85 }) * (1 + 0.35 * big);
    const out = try shingle.heap(gpa, basalt.take(now) + 8, .{
        .seconds = s,
        .many = &.{ .{ 0, m.many * 1.6 }, .{ s * 0.3, m.many * 0.8 }, .{ s, 6 } },
        .size = &.{ .{ 0, m.near * 1.25 }, .{ s, m.near * 2.1 } },
        .near = &.{ .{ 0, 9000 }, .{ s, 3000 } },
        .vol = &.{ .{ 0, 1 }, .{ s * 0.3, 0.5 }, .{ s, 0.07 } },
        .wide = m.wide,
        .ring = m.ring * 1.2,
        .rolls = 0.75,
        .clear = m.clear,
        .chips = m.chips,
        .dense = m.dense,
    });
    const last = if (now.level == 2) try matter.sum(gpa, &.{ .{ out, 0, 0.8 }, .{
        try shingle.pots(
            gpa,
            basalt.take(now),
            &.{ .{ 0.04, 0.9 }, .{ 0.19, 0.6 }, .{ 0.27, 0.35 }, .{ 0.46, 0.25 } },
        ),
        0,
        0.2,
    } }) else out;
    try track.speak(last, 0.085, 0.28 + 0.08 * big, 0);

    if (now.level == 3 and heavy) {
        // the moon that rode on it goes under with it
        const under = try basalt.chime(gpa, 0.6, 659, 0.7);
        try track.speak(try basalt.hall(gpa, under, 8, 0.4), 0.05, 0.13, 0);
    }
    try basalt.weigh(track, -20.5 + 3.5 * big + now.more());
}

// many heavy things come down one after the other, not all at once: no single drum
fn topples(
    gpa: Gpa,
    seed: usize,
    low: f32,
    falls: []const [2]f32,
    long: f32,
) !Samples {
    const out = try signal.silence(gpa, falls[falls.len - 1][0] + long * 1.3 + 0.05);
    for (falls, 0..) |fall, k| {
        const hz = low * ([_]f32{ 1, 1.36, 0.86, 1.19, 1.52 })[(k + seed) % 5];
        const lump = try grist.struck(gpa, long * 1.3, &.{
            .{ hz, 1, long },
            .{ hz * 1.71, 0.8, long * 0.7 },
            .{ hz * 2.63, 0.6, long * 0.45 },
            .{ hz * 4.4, 0.55, long * 0.25 },
            .{ hz * 7.9, 0.35, long * 0.12 },
        }, 0.0022);
        signal.add(out, lump, fall[0], fall[1]);
    }
    signal.level(out, 0.9);
    return out;
}

/// frost runs up the wave: ticks that crowd, under them his cold chime grows out of nothing
fn frost(track: *Track, now: Cue) !void {
    const long = rides_for[now.number - 1];
    const gpa = track.gpa;
    const ticks = try matter.pieces(gpa, basalt.take(now) + 5, long, &.{
        .{ 0, 14 }, .{ long * 0.6, 60 }, .{ long, 260 },
    }, 900, 5200, 0.011, &.{ .{ 0, 0.25 }, .{ long * 0.92, 1 }, .{ long, 0 } });
    const creaks = try grist.tear(gpa, basalt.take(now) + 6, long, 11, &.{
        .{ 410, 1, 0.024 }, .{ 1130, 0.7, 0.012 }, .{ 2650, 0.5, 0.006 },
    });
    const cold = try basalt.chime(gpa, long, 196, 1);
    signal.ends(cold, 0.002, 0.02);
    const all = try matter.sum(gpa, &.{
        .{ ticks, 0, 0.7 },
        .{ creaks, 0, 0.55 },
        .{ grist.backwards(cold), 0, 0.3 },
    });
    signal.ends(all, 0.02, 0.02);
    try track.speak(try basalt.hall(gpa, all, 9, 0.2), 0, 0.42, 0);
    try basalt.weigh(track, -26);
}
