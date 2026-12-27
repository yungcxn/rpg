//! the bridge taken up again: a heave that fails, one that tears, the shoulder, the long end

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const clang = @import("clang.zig");

const Mode = matter.Mode;
const Samples = signal.Samples;

const said = [_]words.Row{
    .{ .label = "grips", .say = grips, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "strains", .say = strains, .number = 1, .seconds = &.{ 0.13, 0.13, 0.13 } },
    .{ .label = "sinks", .say = sinks, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "tears", .say = tears, .number = 1, .seconds = &.{ 0.58, 0.74, 0.76 } },
    .{ .label = "shoulders", .say = shoulders, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{ .label = "knocks", .say = knocks, .number = 1, .seconds = &.{ 0.42, 0.55, 0.36 } },
    .{ .label = "rolls", .say = rolls, .number = 1, .seconds = &.{ 0.4, 0.4, 0.4 } },
    .{ .label = "turns", .say = turns, .number = 1, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{
        .label = "steps",
        .say = sways,
        .number = 1,
        .seconds = &.{ 0.16, 0.16, 0.16, 0.16, 0.16, 0.16 },
    },
};
pub const sounds = words.named("bridge_", &said);

fn seed_of(now: Cue) usize {
    return now.level * 100 + now.before * 7 + 3;
}

// hands go in under it: gloves on rust, turf brushed aside
fn grips(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 110;
    const pats = try clang.dead(gpa, now, seed, &.{
        .{ .at = 0.004, .loud = 0.7, .dull = 0.003 },
        .{ .at = 0.047, .loud = 1, .dull = 0.0036 },
    }, 620);
    const brush = try clang.earth(
        gpa,
        seed + 1,
        0.14,
        &.{ .{ 0, 700 }, .{ 0.05, 1500 }, .{ 0.14, 600 } },
        &.{ .{ 0, 0 }, .{ 0.03, 0.8 }, .{ 0.07, 1 }, .{ 0.14, 0 } },
    );
    const all = try matter.sum(gpa, &.{ .{ pats, 0, 0.7 }, .{ brush, 0, 0.6 } });
    try track.speak(all, 0, 0.1, 0);
}

// the first heave: it takes the load, the joints crowd, the ground sucks at it and does not
// let go
fn strains(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 120;
    const long = 0.08;
    const joints = try clang.groan(
        gpa,
        seed,
        long,
        now.level + 6,
        &.{ .{ 0, now.of(.{ 130, 170, 90 }) }, .{ long, now.of(.{ 260, 320, 190 }) } },
        clang.rings[now.level - 1],
        &.{ .{ 0, 0.5 }, .{ long * 0.8, 1 }, .{ long, 0.7 } },
    );
    const slips = try clang.creak(
        gpa,
        seed + 3,
        long - 0.02,
        &.{ .{ 0, 40 }, .{ long, now.of(.{ 130, 170, 100 }) } },
        &.{
            .{ 890, 0.7, 0.03 },
            .{ 1340, 0.8, 0.024 },
            .{ 1930, 0.9, 0.018 },
            .{ 2720, 0.8, 0.012 },
            .{ 3890, 0.6, 0.008 },
            .{ 1610, 0.8, 0.02 },
            .{ 2310, 0.7, 0.014 },
            .{ 3260, 0.6, 0.01 },
            .{ 4700, 0.4, 0.007 },
        },
        &.{ .{ 0, 0.5 }, .{ long, 1 } },
    );
    const holds = try clang.earth(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 220 }, .{ long, 720 } },
        &.{ .{ 0, 0.3 }, .{ long * 0.85, 1 }, .{ long, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ joints, 0, 0.55 },
        .{ slips, 0, 0.5 },
        .{ holds, 0, 0.6 },
        .{ try breath(gpa, seed + 2, long, 1300), 0, 0.3 },
    });
    try track.play(all, 0, 0.27, 0);
}

// and back into its trench: earth under it, so a dull thing without an edge
fn sinks(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 130;
    const all = try matter.sum(gpa, &.{
        .{ try clang.mass(gpa, seed, now.of(.{ 86, 78, 63 }), 0.17), 0, 0.95 },
        .{
            try clang.dead(gpa, now, seed + 1, &.{
                .{ .at = 0, .loud = 1, .dull = 0.0034 },
                .{ .at = 0.026, .loud = 0.6, .dull = 0.003 },
            }, now.of(.{ 640, 760, 520 })),
            0,
            0.7,
        },
        .{
            try clang.earth(
                gpa,
                seed + 2,
                0.16,
                &.{ .{ 0, 700 }, .{ 0.16, 220 } },
                &.{ .{ 0, 0.7 }, .{ 0.02, 1 }, .{ 0.16, 0 } },
            ),
            0,
            0.45,
        },
    });
    signal.ends(all, 0.0015, 0.03);
    try track.speak(all, 0, now.of(.{ 0.23, 0.29, 0.25 }), 0);
}

// the second: the ground gives it up: roots and earth part from the near end to the far one,
// it groans from end to end, and then the trench's walls come off it for a while
fn tears(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const seed = seed_of(now) + 140;
    const long = now.of(.{ 0.1, 0.19, 0.19 });
    const rows = [3][]const Mode{
        &.{ .{ 158, 1, 0.06 }, .{ 342, 0.8, 0.04 }, .{ 870, 0.4, 0.02 } },
        &.{ .{ 121, 1, 0.08 }, .{ 254, 1, 0.055 }, .{ 565, 0.5, 0.03 } },
        &.{
            .{ 137, 1, 0.08 },
            .{ 311, 0.9, 0.05 },
            .{ 790, 0.7, 0.03 },
            .{ 1950, 0.4, 0.012 },
        },
    };
    const roots = try clang.rips(gpa, seed, long, 7 + 2 * level, rows[level]);
    const wide = try clang.earth(
        gpa,
        seed + 1,
        long + 0.06,
        &.{ .{ 0, 300 }, .{ long, now.of(.{ 1500, 1900, 1100 }) }, .{ long + 0.06, 700 } },
        &.{ .{ 0, 0.3 }, .{ long * 0.85, 1 }, .{ long + 0.06, 0 } },
    );
    const joints = try clang.groan(
        gpa,
        seed + 2,
        long + 0.03,
        now.level + 5,
        &.{ .{ 0, now.of(.{ 100, 130, 88 }) }, .{ long, now.of(.{ 220, 290, 170 }) } },
        clang.rings[level],
        &.{ .{ 0, 0.4 }, .{ long * 0.7, 1 }, .{ long + 0.03, 0.2 } },
    );
    const turf = try clang.crumbs(
        gpa,
        seed + 6,
        long,
        &.{ .{ 0, 90 }, .{ long, 420 } },
        900,
        4200,
        0.014,
        &.{ .{ 0, 0.2 }, .{ long * 0.85, 1 }, .{ long, 0.3 } },
    );
    const lifted = try matter.sum(gpa, &.{
        .{ roots, 0, 0.75 },
        .{ wide, 0, 0.6 },
        .{ joints, 0, 0.45 },
        .{ turf, 0, 0.35 },
        .{ try clang.mass(gpa, seed + 3, now.of(.{ 101, 93, 77 }), long), 0, 0.24 },
        .{ try breath(gpa, seed + 4, long + 0.1, 1150), 0.02, 0.22 },
    });
    try track.play(lifted, 0, 0.31, 0);
    const clods = try earth_falls(gpa, now, seed + 5, now.of(.{ 0.5, 0.6, 0.62 }));
    try track.play(clods, long * 0.7, now.of(.{ 0.11, 0.13, 0.13 }), 0);
}

// it lands on him: cloth and bone stop the iron dead, his feet go into the ground, and it
// scrapes on along his shoulder until it tips
fn shoulders(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const seed = seed_of(now) + 150;
    const slide = now.of(.{ 0.167, 0.133, 0.133 });
    const stopped = try clang.dead(gpa, now, seed, &.{
        .{ .at = 0, .loud = 1, .dull = 0.0013 },
        .{ .at = 0.016, .loud = 0.65, .dull = 0.0016 },
    }, 4200);
    const scrape = try clang.groan(
        gpa,
        seed + 1,
        slide,
        now.level + 4,
        &.{ .{ 0, now.of(.{ 180, 230, 140 }) }, .{ slide, now.of(.{ 200, 250, 155 }) } },
        clang.rings[level],
        &.{ .{ 0, 0 }, .{ slide * 0.6, 1 }, .{ slide, 0.3 } },
    );
    const cloth = try clang.earth(
        gpa,
        seed + 2,
        slide,
        &.{ .{ 0, 600 }, .{ slide * 0.6, 1400 }, .{ slide, 700 } },
        &.{ .{ 0, 0.7 }, .{ slide * 0.25, 0.4 }, .{ slide * 0.65, 0.9 }, .{ slide, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ stopped, 0, 0.85 },
        .{ try clang.mass(gpa, seed + 3, now.of(.{ 109, 101, 84 }), 0.14), 0, 0.85 },
        .{ scrape, 0.01, 0.34 },
        .{ cloth, 0, 0.3 },
        .{ try grist.bite(gpa, seed + 4, now.of(.{ 3100, 3900, 2300 }), 0.02), 0, 0.3 },
    });
    signal.ends(all, 0.001, 0.02);
    try track.play(all, 0, 0.21, 0);
}

// past its middle it tips, and the long end knocks on the ground behind him: the only one of
// the three that may ring, for nobody holds that end
fn knocks(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const seed = seed_of(now) + 160;
    const free = try clang.driven(
        gpa,
        try clang.pushes(gpa, seed, now.of(.{ 0.42, 0.55, 0.36 }), &.{
            .{ .at = 0, .loud = 1, .dull = 0.0016 },
            .{ .at = 0.031, .loud = 0.5, .dull = 0.0013 },
        }),
        clang.rings[level],
        seed + 1,
        null,
    );
    matter.muffle(free, &.{ .{ 0, 2400 }, .{ 0.3, 1100 } });
    for (free, 0..) |*sample, i| sample.* *= signal.decay(signal.seconds_at(i), 0.6);
    signal.level(free, 0.9);
    const all = try matter.sum(gpa, &.{
        .{ try clang.mass(gpa, seed + 2, now.of(.{ 80, 72, 58 }), 0.18), 0, 0.8 },
        .{ free, 0, 0.42 },
        .{ try clang.gravel(gpa, seed + 3, 0.09, 420, 2800), 0, 0.3 },
        .{ try clang.sheds(gpa, now, 0.3, 0.5), 0.03, 0.12 },
    });
    signal.ends(all, 0.001, 0.06);
    try track.play(all, 0, 0.24, 0);
}

// a roll, with a bridge on his arm: his back on the ground, then it comes after him
fn rolls(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 170;
    const long = 0.4;
    const stone = try clang.groan(
        gpa,
        seed,
        long,
        9,
        &.{ .{ 0, 60 }, .{ long * 0.4, 190 }, .{ long, 70 } },
        clang.bodies[now.level - 1],
        &.{
            .{ 0, 0.1 },
            .{ long * 0.35, 1 },
            .{ long * 0.55, 0.45 },
            .{ long * 0.75, 0.9 },
            .{ long, 0 },
        },
    );
    const ground = try clang.crumbs(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 40 }, .{ long * 0.4, 260 }, .{ long, 60 } },
        240,
        2400,
        0.018,
        &.{ .{ 0, 0.2 }, .{ long * 0.4, 1 }, .{ long, 0.1 } },
    );
    const cloth = try clang.earth(
        gpa,
        seed + 2,
        0.22,
        &.{ .{ 0, 1300 }, .{ 0.22, 500 } },
        &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.22, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ cloth, 0, 0.6 },
        .{ try clang.mass(gpa, seed + 3, 118, 0.12), 0.07, 0.6 },
        .{ stone, 0, 0.6 },
        .{ ground, 0, 0.4 },
    });
    try track.play(all, 0, 0.15, 0);
}

// he turns and it comes round with him, over his head: slow air, one long joint
fn turns(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 180;
    const air = try clang.earth(
        gpa,
        seed,
        0.24,
        &.{ .{ 0, 300 }, .{ 0.12, now.of(.{ 850, 1100, 620 }) }, .{ 0.24, 350 } },
        &.{ .{ 0, 0 }, .{ 0.12, 1 }, .{ 0.24, 0 } },
    );
    const joints = try clang.groan(
        gpa,
        seed + 1,
        0.22,
        now.level + 2,
        &.{ .{ 0, 80 }, .{ 0.22, 140 } },
        clang.rings[now.level - 1],
        &.{ .{ 0, 0.2 }, .{ 0.1, 1 }, .{ 0.22, 0 } },
    );
    try track.speak(
        try matter.sum(gpa, &.{ .{ air, 0, 0.8 }, .{ joints, 0, 0.35 } }),
        0,
        0.14,
        0,
    );
}

// carried: at each step what hangs on it knocks, a flake falls
fn sways(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const skew = clang.num(now.before * 5 % 7) / 7;
    const push = try clang.pushes(gpa, now.before + 130, 0.16, &.{
        .{ .at = 0.004, .loud = 0.6 + 0.4 * skew, .dull = 0.0014 },
        .{ .at = 0.03 + 0.03 * skew, .loud = 0.35, .dull = 0.001 },
    });
    const loose = try clang.driven(
        gpa,
        push,
        clang.bodies[level][1..],
        now.before,
        &.{.{ 0, 5 }},
    );
    signal.level(loose, 0.9);
    signal.ends(loose, 0.001, 0.03);
    const all = try matter.sum(
        gpa,
        &.{
            .{ loose, 0, 0.8 },
            .{ try clang.sheds(gpa, now, 0.14, 0.4), 0.01, 0.15 },
        },
    );
    try track.play(all, 0, 0.12, 0);
}

/// air a man presses out between his teeth as he takes a load: no voice in it
fn breath(gpa: clang.Gpa, seed: usize, long: f32, wide: f32) !Samples {
    const top = long * 0.3;
    const vol: clang.Curve = &.{ .{ 0, 0 }, .{ top, 1 }, .{ 2 * top, 0.6 }, .{ long, 0 } };
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, seed, long, &.{ .{ 0, 480 }, .{ long, 400 } }, 1.6, vol), 0, 1 },
        .{
            try matter.rush(gpa, seed + 1, long, &.{ .{ 0, wide }, .{ long, wide * 0.8 } }, 2, vol),
            0,
            0.5,
        },
    });
}

/// clods and what else hung on it come down, each a soft thing of its own size, thinning out
fn earth_falls(gpa: clang.Gpa, now: Cue, seed: usize, long: f32) !Samples {
    const thick = now.of(.{ 34, 46, 30 });
    return clang.crumbs(
        gpa,
        seed,
        long,
        &.{ .{ 0, thick }, .{ long * 0.4, thick * 0.7 }, .{ long, 4 } },
        now.of(.{ 170, 130, 150 }),
        now.of(.{ 900, 620, 1500 }),
        now.of(.{ 0.024, 0.04, 0.028 }),
        &.{ .{ 0, 0.5 }, .{ 0.05, 1 }, .{ long, 0.15 } },
    );
}
