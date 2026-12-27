//! the Whet: dull it knocks in wet wood and sticks, bright it is thin air, then what was cut falls

const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const rasp = @import("rasp.zig");

const num = rasp.num;
const Gpa = Track.Gpa;
const Mode = matter.Mode;
const Samples = signal.Samples;

const rows = [_]words.Row{
    .{
        .label = "air_dull",
        .say = air_dull,
        .number = 1,
        .seconds = &.{ 0.15, 0.15, 0.15, 0.15, 0.15, 0.15 },
    },
    .{ .label = "air_chop", .say = air_chop, .number = 1, .seconds = &.{ 0.2, 0.2, 0.2 } },
    .{ .label = "air_thin", .say = air_thin, .number = 1, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "air_wide", .say = air_thin, .number = 4, .seconds = &.{ 0.12, 0.12, 0.12 } },
    .{ .label = "air_fells", .say = air_fells, .number = 1, .seconds = &.{ 0.17, 0.17, 0.17 } },
    .{ .label = "jams", .say = jams, .number = 1, .seconds = &.{ 0.3, 0.3, 0.3, 0.3, 0.3, 0.3 } },
    .{
        .label = "torn",
        .say = torn,
        .number = 1,
        .seconds = &.{ 0.32, 0.32, 0.32, 0.32, 0.32, 0.32 },
    },
    .{ .label = "draws", .say = draws, .number = 1, .seconds = &.{ 0.25, 0.25, 0.25 } },
    .{ .label = "whetted", .say = whetted, .number = 1, .seconds = &.{ 0.5, 0.5, 0.5 } },
    .{ .label = "rust", .say = rust, .number = 1, .seconds = &.{ 0.44, 0.44, 0.44 } },
    .{ .label = "chop", .say = chop, .number = 1, .seconds = &.{ 0.36, 0.36, 0.36 } },
    .{ .label = "pried", .say = pried, .number = 1, .seconds = &.{ 0.44, 0.44, 0.44 } },
    .{ .label = "bright1", .say = bright, .number = 1, .seconds = &.{ 0.3, 0.3, 0.3 } },
    .{ .label = "bright2", .say = bright, .number = 2, .seconds = &.{ 0.35, 0.35, 0.35 } },
    .{ .label = "bright3", .say = bright, .number = 3, .seconds = &.{ 0.42, 0.42, 0.42 } },
    .{ .label = "bright4", .say = bright, .number = 4, .seconds = &.{ 0.52, 0.52, 0.52 } },
    .{ .label = "bright5", .say = bright, .number = 5, .seconds = &.{ 0.66, 0.66, 0.66 } },
    .{ .label = "back1", .say = back, .number = 1, .seconds = &.{ 0, 0, 0.24 } },
    .{ .label = "back2", .say = back, .number = 2, .seconds = &.{ 0, 0, 0.27 } },
    .{ .label = "back3", .say = back, .number = 3, .seconds = &.{ 0, 0, 0.3 } },
    .{ .label = "mown", .say = mown, .number = 1, .seconds = &.{ 0.3, 0.3, 0.3 } },
    .{ .label = "halves", .say = halves, .number = 1, .seconds = &.{ 0.4, 0.4, 0.4 } },
    .{ .label = "lands", .say = lands, .number = 1, .seconds = &.{ 0.2, 0.2, 0.2, 0.2, 0.2, 0.2 } },
    .{ .label = "rusts", .say = rusts, .number = 1, .seconds = &.{ 0.48, 0.48, 0.48 } },
    .{ .label = "stone1", .say = stone, .number = 1, .seconds = &.{ 0.33, 0.33, 0.33 } },
    .{ .label = "stone2", .say = stone, .number = 2, .seconds = &.{ 0.5, 0.5, 0.5 } },
    .{ .label = "stone3", .say = stone, .number = 3, .seconds = &.{ 0.68, 0.68, 0.68 } },
    .{ .label = "sings", .say = sings, .number = 1, .seconds = &.{ 1.05, 1.05, 1.05 } },
    .{ .label = "fells", .say = fells, .number = 1, .seconds = &.{ 0.45, 0.45, 0.45 } },
    .{ .label = "furrow", .say = furrow, .number = 1, .seconds = &.{ 0.56, 0.56, 0 } },
    .{ .label = "burr", .say = burr, .number = 1, .seconds = &.{ 0, 0.25, 0 } },
    .{ .label = "taut", .say = taut, .number = 1, .seconds = &.{ 0, 0.3, 0 } },
    .{ .label = "grows", .say = grows, .number = 1, .seconds = &.{ 0, 0, 0.63 } },
    .{
        .label = "steps",
        .say = steps,
        .number = 1,
        .seconds = &.{ 0.12, 0.12, 0.13, 0.12, 0.12, 0.13 },
    },
    .{
        .label = "runs",
        .say = runs,
        .number = 1,
        .seconds = &.{ 0.12, 0.12, 0.13, 0.12, 0.12, 0.13 },
    },
};
pub const sounds = words.named("hedge_", &rows);

// what a dull edge stops in: 1 green ash, 2 a post shot through with wire, 3 an old bramble stool
const wet = [3][]const Mode{
    &.{ .{ 236, 1, 0.1 }, .{ 587, 0.9, 0.05 }, .{ 1130, 0.5, 0.022 } },
    &.{ .{ 377, 1, 0.07 }, .{ 1190, 1, 0.034 }, .{ 2640, 0.7, 0.016 } },
    &.{ .{ 148, 1, 0.13 }, .{ 402, 1, 0.06 }, .{ 760, 0.6, 0.03 } },
};

// the blade itself, two by two so it lives: 1 thick iron, 2 thin wire steel, 3 a saw's plate
const steel = [3][]const Mode{
    &.{
        .{ 1174, 0.32, 0.7 }, .{ 1213, 0.28, 0.6 }, .{ 2890, 1, 0.95 },
        .{ 2937, 0.8, 0.8 },  .{ 5230, 0.8, 0.6 },  .{ 7610, 0.5, 0.3 },
    },
    &.{
        .{ 1730, 0.45, 0.9 }, .{ 1762, 0.4, 0.8 }, .{ 3870, 1, 0.7 },
        .{ 3905, 0.8, 0.64 }, .{ 6420, 0.8, 0.5 }, .{ 9100, 0.45, 0.3 },
    },
    &.{
        .{ 612, 0.3, 0.7 },   .{ 641, 0.28, 0.6 }, .{ 1395, 0.7, 0.9 }, .{ 2210, 0.9, 0.7 },
        .{ 2262, 0.7, 0.66 }, .{ 3480, 0.9, 0.7 }, .{ 4975, 0.7, 0.5 },
    },
};

fn plate(gpa: Gpa, level: usize, seconds: f32) ![]const Mode {
    const out = try gpa.dupe(Mode, steel[level - 1]);
    for (out) |*mode| mode[2] *= seconds;
    return out;
}

/// what is left ringing in the steel after grains went over it, for `ring` seconds
fn edge_rings(gpa: Gpa, now: Cue, grains: Samples, ring: f32) !Samples {
    const pushes = try signal.silence(gpa, signal.seconds_at(grains.len) + ring);
    signal.add(pushes, grains, 0, 1);
    return rasp.rung(gpa, pushes, try plate(gpa, now.level, ring * 1.2), 0);
}

// wood takes it: a short knock, the wet give, no ring; `deep` 0 a light, 1 the chop
fn stuck(track: *Track, now: Cue, deep: f32) !Samples {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const modes = try gpa.dupe(Mode, wet[now.level - 1]);
    for (modes) |*mode| {
        mode[0] *= rasp.off(seed, 1, 0.05) * (1 - 0.24 * deep);
        mode[2] *= 1 + 0.5 * deep;
    }
    const fibre = try grist.tear(gpa, seed, 0.035 + 0.03 * deep, 4 + 5 * @as(
        usize,
        @intFromFloat(deep),
    ), &.{
        .{ now.of(.{ 830, 1240, 520 }), 1, 0.014 },
        .{ now.of(.{ 1900, 2700, 1350 }), 0.5, 0.007 },
    });
    const give = try matter.rush(
        gpa,
        seed,
        0.1 + 0.05 * deep,
        &.{ .{ 0, 760 }, .{ 0.1, 330 } },
        0.8,
        &.{ .{ 0, 1 }, .{ 0.045, 0.6 }, .{ 0.1 + 0.05 * deep, 0 } },
    );
    const knock = grist.press(try matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.24 + 0.1 * deep, modes, 0.0012 + 0.001 * deep), 0, 1 },
        .{ try rasp.turf(gpa, seed, 0.25 + 0.6 * deep), 0, 0.5 + 0.35 * deep },
        .{ try grist.bite(gpa, seed, now.of(.{ 1500, 2100, 1050 }), 0.014), 0, 0.45 },
        .{ rasp.scatter(fibre), 0.006, 0.5 },
        .{ give, 0.004, 0.4 },
    }), 1.5 + 0.5 * deep);
    // the blow comes in within a ms, from nothing to full in one sample is a click
    signal.ends(knock, 0.001, 0.01);
    return knock;
}

// the head wobbles on its shaft after it: 1 the socket, 2 the coil, 3 the thorns on it
fn shiver(gpa: Gpa, now: Cue) !Samples {
    const seed = rasp.take(now) + 7;
    return switch (now.level) {
        1 => rasp.strain(
            gpa,
            seed,
            0.12,
            &.{ .{ 0, 34 }, .{ 0.12, 18 } },
            &.{ .{ 690, 1, 0.022 }, .{ 1640, 0.8, 0.012 } },
            &.{ .{ 0, 1 }, .{ 0.12, 0.2 } },
        ),
        2 => rasp.wire(gpa, 0.17, rasp.off(seed, 262, 0.06), 0.006, 12, 0.5),
        else => rasp.patter(gpa, seed, 0.16, 110, 900, 3000, 0.006),
    };
}

// a bright edge through it: a sliver of air that is shut off, what it met gives a little, the steel
// sings on over the nothing; `wide` how far the line goes
fn sliver(track: *Track, now: Cue, wide: f32) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const high = now.of(.{ 2600, 4700, 2500 });
    const long = 0.055 + 0.035 * wide;
    const cut = try matter.rush(
        gpa,
        seed,
        long + 0.08,
        &.{ .{ 0, high * 0.8 }, .{ long * 0.7, high * 1.35 }, .{ long, high * 1.5 } },
        now.of(.{ 0.9, 2.3, 1.2 }),
        &.{
            .{ 0, 1 },
            .{ long * 0.3, 0.75 },
            .{ long * 0.85, 0.45 },
            .{ long, 0.13 },
            .{ long + 0.08, 0 },
        },
    );
    const spark = try grist.bite(gpa, seed, high * 1.3, 0.01);
    try track.speak(try matter.sum(gpa, &.{
        .{ cut, 0, 0.85 },
        .{
            try rasp.turf(gpa, seed, 0.12 + 0.3 * wide),
            0,
            now.of(.{ 0.42, 0.5, 0.36 }) + 0.22 * wide,
        },
        .{ spark, 0, 0.5 },
        .{ try edge_rings(gpa, now, spark, 0.28 + 0.3 * wide), 0, 0.1 + 0.03 * wide },
    }), 0, now.of(.{ 0.84, 0.84, 0.9 }) + 0.1 * wide, 0);
}

fn thin_air(track: *Track, now: Cue, at: f32, wide: f32) !void {
    const long = 0.117;
    const high = now.of(.{ 2700, 3900, 1900 });
    const air = try matter.rush(
        track.gpa,
        rasp.take(now),
        long,
        &.{ .{ 0, high * 0.5 }, .{ 0.108, high }, .{ long, high * 1.1 } },
        2.4,
        &.{ .{ 0, 0 }, .{ 0.06, 0.12 }, .{ 0.108, 1 }, .{ long, 0.5 } },
    );
    try track.speak(air, at, 0.2 + 0.08 * wide, 0);
}

// 3 comes back: the teeth that stuck a beat tear loose
fn teeth(track: *Track, now: Cue, long: f32, loud: f32) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const rip = try rasp.strain(
        gpa,
        seed,
        long,
        &.{ .{ 0, 95 }, .{ long * 0.5, 170 }, .{ long, 120 } },
        &.{ .{ 540, 1, 0.014 }, .{ 1290, 0.9, 0.009 }, .{ 2480, 0.8, 0.006 } },
        &.{ .{ 0, 1 }, .{ long * 0.7, 0.8 }, .{ long, 0.1 } },
    );
    try track.play(grist.press(try matter.sum(gpa, &.{
        .{ rip, 0, 0.9 },
        .{ try grist.struck(gpa, 0.16, wet[2], 0.0016), 0, 0.8 },
        .{ try rasp.air(gpa, seed, 0.03, long, 1100, 2300, 0.8), 0, 0.4 },
    }), 1.5), 0, loud, 0);
}

// one stroke, hilt to tip: grit that climbs; where it leaves the edge the steel is heard, `ring`
// long
fn stroke(track: *Track, now: Cue, slide: f32, ring: f32, share: f32) !void {
    const gpa = track.gpa;
    const n = num(now.number);
    const low = now.of(.{ 760, 1150, 560 }) * (0.85 + 0.15 * n);
    const grains = rasp.scatter(try rasp.grit(
        gpa,
        rasp.take(now),
        slide,
        &.{ .{ 0, low }, .{ slide * 0.6, low * 2 }, .{ slide, low * 4.4 } },
        now.of(.{ 1300, 2600, 600 }),
        &.{ .{ 0, 0.2 }, .{ slide * 0.25, 0.7 }, .{ slide * 0.9, 1 }, .{ slide, 0 } },
    ));
    const last = try gpa.dupe(f32, grains[grains.len * 7 / 10 ..]);
    const sound = try matter.sum(gpa, &.{
        .{ grains, 0, 0.8 },
        .{ try edge_rings(gpa, now, last, ring), slide * 0.7, 0.07 + 0.06 * n },
    });
    try track.speak(sound, 0, share, 0);
}

fn air_dull(track: *Track, now: Cue) !void {
    const air = try rasp.air(
        track.gpa,
        rasp.take(now),
        0.108,
        0.15,
        260,
        now.of(.{ 640, 900, 470 }),
        0.9,
    );
    try track.speak(air, 0, 0.2, 0);
}

fn air_chop(track: *Track, now: Cue) !void {
    const air = try rasp.air(
        track.gpa,
        rasp.take(now),
        0.158,
        0.2,
        190,
        now.of(.{ 520, 720, 390 }),
        0.9,
    );
    try track.speak(air, 0, 0.27, 0);
}

fn air_thin(track: *Track, now: Cue) !void {
    try thin_air(track, now, 0, if (now.number > 3) 1 else 0);
}

fn air_fells(track: *Track, now: Cue) !void {
    try thin_air(track, now, 0.05, 1);
}

fn jams(track: *Track, now: Cue) !void {
    try track.speak(try matter.sum(track.gpa, &.{
        .{ try stuck(track, now, 0), 0, 1 },
        .{ try shiver(track.gpa, now), 0.05, 0.16 },
    }), 0, 0.56, 0);
}

fn chop(track: *Track, now: Cue) !void {
    try track.speak(try matter.sum(track.gpa, &.{
        .{ try stuck(track, now, 1), 0, 1 },
        .{ try shiver(track.gpa, now), 0.09, 0.2 },
    }), 0, 0.7, 0);
}

// rust: flat, dry, crumbling, each plate breaks once more where it lands
fn rust(track: *Track, now: Cue) !void {
    const flakes = try rasp.patter(
        track.gpa,
        rasp.take(now),
        0.42,
        44,
        now.of(.{ 1500, 2600, 1100 }),
        now.of(.{ 4200, 6800, 3400 }),
        0.005,
    );
    try track.speak(flakes, 0, 0.17, 0);
}

// it comes out backwards: the wood holds, holds, lets go at the cue
fn torn(track: *Track, now: Cue) !void {
    try wrested(track, now, 0.11, 0.55);
}

fn pried(track: *Track, now: Cue) !void {
    try wrested(track, now, 0.2, 0.62);
}

fn wrested(track: *Track, now: Cue, long: f32, share: f32) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const gives = try grist.tear(gpa, seed, long, 7 + @as(usize, @intFromFloat(long * 30)), &.{
        .{ now.of(.{ 480, 700, 330 }), 1, 0.024 },
        .{ now.of(.{ 1150, 1680, 850 }), 0.8, 0.013 },
        .{ now.of(.{ 2600, 3500, 1900 }), 0.4, 0.006 },
    });
    try track.play(try matter.sum(gpa, &.{
        .{ rasp.scatter(gives), 0, 0.9 },
        .{ try rasp.turf(gpa, seed, 0.2), long - 0.006, 0.5 },
        .{ try shiver(gpa, now), long + 0.03, 0.14 },
    }), 0, share, 0);
}

// the whole edge pulled through: it bites, then every inch is brighter than the last
fn draws(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const long = 0.198;
    const pulled = try rasp.grit(
        gpa,
        seed,
        long,
        &.{ .{ 0, 620 }, .{ long * 0.5, 1300 }, .{ long, now.of(.{ 3300, 4400, 2700 }) } },
        now.of(.{ 900, 1700, 500 }),
        &.{ .{ 0, 0.7 }, .{ long * 0.3, 0.55 }, .{ long * 0.93, 1 }, .{ long, 0 } },
    );
    const bites = try grist.struck(gpa, 0.12, wet[now.level - 1], 0.0018);
    try track.play(try matter.sum(gpa, &.{
        .{ bites, 0, 0.75 },
        .{ try rasp.turf(gpa, seed, 0.1), 0, 0.4 },
        .{ pulled, 0.004, 0.5 },
    }), 0, 0.36, 0);
}

// free, and it is sharp: the steel says so for the first time
fn whetted(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const spark = try grist.bite(gpa, seed, now.of(.{ 3600, 5200, 2600 }), 0.012);
    try track.speak(try matter.sum(gpa, &.{
        .{ try edge_rings(gpa, now, spark, 0.45), 0, 0.27 },
        .{ spark, 0, 0.5 },
        .{ try grist.struck(gpa, 0.12, wet[now.level - 1], 0.0014), 0, 0.5 },
        .{ try rasp.turf(gpa, seed, now.of(.{ 0.3, 0.15, 0.5 })), 0, 0.6 },
        .{ try grist.bite(gpa, seed + 1, 1900, 0.02), 0, 0.3 },
    }), 0, 0.8, 0);
}

fn bright(track: *Track, now: Cue) !void {
    try sliver(track, now, switch (now.number) {
        1 => 0,
        2 => 0.2,
        3 => 0.45,
        4 => 0.75,
        else => 1.2,
    });
    // 3 stops with its teeth in them, until it comes back
    if (now.level == 3) try track.play(try rasp.strain(
        track.gpa,
        rasp.take(now),
        0.12,
        &.{ .{ 0, 70 }, .{ 0.12, 24 } },
        &.{ .{ 470, 1, 0.02 }, .{ 1130, 0.8, 0.012 } },
        &.{ .{ 0, 1 }, .{ 0.12, 0.3 } },
    ), 0.1, 0.15, 0);
}

fn back(track: *Track, now: Cue) !void {
    try teeth(track, now, 0.15 + 0.03 * num(now.number), 0.42 + 0.05 * num(now.number));
}

// the grass it went through lies down, late
fn mown(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const grass = try matter.rush(
        gpa,
        seed,
        0.24,
        &.{ .{ 0, 2600 }, .{ 0.12, 1700 }, .{ 0.24, 1200 } },
        0.7,
        &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.13, 0.35 }, .{ 0.24, 0 } },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ grass, 0, 0.6 },
        .{ try rasp.patter(
            gpa,
            seed,
            0.26,
            now.of(.{ 70, 40, 95 }),
            now.of(.{ 1500, 3000, 800 }),
            now.of(.{ 3600, 6500, 2300 }),
            now.of(.{ 0.003, 0.012, 0.006 }),
        ), 0.02, 0.5 },
        .{ try rasp.turf(gpa, seed, 0.15), 0.05, 0.5 },
    }), 0, 0.24, 0);
}

// two halves, one after the other, not alike
fn halves(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    try track.speak(try matter.sum(gpa, &.{
        .{ try rasp.turf(gpa, seed, 0.75), 0, 1 },
        .{ try rasp.turf(gpa, seed + 3, 0.35), 0.115, 0.7 },
        .{ try rasp.patter(
            gpa,
            seed,
            0.3,
            now.of(.{ 50, 34, 85 }),
            now.of(.{ 900, 2600, 620 }),
            now.of(.{ 2400, 6400, 1900 }),
            now.of(.{ 0.005, 0.014, 0.009 }),
        ), 0.03, 0.3 },
    }), 0, 0.6, 0);
}

fn lands(track: *Track, now: Cue) !void {
    try track.play(try rasp.turf(track.gpa, rasp.take(now), 0.3), 0, 0.26, 0);
}

// the blow he takes goes over the edge: what rang is choked, it crumbles
fn rusts(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const choked = try edge_rings(gpa, now, try grist.bite(gpa, seed, 2200, 0.006), 0.07);
    const crumbles = try rasp.grit(
        gpa,
        seed,
        0.3,
        &.{ .{ 0, 2300 }, .{ 0.3, 1500 } },
        420,
        &.{ .{ 0, 0.3 }, .{ 0.05, 1 }, .{ 0.18, 0.45 }, .{ 0.3, 0 } },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ try grist.struck(gpa, 0.12, wet[now.level - 1], 0.003), 0, 0.35 },
        .{ try rasp.turf(gpa, seed, 0.3), 0, 0.8 },
        .{ choked, 0, 0.3 },
        .{ crumbles, 0.06, 0.16 },
        .{ try rasp.patter(
            gpa,
            seed,
            0.4,
            90,
            now.of(.{ 900, 1700, 700 }),
            now.of(.{ 3400, 5600, 2600 }),
            0.006,
        ), 0.05, 0.6 },
    }), 0, 0.46, 0);
}

fn stone(track: *Track, now: Cue) !void {
    // three close strokes in a fight, slow ones over his knee
    const slide: f32 = 0.19;
    const ring = ([3]f32{ 0.12, 0.34, 0.9 })[now.number - 1];
    try stroke(
        track,
        now,
        slide,
        ring,
        now.of(.{ 0.3, 0.38, 0.46 }) * ([3]f32{ 1, 1.15, 1.6 })[now.number - 1],
    );
}

// held and sharp: it lives in his hand, touched by the air, until he lets go
fn sings(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const long = 0.96;
    const grains = try rasp.strain(
        gpa,
        rasp.take(now),
        long,
        &.{ .{ 0, 16 }, .{ long, 34 } },
        &.{.{ now.of(.{ 4100, 5600, 3000 }), 1, 0.003 }},
        &.{ .{ 0, 0.4 }, .{ long, 1 } },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ grains, 0, 0.35 },
        .{ try edge_rings(gpa, now, grains, 0.12), 0, 0.5 },
    }), 0, 0.4, 0);
}

// the chop that does not stick: through all of them, into the turf
fn fells(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const ground = try grist.struck(gpa, 0.42, &.{
        .{ now.of(.{ 92, 104, 74 }), 1, 0.3 },
        .{ now.of(.{ 151, 173, 121 }), 0.8, 0.2 },
        .{ now.of(.{ 318, 366, 259 }), 0.5, 0.08 },
    }, 0.0045);
    const cut = try matter.rush(
        gpa,
        seed,
        0.07,
        &.{ .{ 0, now.of(.{ 3600, 4900, 2700 }) }, .{ 0.07, 1500 } },
        1.2,
        &.{ .{ 0, 1 }, .{ 0.03, 0.6 }, .{ 0.07, 0 } },
    );
    // 1 the thick blade goes on into roots, 2 the coil hums after it, 3 tooth after tooth
    const after = switch (now.level) {
        1 => try grist.struck(gpa, 0.2, wet[0], 0.0018),
        2 => try rasp.wire(gpa, 0.3, 233, 0.008, 14, 0.5),
        else => try rasp.strain(
            gpa,
            seed,
            0.11,
            &.{ .{ 0, 110 }, .{ 0.11, 60 } },
            &.{ .{ 390, 1, 0.02 }, .{ 980, 0.9, 0.012 } },
            &.{ .{ 0, 1 }, .{ 0.11, 0.4 } },
        ),
    };
    try track.play(grist.press(try matter.sum(gpa, &.{
        .{ after, 0.012, 0.42 },
        .{ cut, 0, 0.34 },
        .{ ground, 0.004, 1 },
        .{ try matter.weight(gpa, 104, 66, 0.2), 0.004, 0.35 },
        .{ try rasp.turf(gpa, seed, 1), 0.008, 0.6 },
    }), 1.7), 0, 1, 0);
}

// the turf opens along the line, away from him, and its clods come down
fn furrow(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const roots = try rasp.strain(
        gpa,
        seed,
        0.3,
        &.{ .{ 0, 85 }, .{ 0.3, 22 } },
        &.{ .{ 290, 1, 0.03 }, .{ 710, 0.8, 0.016 }, .{ 1650, 0.6, 0.007 } },
        &.{ .{ 0, 1 }, .{ 0.3, 0.3 } },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ roots, 0, 0.8 },
        .{ try rasp.patter(gpa, seed, 0.45, 42, 240, 1300, 0.012), 0.09, 0.6 },
    }), 0, 0.42, 0);
}

// 2: the curl of steel leaves the edge like a whip's end
fn burr(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const curls = try rasp.grit(
        gpa,
        seed,
        0.2,
        &.{ .{ 0, 5200 }, .{ 0.08, 3000 }, .{ 0.2, 4300 } },
        2500,
        &.{
            .{ 0, 0.2 },
            .{ 0.02, 1 },
            .{ 0.06, 0.35 },
            .{ 0.09, 0.7 },
            .{ 0.13, 0.2 },
            .{ 0.16, 0.4 },
            .{ 0.2, 0 },
        },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ curls, 0, 0.6 },
        .{ try rasp.wire(gpa, 0.13, rasp.off(seed, 395, 0.08), 0.012, 14, 0.35), 0, 0.4 },
    }), 0.035, 0.26, 0);
}

// it has him: taut, the staple of it creaks, he is dragged through the grass
fn taut(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const drags = try matter.rush(
        gpa,
        seed,
        0.24,
        &.{ .{ 0, 500 }, .{ 0.16, 1000 }, .{ 0.24, 600 } },
        0.8,
        &.{ .{ 0, 0 }, .{ 0.04, 0.6 }, .{ 0.15, 1 }, .{ 0.24, 0 } },
    );
    try track.play(try matter.sum(gpa, &.{
        .{ try rasp.wire(gpa, 0.26, 187, 0.009, 18, 0.55), 0, 0.7 },
        .{ try grist.struck(gpa, 0.12, wet[1], 0.0015), 0, 0.7 },
        .{ drags, 0.03, 0.4 },
    }), 0, 0.45, 0);
}

// 3: the hedge stands up in the cut: shoots push out, twigs and leaves after them
fn grows(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const shoots = try rasp.strain(
        gpa,
        seed,
        0.42,
        &.{ .{ 0, 30 }, .{ 0.2, 75 }, .{ 0.42, 26 } },
        &.{ .{ 430, 1, 0.026 }, .{ 1020, 0.9, 0.014 }, .{ 2300, 0.7, 0.007 } },
        &.{ .{ 0, 0.5 }, .{ 0.2, 1 }, .{ 0.42, 0.4 } },
    );
    const leaves = try matter.rush(
        gpa,
        seed,
        0.55,
        &.{ .{ 0, 900 }, .{ 0.3, 2400 }, .{ 0.55, 2900 } },
        0.6,
        &.{ .{ 0, 0 }, .{ 0.16, 0.7 }, .{ 0.3, 1 }, .{ 0.55, 0 } },
    );
    try track.speak(try matter.sum(gpa, &.{
        .{ shoots, 0, 0.8 },
        .{ leaves, 0, 0.16 },
        .{ try rasp.patter(gpa, seed, 0.4, 70, 1600, 4200, 0.004), 0.2, 0.3 },
    }), 0, 0.72, 0);
}

// 1 the loose handle knocks in its socket, 2 the wire coil slides on the shaft, 3 bramble brushes
fn loose(track: *Track, now: Cue, much: f32) !void {
    const gpa = track.gpa;
    const seed = rasp.take(now);
    const sound = switch (now.level) {
        1 => try rasp.strain(
            gpa,
            seed,
            0.05,
            &.{ .{ 0, 30 }, .{ 0.05, 45 } },
            &.{ .{ 610, 1, 0.02 }, .{ 1480, 0.7, 0.012 }, .{ 2650, 0.4, 0.008 } },
            &.{ .{ 0, 1 }, .{ 0.05, 0.4 } },
        ),
        2 => try matter.sum(gpa, &.{
            .{ try rasp.wire(gpa, 0.09, rasp.off(seed, 430, 0.1), 0.004, 9, 0.6), 0.012, 0.35 },
            .{ try rasp.grit(
                gpa,
                seed,
                0.06,
                &.{ .{ 0, 2100 }, .{ 0.06, 3000 } },
                700,
                &.{ .{ 0, 0.3 }, .{ 0.03, 1 }, .{ 0.06, 0 } },
            ), 0, 0.6 },
        }),
        else => try matter.sum(gpa, &.{
            .{ try rasp.patter(gpa, seed, 0.12, 130, 1700, 4800, 0.004), 0, 0.7 },
            .{ try rasp.air(gpa, seed, 0.05, 0.12, 900, 2200, 0.7), 0, 0.5 },
        }),
    };
    try track.speak(sound, 0, 0.1 * much, 0);
}

fn steps(track: *Track, now: Cue) !void {
    try loose(track, now, if (now.before % 2 == 0) 0.8 else 0.55);
}

fn runs(track: *Track, now: Cue) !void {
    try loose(track, now, if (now.before % 2 == 0) 1.2 else 0.9);
}
