//! the bridge let fall: air, the ground dull and wide, and only then the iron, late and long

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const clang = @import("clang.zig");

const Samples = signal.Samples;

const said = [_]words.Row{
    .{ .label = "falls", .say = falls, .number = 1, .seconds = &.{ 0.18, 0.22, 0.28 } },
    .{ .label = "lands", .say = lands, .number = 1, .seconds = &.{ 0.82, 0.97, 0.77 } },
    .{ .label = "fells", .say = fells, .number = 1, .seconds = &.{ 0.97, 1.17, 0.97 } },
    .{ .label = "crashes", .say = crashes, .number = 1, .seconds = &.{ 1.52, 1.82, 1.52 } },
    .{ .label = "rises1", .say = rises, .number = 1, .seconds = &.{ 0.62, 0.4, 0.4 } },
    .{ .label = "rises2", .say = rises, .number = 2, .seconds = &.{ 0.78, 0.56, 0.57 } },
    .{ .label = "slaps", .say = slaps, .number = 1, .seconds = &.{ 0.38, 0.38, 0.38 } },
    .{ .label = "hoists", .say = hoists, .number = 1, .seconds = &.{ 0.45, 0.45, 0.52 } },
    .{ .label = "carries1", .say = carries, .number = 1, .seconds = &.{ 0.22, 0.22, 0.22 } },
    .{ .label = "carries2", .say = carries, .number = 3, .seconds = &.{ 0.22, 0.22, 0.22 } },
    .{ .label = "trembles", .say = trembles, .number = 1, .seconds = &.{ 0.65, 0.65, 0.65 } },
    .{ .label = "leans", .say = leans, .number = 1, .seconds = &.{ 0.3, 0.3, 0.3, 0.3, 0.3, 0.3 } },
};
pub const sounds = words.named("bridge_", &said);

fn seed_of(now: Cue) usize {
    return now.level * 100 + now.before * 7;
}

// seconds from its first air to the ground
const falls_for = [3]f32{ 0.167, 0.2, 0.267 };

// the air under it has nowhere to go: loudest 25 ms before the ground, then shut off
fn falls(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const until = now.of(falls_for);
    const top = @max(until - 0.025, 0.03);
    const end = until + 0.012;
    const low = now.of(.{ 260, 330, 170 });
    const under = try clang.earth(
        gpa,
        seed_of(now) + 50,
        end,
        &.{ .{ 0, low }, .{ top, low * 3.4 }, .{ end, low * 1.5 } },
        &.{ .{ 0, 0 }, .{ top * 0.55, 0.22 }, .{ top, 1 }, .{ end, 0 } },
    );
    // the lattice is full of holes: it whistles, dull, each window its own
    const through = try matter.rush(
        gpa,
        seed_of(now) + 51,
        end,
        &.{
            .{
                0,
                now.of(.{ 600, 900, 420 }),
            },
            .{ top, now.of(.{ 1200, 2100, 800 }) },
            .{ end, 700 },
        },
        now.of(.{ 0.9, 2.2, 0.7 }),
        &.{ .{ 0, 0 }, .{ top * 0.6, 0.25 }, .{ top, 1 }, .{ end, 0 } },
    );
    const all = try matter.sum(gpa, &.{ .{ under, 0, 1 }, .{ through, 0, 0.35 } });
    try track.speak(all, 0, now.of(.{ 0.3, 0.3, 0.36 }), 0);
}

// one light: flat on the grass
fn lands(track: *Track, now: Cue) !void {
    const all = try blow(track, now, .{
        .low = now.of(.{ 78, 70, 57 }),
        .long = now.of(.{ 0.24, 0.24, 0.3 }),
        .ring = now.of(.{ 0.8, 0.95, 0.75 }),
        .late = now.of(.{ 0.12, 0.1, 0.14 }),
        .song = now.of(.{ 0.52, 0.5, 0.44 }),
        .hops = &.{.{ .at = 0.085, .loud = 0.8 }},
        .crumbs = now.of(.{ 0.5, 0.7, 0.75 }),
    });
    try track.play(all, 0, 0.66, 0);
    if (now.level == 3) try slab(track, now, 0.05, 0.2);
}

// stood up and tapped: like a tree, the ground gives way under it
fn fells(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const all = try blow(track, now, .{
        .low = now.of(.{ 66, 58, 47 }),
        .long = now.of(.{ 0.4, 0.4, 0.46 }),
        .ring = now.of(.{ 0.95, 1.15, 0.95 }),
        .late = now.of(.{ 0.11, 0.1, 0.13 }),
        .song = now.of(.{ 0.46, 0.46, 0.4 }),
        .hops = &.{ .{ .at = 0.07, .loud = 0.8 }, .{ .at = 0.17, .loud = 0.4 } },
        .crumbs = 1,
    });
    const whole = try matter.sum(
        gpa,
        &.{
            .{ all, 0, 1 },
            .{ try gives_way(track, now, 4, 0.16), 0.012, 0.55 },
        },
    );
    try track.play(whole, 0, 0.76, 0);
}

// carried and let go where he looks: the greatest, the ground runs open ahead of it
fn crashes(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const all = try blow(track, now, .{
        .low = now.of(.{ 58, 51, 43 }),
        .long = now.of(.{ 0.46, 0.48, 0.58 }),
        .ring = now.of(.{ 1.5, 1.8, 1.5 }),
        .late = now.of(.{ 0.16, 0.15, 0.2 }),
        .song = now.of(.{ 0.55, 0.55, 0.5 }),
        .hops = &.{ .{ .at = 0.09, .loud = 0.9 }, .{ .at = 0.3, .loud = 0.3 } },
        .crumbs = 1.3,
    });
    const whole = try matter.sum(gpa, &.{
        .{ all, 0, 1 },
        .{ try clang.mass(gpa, 77, now.of(.{ 92, 84, 71 }), 0.26), 0.028, 0.45 },
        .{ try gives_way(track, now, 8, 0.42), 0.02, 0.75 },
    });
    try track.play(grist.press(whole, 1.9), 0, 1, 0);
    // a second voice: the weight alone, one is not enough
    try track.speak(try clang.mass(gpa, 78, now.of(.{ 71, 64, 52 }), 0.34), 0, 0.55, 0);
}

// what the blow pushed out of the ground: sods, wet earth through the windows, plates of road
fn rises(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const held = now.number == 2;
    const long: f32 = if (held) 0.42 else 0.26;
    const out = switch (now.level) {
        1 => try matter.sum(gpa, &.{
            .{
                try clang.rips(
                    gpa,
                    seed_of(now),
                    long * 0.6,
                    7,
                    &.{ .{ 210, 1, 0.05 }, .{ 480, 0.7, 0.03 }, .{ 1100, 0.3, 0.012 } },
                ),
                0,
                0.8,
            },
            .{
                try clang.crumbs(
                    gpa,
                    3,
                    long + 0.3,
                    &.{ .{ 0, 6 }, .{ 0.2, 26 }, .{ long + 0.3, 8 } },
                    120,
                    420,
                    0.035,
                    &.{ .{ 0, 0.2 }, .{ 0.22, 1 }, .{ long + 0.3, 0.2 } },
                ),
                0.06,
                0.7,
            },
        }),
        2 => try squeeze(track, now, if (held) 11 else 5, long),
        else => try matter.sum(gpa, &.{
            .{
                try clang.rips(
                    gpa,
                    seed_of(now),
                    long,
                    if (held) 13 else 7,
                    &.{
                        .{ 184, 1, 0.09 },
                        .{ 402, 0.8, 0.05 },
                        .{ 910, 0.5, 0.022 },
                        .{ 2050, 0.3, 0.01 },
                    },
                ),
                0,
                0.9,
            },
            .{
                try matter.grind(
                    gpa,
                    21,
                    long + 0.12,
                    &.{ .{ 0, 60 }, .{ long, 20 } },
                    1,
                    &.{ .{ 163, 1, 0.05 }, .{ 351, 0.8, 0.03 }, .{ 790, 0.4, 0.015 } },
                    &.{ .{ 0, 0.2 }, .{ long * 0.5, 1 }, .{ long + 0.12, 0 } },
                ),
                0.03,
                0.55,
            },
        }),
    };
    if (now.level == 1) matter.muffle(out, &.{.{ 0, 3500 }});
    try track.play(out, 0, if (held) now.of(.{ 0.22, 0.34, 0.32 }) else 0.22, 0);
}

// its end jumps and comes down a second time
fn slaps(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const flat = try clang.driven(
        gpa,
        try along(track, now, 0.03, 3, 0.0018),
        clang.bodies[level],
        61,
        null,
    );
    signal.level(flat, 0.9);
    const all = try matter.sum(gpa, &.{
        .{ try clang.mass(gpa, 60, now.of(.{ 88, 80, 66 }), 0.2), 0, 1 },
        .{ flat, 0, 0.7 },
        .{ try clang.sheds(gpa, now, 0.35, 0.8), 0.03, 0.16 },
    });
    signal.ends(all, 0.001, 0.03);
    try track.play(all, 0, 0.23, 0);
}

// under the near end and up: what lay on it is thrown, the joints groan, higher till it stands
fn hoists(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const long = now.of(.{ 0.4, 0.4, 0.47 });
    const jerk = try clang.driven(
        gpa,
        try clang.pushes(
            gpa,
            70,
            0.2,
            &.{
                .{ .at = 0, .loud = 1, .dull = 0.003 },
                .{ .at = 0.018, .loud = 0.6 },
            },
        ),
        clang.bodies[level],
        seed_of(now),
        null,
    );
    signal.level(jerk, 0.9);
    const joints = try clang.groan(
        gpa,
        seed_of(now) + 71,
        long,
        (&[_]usize{ 5, 8, 6 })[level],
        &.{ .{ 0, now.of(.{ 62, 95, 48 }) }, .{ long, now.of(.{ 150, 230, 115 }) } },
        clang.rings[level],
        &.{ .{ 0, 0.15 }, .{ long * 0.55, 1 }, .{ long * 0.9, 0.75 }, .{ long, 0 } },
    );
    const all = try matter.sum(gpa, &.{
        .{ jerk, 0, 0.6 },
        .{ try clang.mass(gpa, 72, 104, 0.12), 0, 0.75 },
        .{ joints, 0.05, 0.5 },
    });
    try track.play(all, 0, 0.33, 0);
}

// upright on his shoulder: it sways, every stage more joints work
fn carries(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const k = now.number - 1;
    const stage = clang.num(k);
    const long = 0.215;
    const sway = try clang.groan(
        gpa,
        now.level * 10 + k + 80,
        long,
        2 + 2 * k,
        &.{ .{ 0, 60 + 28 * stage }, .{ long, 84 + 40 * stage } },
        clang.rings[now.level - 1],
        &.{ .{ 0, 0.1 }, .{ long * 0.4, 1 }, .{ long, 0 } },
    );
    const step = try matter.sum(gpa, &.{
        .{ sway, 0, 0.55 },
        .{ try clang.mass(gpa, 90 + k, 96 - 9 * stage, 0.13), 0, 0.5 + 0.2 * stage },
    });
    try track.play(step, 0, 0.2 + 0.07 * stage, 0);
}

// then it stands in balance and only waits: a tremble, not one tone
fn trembles(track: *Track, now: Cue) !void {
    const rest = 0.65;
    const shake = try clang.creak(
        track.gpa,
        now.level + 95,
        rest - 0.05,
        &.{ .{ 0, 34 }, .{ rest, 46 } },
        clang.rings[now.level - 1],
        &.{ .{ 0, 1 }, .{ rest, 0.6 } },
    );
    matter.muffle(shake, &.{.{ 0, 1800 }});
    try track.speak(shake, 0, 0.13, 0);
}

// the big one takes it on the chest: no ground, so the iron clanks at once and stays
fn leans(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const level = now.level - 1;
    const clank = try clang.driven(
        gpa,
        try along(track, now, 0.02, 3, 0.001),
        clang.bodies[level],
        101,
        null,
    );
    signal.level(clank, 0.9);
    const all = try matter.sum(
        gpa,
        &.{
            .{ clank, 0, 0.8 },
            .{ try clang.mass(gpa, 100, 101, 0.18), 0, 0.9 },
        },
    );
    try track.play(all, 0, 0.42, 0);
}

/// the length arrives: the near end first, the tip last, `wide` seconds from one to the other
fn along(track: *Track, now: Cue, wide: f32, count: usize, dull: f32) !Samples {
    var knocks: [8]clang.Knock = undefined;
    for (knocks[0..count], 0..) |*one, k| {
        const share = clang.num(k) / clang.num(count - 1);
        const off = 0.12 * @sin(clang.num(k * 5 + now.before));
        one.* = .{
            .at = wide * std.math.clamp(share + off, 0, 1.1),
            .loud = 0.55 + 0.45 * share,
            .dull = dull,
        };
    }
    return clang.pushes(track.gpa, seed_of(now), 0.3, knocks[0..count]);
}

const Blow = struct {
    low: f32, // hz of its weight
    long: f32, // seconds the weight stays
    ring: f32, // seconds its iron rings
    late: f32, // how long the ground holds the iron still
    song: f32, // how loud the ring is
    // knocks of the iron once it is free: a bounce, two boots
    hops: []const clang.Knock,
    crumbs: f32,
};

fn blow(track: *Track, now: Cue, say: Blow) !Samples {
    const gpa = track.gpa;
    const seed = seed_of(now);
    const level = now.level - 1;
    const wide = now.of(.{ 0.016, 0.026, 0.02 });
    const flat = try clang.driven(
        gpa,
        try along(track, now, wide, 4 + level, now.of(.{ 0.0007, 0.0005, 0.0012 })),
        clang.bodies[level],
        seed,
        null,
    );
    signal.level(flat, 0.9);
    signal.ends(flat, 0.001, 0.05);
    var first: [6]clang.Knock = undefined;
    first[0] = .{ .at = 0.002, .loud = 1, .dull = now.of(.{ 0.0007, 0.0004, 0.0011 }) };
    for (say.hops, first[1..][0..say.hops.len]) |hop, *one| one.* = hop;
    const free = try clang.driven(
        gpa,
        try clang.pushes(gpa, seed + 1, say.ring, first[0 .. 1 + say.hops.len]),
        clang.rings[level],
        seed + 2,
        null,
    );
    const pressed = try clang.earth(
        gpa,
        seed + 3,
        0.34,
        &.{ .{ 0, 900 }, .{ 0.03, now.of(.{ 900, 1300, 620 }) }, .{ 0.34, 260 } },
        &.{ .{ 0, 0.4 }, .{ 0.02, 1 }, .{ 0.1, 0.45 }, .{ 0.34, 0 } },
    );
    return matter.sum(gpa, &.{
        .{ try clang.mass(gpa, seed, say.low, say.long), 0, 0.8 },
        .{ flat, 0, now.of(.{ 0.6, 0.62, 0.8 }) },
        .{
            try clang.gravel(
                gpa,
                seed + 4,
                0.16,
                now.of(.{ 900, 700, 420 }),
                now.of(.{ 5200, 6200, 3800 }),
            ),
            0,
            now.of(.{ 0.5, 0.42, 0.62 }),
        },
        .{
            try grist.bite(
                gpa,
                seed + 5,
                now.of(.{ 3300, 4300, 2300 }),
                0.035,
            ),
            0,
            now.of(.{ 0.5, 0.48, 0.44 }),
        },
        .{ pressed, 0, now.of(.{ 0.3, 0.36, 0.42 }) },
        .{ clang.late(free, say.late), 0, say.song },
        .{ try clang.sheds(gpa, now, 0.3 + 0.2 * say.crumbs, say.crumbs), 0.07, 0.13 * say.crumbs },
    });
}

/// the ground tears under it: cracks run away along its line, each further off, never even
fn gives_way(track: *Track, now: Cue, cracks: usize, long: f32) !Samples {
    const gpa = track.gpa;
    var rng = clang.rng_of(seed_of(now) + 30);
    var knocks: [8]clang.Knock = undefined;
    for (knocks[0..cracks], 0..) |*one, k| {
        const share = clang.num(k) / clang.num(cracks);
        one.* = .{
            .at = long * (share + 0.1 * signal.white(&rng)),
            .loud = (1 - 0.6 * share) * (0.6 + 0.4 * signal.chance(&rng)),
            .dull = 0.0022 + 0.001 * share,
        };
    }
    const push = try clang.pushes(gpa, seed_of(now) + 31, long + 0.16, knocks[0..cracks]);
    const out = try clang.driven(gpa, push, switch (now.level) {
        1 => &.{
            .{ 132, 1, 0.09 },
            .{ 268, 0.9, 0.06 },
            .{ 530, 0.5, 0.03 },
            .{ 1250, 0.3, 0.014 },
        },
        2 => &.{ .{ 118, 1, 0.1 }, .{ 226, 1, 0.07 }, .{ 390, 0.5, 0.04 }, .{ 840, 0.3, 0.02 } },
        else => &.{
            .{ 104, 1, 0.12 },
            .{ 193, 1, 0.09 },
            .{ 377, 0.9, 0.06 },
            .{ 860, 0.7, 0.03 },
            .{ 1900, 0.5, 0.014 },
        },
    }, 32, null);
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.03);
    return out;
}

/// wet earth comes up through the windows of the lattice, each a fat small pop, uneven
fn squeeze(track: *Track, now: Cue, count: usize, long: f32) !Samples {
    const gpa = track.gpa;
    var rng = clang.rng_of(seed_of(now) + 33);
    const out = try signal.silence(gpa, long + 0.14);
    for (0..count) |k| {
        const at = long * (clang.num(k) + 0.8 * signal.chance(&rng)) / clang.num(count);
        const hz = 150 + 210 * signal.chance(&rng);
        const size = 0.035 + 0.04 * signal.chance(&rng);
        const one = try signal.silence(gpa, size + 0.03);
        var phase: f32 = 0;
        var wet: signal.Filter = .{};
        for (one, 0..) |*sample, i| {
            const t = signal.seconds_at(i) / size;
            const rise = hz * (1 + 0.55 * t * t);
            const noise = wet.next(signal.white(&rng), rise * 3, 1.4).band;
            const body = signal.sine(signal.turn(&phase, rise)) + 0.9 * noise;
            sample.* = body * @min(t * 5, 1) * signal.decay(t, 1.9);
        }
        signal.ends(one, 0.002, 0.012);
        signal.add(out, one, at, 0.4 + 0.6 * signal.chance(&rng));
    }
    const mud = try clang.earth(
        gpa,
        34,
        long + 0.1,
        &.{ .{ 0, 500 }, .{ long, 900 } },
        &.{
            .{ 0, 0.2 },
            .{ long * 0.5, 1 },
            .{ long + 0.1, 0 },
        },
    );
    signal.add(out, mud, 0, 0.35);
    signal.level(out, 0.9);
    return out;
}

/// a slab cracks up at the tip of the road
fn slab(track: *Track, now: Cue, after: f32, share: f32) !void {
    const gpa = track.gpa;
    const crack = try clang.rips(
        gpa,
        seed_of(now) + 35,
        0.07,
        4,
        &.{
            .{ 230, 1, 0.07 },
            .{ 505, 0.9, 0.04 },
            .{ 1180, 0.6, 0.02 },
            .{ 2600, 0.3, 0.009 },
        },
    );
    try track.play(crack, after, share, 0);
}
