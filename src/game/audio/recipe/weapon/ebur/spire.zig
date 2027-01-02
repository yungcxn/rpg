//! Ebur's high arrows heard: up and gone, the air of their fall, the ground they drive into

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Rng = @import("engine:Rng.zig");
const Cue = @import("../../form/wolf/Cue.zig");
const Track = @import("../../form/wolf/Track.zig");
const grist = @import("../../form/wolf/grist.zig");
const words = @import("../../form/wolf/words.zig");
const basalt = @import("../moon/basalt.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const num = basalt.num;

const said = [_]words.Row{
    .{ .label = "climbs", .say = climbs, .seconds = &.{ 0.3, 0.32, 0.34 } },
    .{ .label = "comes", .say = comes, .seconds = &.{ 0.3, 0.36, 0.5 } },
    .{ .label = "down1", .say = down, .number = 1, .seconds = &.{ 0.36, 0.4, 0.55 } },
    .{ .label = "down2", .say = down, .number = 2, .seconds = &.{ 0, 0.36, 0.55 } },
    .{ .label = "down3", .say = down, .number = 3, .seconds = &.{ 0, 0, 0.55 } },
};
pub const sounds = words.named("ebur_", &said);

/// seconds the first is heard falling before it lands; the others follow it as they land
pub const heard = 17.0 / 60.0;
const apart = 4.0 / 60.0;

// up and away: it thins out, then there is nothing
fn climbs(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const out = try signal.silence(gpa, 0.34);
    for (0..now.level) |k| {
        const size = 1 + 0.2 * num(k);
        const first = now.of(.{ 850, 600, 380 }) * size;
        const last = now.of(.{ 3600, 2500, 1900 }) * size;
        const air = try matter.rush(gpa, basalt.take(now) + k, 0.26, &.{
            .{ 0, first }, .{ 0.26, last },
        }, now.of(.{ 1.1, 0.8, 0.8 }), &.{
            .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.09, 0.55 }, .{ 0.18, 0.15 }, .{ 0.26, 0 },
        });
        ruffled(air, k + 3, now.of(.{ 90, 45, 30 }), 0.6);
        signal.add(out, air, 0.019 * num(k), 0.8);
    }
    try track.speak(out, 0, 0.2, 0);
    try basalt.weigh(track, -30);
}

// air torn by a thing that comes at you: nearer is louder and wider, and lower as it passes
fn comes(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const out = try signal.silence(gpa, heard + 2 * apart);
    const top = heard - 0.024;
    for (0..now.level) |k| {
        const seed = basalt.take(now) + 3 * k;
        const off = 1 + 0.17 * num(k);
        const from = now.of(.{ 3300, 2000, 1250 }) * off;
        const to = now.of(.{ 1150, 640, 330 }) * off;
        const air = try matter.rush(gpa, seed, heard, &.{
            .{ 0, from }, .{ top * 0.6, from * 0.8 }, .{ top, to }, .{ heard, to },
        }, now.of(.{ 1.2, 0.8, 0.7 }), &.{
            .{ 0, 0.02 }, .{ top * 0.45, 0.14 }, .{ top * 0.8, 0.5 }, .{ top, 1 }, .{ heard, 0 },
        });
        // feathers purr, a flame is thrown about, a great thing only pushes
        ruffled(air, seed, now.of(.{ 95, 42, 26 }), now.of(.{ 0.55, 0.8, 0.35 }));
        signal.add(out, air, apart * num(k), 0.9 - 0.12 * num(k));
    }
    try track.speak(out, 0, 0.24, 0);
    try basalt.weigh(track, -27 + 0.5 * now.more());
}

// one arrow into the ground: what it is made of on top, what the ground answers below
fn down(track: *Track, now: Cue) !void {
    const gpa = track.gpa;
    const seed = basalt.take(now);
    // of three no two alike and no stairs: the second is the deepest
    const size = ([3]f32{ 1, 0.86, 1.13 })[now.number - 1];
    const ground = try grist.struck(gpa, 0.34, &.{
        .{ now.of(.{ 146, 118, 88 }) * size, 1, now.of(.{ 0.1, 0.14, 0.19 }) },
        .{ now.of(.{ 233, 187, 139 }) * size, 0.9, now.of(.{ 0.07, 0.1, 0.14 }) },
        .{ now.of(.{ 408, 322, 251 }) * size, 0.7, now.of(.{ 0.04, 0.05, 0.08 }) },
    }, now.of(.{ 0.0022, 0.003, 0.0034 }));
    const made = switch (now.level) {
        1 => try ivory(gpa, seed, size, ground),
        2 => try ember(gpa, seed, size, ground),
        else => try light(gpa, seed, size, ground),
    };
    try track.play(made, 0, 0.5, 0);
    if (now.level == 2) try track.speak(try folds(gpa, seed), 0.01, 0.26, 0);
    try basalt.weigh(track, -21 + 0.5 * now.more());
}

fn ivory(gpa: Gpa, seed: usize, size: f32, ground: Samples) !Samples {
    const shaft = try grist.struck(gpa, 0.12, &.{
        .{ 521 * size, 1, 0.05 }, .{ 893 * size, 0.8, 0.028 }, .{ 1770, 0.5, 0.011 },
    }, 0.0007);
    const crumbs = try soil(gpa, seed, 0.2, 520, 2300);
    const bite = try grist.bite(gpa, seed, 2700, 0.012);
    return grist.press(try matter.sum(gpa, &.{
        .{ ground, 0, 1 }, .{ shaft, 0, 0.8 }, .{ crumbs, 0.045, 0.4 }, .{ bite, 0, 0.4 },
    }), 2.2);
}

fn ember(gpa: Gpa, seed: usize, size: f32, ground: Samples) !Samples {
    const shaft = try grist.struck(gpa, 0.1, &.{
        .{ 378 * size, 0.9, 0.05 }, .{ 742 * size, 1, 0.032 }, .{ 1290 * size, 0.6, 0.014 },
    }, 0.0009);
    const char = try grist.tear(gpa, seed, 0.09, 12, &.{
        .{ 560 * size, 1, 0.015 }, .{ 1480, 0.8, 0.007 },
    });
    const crumbs = try soil(gpa, seed, 0.18, 420, 1700);
    return grist.press(try matter.sum(gpa, &.{
        .{ ground, 0, 0.6 }, .{ shaft, 0, 0.9 }, .{ char, 0, 0.5 }, .{ crumbs, 0.05, 0.25 },
    }), 2.2);
}

// a spade with all his weight: it goes through roots, clods come back down
fn light(gpa: Gpa, seed: usize, size: f32, ground: Samples) !Samples {
    const blade = try matter.rush(gpa, seed, 0.09, &.{
        .{ 0, 1900 * size }, .{ 0.09, 750 },
    }, 0.8, &.{ .{ 0, 1 }, .{ 0.03, 0.7 }, .{ 0.09, 0 } });
    const roots = try grist.tear(gpa, seed, 0.1, 9, &.{
        .{ 460 * size, 1, 0.024 }, .{ 1050 * size, 0.7, 0.012 },
    });
    const clods = try soil(gpa, seed, 0.42, 230, 1100);
    matter.muffle(clods, &.{.{ 0, 1500 }});
    return grist.press(try matter.sum(gpa, &.{
        .{ ground, 0, 1 },      .{ blade, 0, 0.38 }, .{ roots, 0.004, 0.4 },
        .{ clods, 0.11, 0.45 },
    }), 2.5);
}

// the flame it drags behind catches up and folds over it: air, no crackle
fn folds(gpa: Gpa, seed: usize) !Samples {
    const air = try matter.rush(gpa, seed, 0.24, &.{
        .{ 0, 420 }, .{ 0.05, 980 }, .{ 0.24, 340 },
    }, 0.8, &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.12, 0.35 }, .{ 0.24, 0 } });
    ruffled(air, seed, 34, 0.55);
    return air;
}

fn soil(gpa: Gpa, seed: usize, long: f32, low: f32, high: f32) !Samples {
    return matter.pieces(gpa, seed, long, &.{
        .{ 0, 40 }, .{ long * 0.3, 90 }, .{ long, 14 },
    }, low, high, 0.01, &.{ .{ 0, 0.4 }, .{ long * 0.3, 1 }, .{ long, 0.12 } });
}

// its loudness thrown about `each_second` times, `depth` at the most
fn ruffled(samples: Samples, seed: usize, each_second: f32, depth: f32) void {
    var rng: Rng = .init(@as(u32, @truncate(seed)) *% 2654435761 +% 73);
    var goal: f32 = 1;
    var loud: f32 = 1;
    var left: f32 = 0;
    for (samples) |*sample| {
        if (left <= 0) {
            left = signal.rate / each_second * (0.5 + signal.chance(&rng));
            goal = 1 - depth * signal.chance(&rng);
        }
        left -= 1;
        loud += (goal - loud) * 4 * each_second / signal.rate;
        sample.* *= loud;
    }
}
