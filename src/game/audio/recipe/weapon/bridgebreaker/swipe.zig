//! the bridge swung: turf as it is dragged, one deep whoosh, iron on a body, short in two fists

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
    .{ .label = "winds", .say = winds_up, .number = 1, .seconds = &.{ 0.2, 0.2, 0.2 } },
    .{ .label = "drags", .say = drags, .number = 1, .seconds = &.{ 0.18, 0.18, 0.18 } },
    .{ .label = "gives1", .say = gives, .number = 1, .seconds = &.{ 0.21, 0.21, 0.21 } },
    .{ .label = "gives2", .say = gives, .number = 2, .seconds = &.{ 0.24, 0.24, 0.24 } },
    .{
        .label = "hits1",
        .say = hits,
        .number = 1,
        .seconds = &.{ 0.42, 0.42, 0.42, 0.42, 0.42, 0.42 },
    },
    .{
        .label = "hits2",
        .say = hits,
        .number = 2,
        .seconds = &.{ 0.52, 0.52, 0.52, 0.52, 0.52, 0.52 },
    },
    .{ .label = "hits3", .say = hits, .number = 3, .seconds = &.{ 0, 0.36, 0 } },
    .{ .label = "springs", .say = springs, .number = 1, .seconds = &.{ 0, 0.16, 0 } },
    .{ .label = "upends", .say = upends, .number = 1, .seconds = &.{ 0.18, 0.18, 0.18 } },
    .{ .label = "plants", .say = plants, .number = 1, .seconds = &.{ 0.21, 0.21, 0.21 } },
    .{ .label = "slabs", .say = slabs, .number = 1, .seconds = &.{ 0, 0, 0.4 } },
};
pub const sounds = words.named("bridge_", &said);

fn seed_of(now: Cue) usize {
    return now.level * 100 + now.before * 7 + 3;
}

// the iron as it speaks out of the blow
const spoken = [3][]const Mode{
    &.{
        .{ 98, 0.5, 0.4 },     .{ 143, 0.6, 0.46 },   .{ 187, 0.65, 0.5 },   .{ 243, 0.65, 0.5 },
        .{ 317, 0.65, 0.5 },   .{ 391, 0.65, 0.5 },   .{ 502, 0.65, 0.5 },   .{ 607, 0.65, 0.48 },
        .{ 779, 0.6, 0.46 },   .{ 947, 0.6, 0.42 },   .{ 1310, 0.55, 0.36 }, .{ 1720, 0.5, 0.3 },
        .{ 2350, 0.45, 0.22 }, .{ 3300, 0.35, 0.14 },
    },
    &.{
        .{ 127, 0.45, 0.45 },  .{ 184, 0.55, 0.55 },  .{ 239, 0.35, 0.4 },  .{ 347, 0.65, 0.62 },
        .{ 431, 0.65, 0.62 },  .{ 589, 0.65, 0.6 },   .{ 701, 0.6, 0.6 },   .{ 811, 0.65, 0.58 },
        .{ 1090, 0.6, 0.55 },  .{ 1370, 0.6, 0.5 },   .{ 1620, 0.6, 0.46 }, .{ 2390, 0.5, 0.34 },
        .{ 3140, 0.45, 0.26 }, .{ 4300, 0.35, 0.16 },
    },
    &.{
        .{ 74, 0.6, 0.4 },   .{ 113, 0.65, 0.42 }, .{ 151, 0.7, 0.44 },   .{ 193, 0.7, 0.42 },
        .{ 259, 0.7, 0.42 }, .{ 338, 0.7, 0.4 },   .{ 452, 0.7, 0.38 },   .{ 610, 0.65, 0.32 },
        .{ 835, 0.6, 0.26 }, .{ 1180, 0.55, 0.2 }, .{ 1790, 0.45, 0.14 }, .{ 2700, 0.35, 0.09 },
    },
};

const paving = [_]Mode{
    .{ 230, 1, 0.07 }, .{ 505, 0.9, 0.04 }, .{ 1180, 0.6, 0.02 }, .{ 2600, 0.3, 0.009 },
};

// it slides off his shoulder, its long end hangs behind him and ploughs: rust, turf, joints
// that take the load one after another
fn winds_up(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const seed = seed_of(now) + 300;
    const long = 0.18;
    const top = long * 0.7;
    const plough = try clang.crumbs(
        gpa,
        seed,
        long,
        &.{ .{ 0, 60 }, .{ top, now.of(.{ 420, 520, 300 }) }, .{ long, 120 } },
        now.of(.{ 420, 520, 260 }),
        now.of(.{ 3000, 3600, 2200 }),
        now.of(.{ 0.012, 0.014, 0.02 }),
        &.{ .{ 0, 0.2 }, .{ top, 1 }, .{ long, 0.2 } },
    );
    const turf = try clang.earth(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 420 }, .{ top, now.of(.{ 1300, 1700, 950 }) }, .{ long, 700 } },
        &.{ .{ 0, 0.1 }, .{ top, 1 }, .{ long, 0 } },
    );
    const joints = try clang.groan(
        gpa,
        seed + 2,
        long,
        now.level + 4,
        &.{ .{ 0, now.of(.{ 90, 110, 82 }) }, .{ long, now.of(.{ 190, 240, 150 }) } },
        clang.rings[level],
        &.{ .{ 0, 0.3 }, .{ top, 1 }, .{ long, 0.2 } },
    );
    const knock = [_]clang.Knock{.{ .at = 0, .loud = 1, .dull = 0.0024 }};
    const off = try clang.dead(gpa, now, seed + 3, &knock, 900);
    const all = try matter.sum(gpa, &.{
        .{ off, 0, 0.55 },
        .{ try clang.mass(gpa, seed + 4, now.of(.{ 112, 104, 88 }), 0.11), 0, 0.4 },
        .{ plough, 0.02, 0.5 },
        .{ turf, 0, 0.6 },
        .{ joints, 0.02, 0.5 },
    });
    signal.ends(all, 0.002, 0.03);
    try track.play(all, 0, 0.25, 0);
}

// dragged back first: its end ploughs, sparks
fn drags(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const long = 0.17;
    const rough = try matter.grind(
        gpa,
        seed_of(now) + 24,
        long,
        &.{ .{ 0, 40 }, .{ long, 190 } },
        0.9,
        clang.bodies[now.level - 1],
        &.{ .{ 0, 0.1 }, .{ long * 0.7, 1 }, .{ long, 0 } },
    );
    const turf = try clang.gravel(gpa, 25, long, 600, 4600);
    signal.ends(turf, long * 0.6, 0.03);
    try track.speak(
        try matter.sum(gpa, &.{ .{ rough, 0, 0.6 }, .{ turf, 0, 0.7 } }),
        0,
        0.17,
        0,
    );
}

// the swing: the more it took the thicker the air; it starts before the arc is seen
fn gives(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const load = clang.num(now.number) - 1;
    const contact = 0.035;
    const lead = 0.12 + 0.025 * load;
    const top = lead + contact - 0.025;
    const low = now.of(.{ 230, 300, 165 }) * (1 - 0.13 * load);
    const air = try clang.gust(
        gpa,
        seed_of(now) + 10,
        top,
        top + 0.07,
        low,
        now.of(.{ 1500, 2300, 950 }) * (1 - 0.12 * load),
        now.of(.{ 0.4, 0.5, 0.3 }),
    );
    try track.speak(air, 0, 0.42 + 0.1 * load, 0);
}

// a sweep, both ways: the iron speaks at once; its tip lags behind his hands, so the air
// sinks and comes round once more; the second is lower, longer; a third is the truss alone
fn hits(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const seed = seed_of(now) + 31 * now.number;
    const way = now.number - 1;
    const long = ([_]f32{ 0.36, 0.48, 0.3 })[way];
    const deep = ([_]f32{ 1, 0.86, 1.16 })[way];
    const note = try clang.driven(gpa, try clang.pushes(gpa, seed + 15, long, &.{
        .{ .at = 0, .loud = 1, .dull = 0.0011 },
        .{ .at = 0.017, .loud = 0.8, .dull = 0.0014 },
    }), spoken[level], seed + 16, null);
    signal.level(note, 0.9);
    signal.ends(note, 0.001, 0.12);
    const lid = now.of(.{ 1500, 1900, 1050 }) * deep;
    const lag = 0.11 + 0.05 * clang.num(way % 2);
    const round = try clang.earth(
        gpa,
        seed + 17,
        lag + 0.2,
        &.{
            .{ 0, lid },
            .{ lag * 0.5, lid * 0.5 },
            .{ lag, lid * 0.95 },
            .{ lag + 0.2, lid * 0.25 },
        },
        &.{ .{ 0, 0.5 }, .{ 0.03, 0.9 }, .{ lag, 0.75 }, .{ lag + 0.2, 0 } },
    );
    const bright = now.of(.{ 2700, 3700, 1900 }) * deep;
    const low = now.of(.{ 104, 96, 80 }) * deep;
    var parts: [8]matter.Part = undefined;
    parts[0] = .{ try clank(gpa, now, long), 0, 0.75 };
    parts[1] = .{ try grist.bite(gpa, seed + 14, bright, 0.03), 0, 0.45 };
    parts[2] = .{ note, 0, 0.48 };
    parts[3] = .{ try clang.mass(gpa, seed + 12, low, long * 0.55), 0, 0.8 };
    parts[4] = .{ try clang.gravel(gpa, seed + 13, 0.08, 700, 4200), 0, 0.33 };
    parts[5] = .{ try clang.sheds(gpa, now, 0.24, 0.6), 0.04, 0.14 };
    parts[6] = .{ round, 0, 0.3 };
    // back through the slab it threw up: that breaks, not the iron
    parts[7] = .{ if (now.level == 3 and now.number == 2) try clang.rips(
        gpa,
        seed + 18,
        0.09,
        6,
        &paving,
    ) else try signal.silence(gpa, 0.01), 0.012, 0.5 };
    const all = try matter.sum(gpa, &parts);
    try track.play(all, 0, ([_]f32{ 0.5, 0.52, 0.42 })[way], 0);
}

// bent, the lattice swings back by itself: his arms have no part in it, so no weight in front,
// only its windows through the air, thinner and quicker
fn springs(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const lead = 0.075;
    const until = 0.033 + lead;
    const seed = seed_of(now) + 60;
    const air = try clang.gust(gpa, seed, until - 0.022, until + 0.05, 430, 3400, 0.9);
    const windows = try clang.crumbs(
        gpa,
        seed + 1,
        until,
        &.{ .{ 0, 50 }, .{ until, 190 } },
        600,
        2600,
        0.03,
        &.{ .{ 0, 0.1 }, .{ until, 1 } },
    );
    const all = try matter.sum(gpa, &.{ .{ air, 0, 0.9 }, .{ windows, 0, 0.16 } });
    try track.speak(all, 0, 0.24, 0);
}

// the sweep has nobody left to stop it: it runs out upward, slower and slower, and what was
// air is more and more the iron's own weight
fn upends(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const long = 0.17;
    const air = try clang.earth(
        gpa,
        seed_of(now) + 70,
        long,
        &.{ .{ 0, 500 }, .{ long * 0.5, now.of(.{ 1200, 1700, 800 }) }, .{ long, 420 } },
        &.{ .{ 0, 0 }, .{ long * 0.35, 1 }, .{ long, 0.05 } },
    );
    const joints = try clang.groan(
        gpa,
        seed_of(now) + 71,
        long,
        now.level + 3,
        &.{ .{ 0, now.of(.{ 130, 170, 105 }) }, .{ long, now.of(.{ 140, 185, 115 }) } },
        clang.rings[now.level - 1],
        &.{ .{ 0, 0 }, .{ long * 0.7, 1 }, .{ long, 0.3 } },
    );
    try track.speak(
        try matter.sum(gpa, &.{ .{ air, 0, 0.7 }, .{ joints, 0, 0.5 } }),
        0,
        0.14,
        0,
    );
}

// its foot comes down before him and all of it stands on that one spot; then nothing, till it
// falls
fn plants(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = seed_of(now) + 80;
    const foot = try clang.dead(gpa, now, seed, &.{
        .{ .at = 0, .loud = 1, .dull = 0.002 },
        .{ .at = 0.021, .loud = 0.5, .dull = 0.0016 },
    }, 1700);
    const packs = try clang.earth(
        gpa,
        seed + 1,
        0.2,
        &.{ .{ 0, 800 }, .{ 0.2, 240 } },
        &.{ .{ 0, 0.6 }, .{ 0.02, 1 }, .{ 0.2, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ try clang.mass(gpa, seed + 2, now.of(.{ 90, 82, 66 }), 0.19), 0, 0.9 },
        .{ foot, 0, 0.55 },
        .{ packs, 0, 0.4 },
        .{ try clang.gravel(gpa, seed + 3, 0.1, 380, 2600), 0, 0.25 },
    });
    signal.ends(all, 0.001, 0.03);
    try track.play(all, 0, 0.24, 0);
}

// the road's nose goes in: tar tears, planks clatter off as in b, and a slab stands up
fn slabs(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    try splits(track, now);
    const crack = try clang.rips(gpa, seed_of(now) + 100, 0.08, 5, &paving);
    const all = try matter.sum(gpa, &.{
        .{ crack, 0, 0.8 },
        .{ try clang.mass(gpa, seed_of(now) + 101, 86, 0.14), 0.05, 0.6 },
    });
    try track.play(all, 0, 0.24, 0);
}

// planks of road tear off the swing and clatter down
fn splits(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const push = try clang.pushes(
        gpa,
        seed_of(now),
        0.36,
        &.{
            .{ .at = 0.12, .loud = 0.6, .dull = 0.0014 },
            .{ .at = 0.171, .loud = 1, .dull = 0.0016 },
            .{ .at = 0.21, .loud = 0.4 },
            .{ .at = 0.3, .loud = 0.5 },
        },
    );
    const planks = try clang.driven(
        gpa,
        push,
        &.{
            .{ 310, 1, 0.06 },
            .{ 690, 0.9, 0.04 },
            .{ 1260, 0.6, 0.02 },
            .{ 2500, 0.4, 0.01 },
        },
        80,
        null,
    );
    signal.level(planks, 0.9);
    const all = try matter.sum(gpa, &.{
        .{
            try clang.rips(
                gpa,
                81,
                0.05,
                4,
                &.{ .{ 260, 1, 0.05 }, .{ 870, 0.9, 0.025 }, .{ 2100, 0.5, 0.01 } },
            ),
            0,
            1,
        },
        .{ planks, 0, 0.6 },
    });
    signal.ends(all, 0.001, 0.03);
    try track.play(all, 0, 0.24, 0);
}

/// iron on a body: bright at once, held in two fists, so short
fn clank(gpa: clang.Gpa, now: Cue, long: f32) !Samples {
    const level = now.level - 1;
    const rows = [3][]const clang.Knock{
        &.{ .{ .at = 0, .loud = 1, .dull = 0.0006 }, .{ .at = 0.011, .loud = 0.5 } },
        &.{
            .{ .at = 0, .loud = 1, .dull = 0.0005 },
            .{ .at = 0.009, .loud = 0.7 },
            .{ .at = 0.024, .loud = 0.6 },
            .{ .at = 0.055, .loud = 0.35 },
        },
        &.{
            .{ .at = 0, .loud = 1, .dull = 0.0011 },
            .{ .at = 0.014, .loud = 0.7, .dull = 0.001 },
            .{ .at = 0.04, .loud = 0.4 },
        },
    };
    const push = try clang.pushes(gpa, seed_of(now), long, rows[level]);
    const out = try clang.driven(gpa, push, clang.rings[level], seed_of(now) + 1, null);
    for (out, 0..) |*sample, i| sample.* *= signal.decay(signal.seconds_at(i), long * 1.3);
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.05);
    return out;
}
