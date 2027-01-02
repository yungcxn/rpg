//! what he let go of: it comes down, moves once more, then the ground drinks it or it burns away

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const filth = @import("filth.zig");
const cables = @import("cables.zig");

const Gpa = Track.Gpa;
const Part = matter.Part;
const Samples = signal.Samples;

const said = [_]words.Row{
    .{
        .label = "gut_slaps",
        .say = of(.gut, slaps),
        .number = 1,
        .seconds = &.{ 0.34, 0.44, 0.56 },
    },
    .{
        .label = "wire_slaps",
        .say = of(.wire, slaps),
        .number = 1,
        .seconds = &.{ 0.34, 0.44, 0.56 },
    },
    .{ .label = "gulp", .say = gulp, .number = 1, .seconds = &.{ 0.28, 0.28, 0.28 } },
    .{ .label = "sparks", .say = sparks, .number = 1, .seconds = &.{ 0.26, 0.28, 0.32 } },
    .{ .label = "fuse", .say = fuse, .number = 1, .seconds = &.{ 0.68, 0.78, 0.86 } },
    .{ .label = "dries", .say = dries, .number = 1, .seconds = &.{ 0.84, 0.84, 0.9 } },
};
pub const sounds = words.named("dreck_", &said);

// a word of both matters, said of one
fn of(
    comptime stuff: cables.Stuff,
    comptime word: fn (*Track, Cue, cables.Stuff) Track.Error!void,
) *const fn (*Track, Cue) Track.Error!void {
    return struct {
        fn say(track: *Track, now: Cue) Track.Error!void {
            return word(track, now, stuff);
        }
    }.say;
}

// it comes down: a wet rope coil on coil, or loose cables one over the other
fn slaps(track: *Track, now: Cue, stuff: cables.Stuff) !void {
    const gpa = track.gpa;
    // half a man up
    const high = 0.5;
    const l = now.level - 1;
    const seed = filth.take(now);
    var parts: std.ArrayList(Part) = .empty;
    switch (stuff) {
        .gut => {
            const falls: []const [3]f32 = switch (l) {
                0 => &.{ .{ 0, 1, 1 }, .{ 0.087, 1.25, 0.5 } },
                1 => &.{ .{ 0, 1, 1 }, .{ 0.066, 1.2, 0.6 }, .{ 0.17, 0.9, 0.55 } },
                else => &.{
                    .{ 0, 1, 1 },
                    .{ 0.08, 0.84, 0.8 },
                    .{ 0.13, 1.3, 0.4 },
                    .{ 0.25, 0.95, 0.5 },
                },
            };
            const low = now.of(.{ 190, 150, 112 }) * (1.15 - 0.3 * high);
            for (falls, 0..) |one, k| try parts.append(gpa, .{ try filth.slap(
                gpa,
                seed + k,
                low * one[1],
                now.of(.{ 2300, 1700, 1150 }) * one[1] * (0.7 + 0.6 * high),
                0.03 - 0.018 * high,
                3 + l,
            ), one[0] * (0.8 + 0.3 * high), one[2] });
            const long = now.of(.{ 0.14, 0.22, 0.32 }) * (1.3 - 0.5 * high);
            try parts.append(gpa, .{ try filth.drag(
                gpa,
                seed + 6,
                long,
                &.{ .{ 0, 1 }, .{ long, 0.25 } },
                now.of(.{ 1600, 1150, 700 }),
                0.8,
                cables.hides[l],
            ), 0.02, 0.6 - 0.35 * high });
        },
        .wire => {
            // just behind the room's answers, or knock and answer flutter
            const falls: []const [3]f32 = switch (l) {
                0 => &.{ .{ 0, 1, 1 }, .{ 1, 1.5, 0.5 }, .{ 3, 1.25, 0.4 } },
                1 => &.{ .{ 0, 1, 1 }, .{ 1, 0.85, 0.7 }, .{ 2, 1.6, 0.35 }, .{ 4, 1.2, 0.4 } },
                else => &.{
                    .{ 0, 1, 1 },     .{ 1, 0.8, 0.8 },  .{ 2, 1.35, 0.4 },
                    .{ 4, 0.9, 0.6 }, .{ 5, 1.5, 0.25 },
                },
            };
            const low = now.of(.{ 260, 205, 140 });
            for (falls, 0..) |one, k| {
                // two or three strands lie down as one
                for ([_]f32{ 0, 0.0045, 0.012 }, [_]f32{ 1, 1.38, 0.79 }, 0..) |late, way, n| {
                    if (n > l and n > 1) break;
                    const dry = 0.45 - 0.1 * filth.num(n);
                    const at = low * one[1] * way;
                    const hit = try cables.knock(gpa, seed + 3 * k + 31 * n, at, dry);
                    const loud = one[2] * (1 - 0.25 * filth.num(n)) * (0.8 + 0.3 * high);
                    try parts.append(gpa, .{ hit, filth.behind(filth.room * one[0]) + late, loud });
                }
            }
            const long = now.of(.{ 0.22, 0.3, 0.4 });
            try parts.append(gpa, .{ try filth.crumbs(
                gpa,
                seed + 90,
                long,
                &.{.{ 0, 760 }},
                now.of(.{ 1100, 820, 560 }),
                now.of(.{ 3800, 3300, 2600 }),
                0.006,
                &.{ .{ 0, 1 }, .{ long * 0.4, 0.45 }, .{ long, 0 } },
            ), 0.004, 0.55 - 0.2 * high });
            // the plug at its end is steel
            const plug = try grist.struck(gpa, 0.12, &.{
                .{ 870 * now.of(.{ 1.3, 1, 0.7 }), 0.7, 0.05 },
                .{ 1490 * now.of(.{ 1.3, 1, 0.7 }), 1, 0.06 },
                .{ 2610 * now.of(.{ 1.3, 1, 0.7 }), 0.8, 0.04 },
                .{ 4170 * now.of(.{ 1.2, 1, 0.8 }), 0.5, 0.02 },
            }, 0.0003);
            try parts.append(gpa, .{ plug, 0.094, 0.3 });
            try parts.append(gpa, .{ try filth.thud(gpa, low * 0.7, 0.13, 0.003), 0, 0.6 });
        },
    }
    const all = grist.press(try matter.sum(gpa, parts.items), 1.5);
    try track.play(all, 0, 0.32, 0);
}

/// what is left in it goes down once: it shuts, then it settles
fn gulp(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const low = now.of(.{ 205, 168, 132 });
    const all = try matter.sum(gpa, &.{
        .{ try filth.slap(gpa, 400 + l, low * 1.5, 1100, 0.014, 2), 0, 0.7 },
        .{ try filth.drag(
            gpa,
            402 + l,
            0.12,
            &.{ .{ 0, 0.9 }, .{ 0.12, 0.3 } },
            620,
            0.5,
            cables.hides[l],
        ), 0.02, 0.5 },
        .{ try filth.thud(gpa, low, 0.12, 0.006), 0.097, 1 },
        .{ try filth.slap(gpa, 406 + l, low, 700, 0.02, 3), 0.1, 0.5 },
    });
    try track.speak(all, 0, 0.42, 0);
}

fn sparks(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const second = 0.05 + 0.04 * filth.num(now.level - 1);
    const all = try matter.sum(gpa, &.{
        .{ try arc(gpa, filth.take(now), now.of(.{ 3700, 2600, 1800 }), 0.05), 0, 1 },
        .{ try arc(gpa, filth.take(now) + 1, now.of(.{ 2900, 1900, 1250 }), second), 0.164, 0.9 },
    });
    try track.play(all, 0, 0.56, 0);
}

/// it burns along the strands from the ends: snaps that overtake each other, then ash falls in
fn fuse(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const long = now.of(.{ 0.42, 0.52, 0.62 });
    const out = try signal.silence(gpa, long + 0.3);
    var rng = filth.rng_of(filth.take(now));
    // two to four of them, each a little behind and on another strand
    for (0..2 + l) |runner| {
        const own = now.of(.{ 2800, 2050, 1400 }) * (0.8 + 0.27 * filth.num(runner));
        var when: f32 = 0.045 * filth.num(runner);
        var k: usize = 0;
        while (when < long) : (k += 1) {
            const loud = (0.45 + 0.55 * signal.chance(&rng)) * (0.5 + 0.5 * when / long);
            const lasts = 0.02 + 0.03 * signal.chance(&rng);
            const one = try arc(gpa, 500 + 31 * runner + k, own, lasts);
            signal.add(out, one, when, loud);
            when += 0.05 + 0.13 * signal.chance(&rng);
        }
    }
    const under = try filth.crumbs(
        gpa,
        520 + l,
        long,
        &.{.{ 0, 900 }},
        now.of(.{ 1300, 950, 700 }),
        now.of(.{ 4200, 3600, 2900 }),
        0.0022,
        &.{ .{ 0, 0.2 }, .{ long * 0.85, 1 }, .{ long, 0.2 } },
    );
    signal.add(out, under, 0, 0.35);
    signal.add(out, try ash(gpa, 530 + l, now.of(.{ 700, 540, 400 })), long - 0.02, 0.6);
    signal.level(out, 0.9);
    try track.play(out, 0, 0.36, 0);
}

/// the ground drinks it: skin dries and cracks, shrinks, and is sucked in with one breath
fn dries(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const l = now.level - 1;
    const long: f32 = 0.62;
    const crust = try filth.crumbs(
        gpa,
        540 + l,
        long,
        &.{ .{ 0, 700 }, .{ long * 0.6, 1100 }, .{ long, 640 } },
        now.of(.{ 1700, 1000, 520 }),
        now.of(.{ 5200, 4000, 2300 }),
        now.of(.{ 0.002, 0.004, 0.009 }),
        &.{ .{ 0, 0.4 }, .{ long * 0.45, 0.8 }, .{ long * 0.7, 0.5 }, .{ long, 0 } },
    );
    const out = try signal.silence(gpa, 0.86);
    signal.add(out, crust, 0, 1.0);
    // skins that split as they shrink, each its own
    var rng = filth.rng_of(545 + l);
    var when: f32 = 0.05;
    var k: usize = 0;
    while (when < long * 0.85) : (k += 1) {
        const way = 0.7 + 0.8 * signal.chance(&rng);
        const hz = now.of(.{ 1500, 980, 640 }) * way;
        const one = try filth.tack(gpa, 550 + k, hz, 0.03, 0.014);
        signal.add(out, one, when, 0.25 + 0.38 * signal.chance(&rng));
        when += 0.05 + 0.1 * signal.chance(&rng);
    }
    const breath = try matter.rush(
        gpa,
        560 + l,
        0.42,
        &.{ .{ 0, 700 }, .{ 0.3, now.of(.{ 1500, 1150, 820 }) }, .{ 0.42, 900 } },
        0.7,
        &.{ .{ 0, 0 }, .{ 0.2, 0.4 }, .{ 0.33, 1 }, .{ 0.39, 0.25 }, .{ 0.42, 0 } },
    );
    signal.add(out, breath, 0.34, 0.5);
    signal.add(out, try filth.thud(gpa, now.of(.{ 170, 140, 112 }), 0.09, 0.006), 0.74, 0.35);
    signal.level(out, 0.9);
    try track.speak(out, 0, 0.42, 0);
}

/// a spark jumps: one hard snap and the air it tore
fn arc(gpa: Gpa, seed: usize, hz: f32, long: f32) !Samples {
    const snap = try grist.bite(gpa, seed, hz, 0.012);
    const body = try grist.struck(gpa, 0.04, &.{
        .{ hz * 0.17, 1, 0.034 },
        .{ hz * 0.31, 1, 0.024 },
        .{ hz * 0.67, 0.6, 0.012 },
    }, 0.0006);
    const air = try filth.rend(
        gpa,
        seed + 1,
        long,
        &.{.{ 0, 1600 }},
        &.{.{ 0, hz * 0.6 }},
        1,
        &.{ .{ 0, 1 }, .{ long * 0.4, 0.3 }, .{ long, 0 } },
    );
    return matter.sum(gpa, &.{ .{ snap, 0, 0.6 }, .{ body, 0, 1 }, .{ air, 0.002, 0.3 } });
}

fn ash(gpa: Gpa, seed: usize, low: f32) !Samples {
    return filth.crumbs(
        gpa,
        seed,
        0.26,
        &.{.{ 0, 800 }},
        low,
        low * 4,
        0.003,
        &.{ .{ 0, 0.5 }, .{ 0.05, 1 }, .{ 0.26, 0 } },
    );
}
