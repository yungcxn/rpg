//! the coast's, the harbour's and the falls' own sounds as code: sand, sea, wind, wood, water

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Rng = @import("engine:Rng.zig");

const Gpa = std.mem.Allocator;
const Made = layered.Made;
const Samples = signal.Samples;
const Mode = matter.Mode;

pub const air_coast_sand: Made = .of(3.4, sand, .{ 3.4, 3 });
pub const air_coast_sand_b: Made = .of(3.4, sand, .{ 3.4, 8 });
pub const air_coast_chop: Made = .of(2.2, chop, .{ 2.2, 5 });
pub const air_coast_chop_b: Made = .of(2.2, chop, .{ 2.2, 12 });
pub const air_coast_tower: Made = .of(4.2, tower, .{ 4.2, 21 });
pub const air_harbour_knock: Made = .of(0.9, barrel, .{ 0.9, 3 });
pub const air_harbour_knock_b: Made = .of(0.9, barrel, .{ 0.9, 12 });
pub const air_harbour_plank: Made = .of(0.5, plank, .{ 0.5, 5 });
pub const air_harbour_roll: Made = .of(1.9, rolling, .{ 1.9, 6 });
pub const air_harbour_roll_b: Made = .of(1.9, rolling, .{ 1.9, 16 });
pub const air_falls_boom: Made = .of(1.8, boom, .{ 1.8, 3 });

fn rng_of(seed: usize) Rng {
    return .init(@as(u32, @truncate(seed)) *% 2654435761 +% 97);
}

/// parts into a sound exactly `long` seconds, no louder than `loud`, silent at both ends
fn mix(gpa: Gpa, long: f32, loud: f32, parts: []const matter.Part) !Samples {
    const out = try signal.silence(gpa, long);
    for (parts) |part| {
        const start = signal.samples_in(part[1]);
        const room = out.len -| start;
        signal.add(out, part[0][0..@min(part[0].len, room)], part[1], part[2]);
    }
    signal.no_offset(out);
    signal.level(out, loud);
    signal.ends(out, 0.004, @min(0.06, long * 0.1));
    return out;
}

/// a bubble closing: a sine that dies fast, a little higher as it goes
fn bubble(gpa: Gpa, hz: f32, long: f32) !Samples {
    const out = try signal.silence(gpa, long);
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const value = signal.sine(signal.turn(&phase, hz * (1 + 0.35 * share * share)));
        sample.* = value * signal.decay(now, long * 0.8);
    }
    signal.ends(out, 0.002, long * 0.2);
    return out;
}

// dry grains hopping over sand: they swell with the wind's push and thin out
fn sand(gpa: Gpa, long: f32, seed: usize) !Samples {
    const swell: []const [2]f32 = &.{
        .{ 0, 0 }, .{ 0.9, 0.55 }, .{ 1.4, 1 }, .{ 1.9, 0.6 }, .{ 2.4, 0.7 }, .{ long, 0 },
    };
    const each: []const [2]f32 = &.{ .{ 0, 60 }, .{ 1.4, 420 }, .{ long, 50 } };
    const grains = try matter.pieces(gpa, seed, long, each, 1500, 4200, 0.004, swell);
    const air = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 700 }, .{ 1.4, 1250 }, .{ long, 600 } },
        0.8,
        swell,
    );
    matter.muffle(grains, &.{.{ 0, 5200 }});
    return mix(gpa, long, 0.6, &.{ .{ grains, 0, 0.55 }, .{ air, 0, 0.5 } });
}

// short waves the wind sets against stone, a handful, uneven
fn chop(gpa: Gpa, long: f32, seed: usize) !Samples {
    var rng = rng_of(seed);
    var parts: [12]matter.Part = undefined;
    var now: f32 = 0.05;
    for (0..parts.len / 2) |i| {
        const strong = 0.35 + 0.65 * signal.chance(&rng);
        const lap = try matter.rush(
            gpa,
            seed + 3 * i,
            0.3,
            &.{ .{ 0, 420 }, .{ 0.08, 900 }, .{ 0.3, 380 } },
            0.9,
            &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.3, 0 } },
        );
        parts[2 * i] = .{ lap, now, 0.6 * strong };
        parts[2 * i + 1] = .{
            try bubble(gpa, 300 + 260 * signal.chance(&rng), 0.09),
            now + 0.09,
            0.35 * strong,
        };
        now += 0.17 + 0.3 * signal.chance(&rng);
    }
    return mix(gpa, long, 0.6, &parts);
}

// wind through the tower's lattice: narrow bands of air that wander, no tone of its own
fn tower(gpa: Gpa, long: f32, seed: usize) !Samples {
    const swell: []const [2]f32 = &.{
        .{ 0, 0 },
        .{ 1.5, 1 },
        .{ 2.3, 0.6 },
        .{ 2.9, 0.8 },
        .{ long, 0 },
    };
    const low = try matter.rush(
        gpa,
        seed,
        long,
        &.{ .{ 0, 170 }, .{ 1.6, 215 }, .{ long, 165 } },
        9,
        swell,
    );
    const mid = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 395 }, .{ 1.9, 470 }, .{ long, 380 } },
        11,
        swell,
    );
    const air = try matter.rush(gpa, seed + 2, long, &.{.{ 0, 850 }}, 1, swell);
    return mix(gpa, long, 0.6, &.{ .{ low, 0, 0.8 }, .{ mid, 0.15, 0.35 }, .{ air, 0, 0.12 } });
}

// an empty barrel against stone: hollow, deep, the staves clap after it
fn barrel(gpa: Gpa, long: f32, seed: usize) !Samples {
    const off = 1 + 0.02 * @as(f32, @floatFromInt(seed % 5));
    const staves = [_]Mode{
        .{ 118 * off, 1, 0.24 },    .{ 196 * off, 0.8, 0.19 },  .{ 331 * off, 0.45, 0.11 },
        .{ 562 * off, 0.25, 0.06 }, .{ 940 * off, 0.12, 0.03 },
    };
    const one = try matter.struck(gpa, 0.45, &staves, 0.0024);
    const two = try matter.struck(gpa, 0.35, staves[1..], 0.003);
    const lap = try matter.rush(
        gpa,
        seed,
        0.3,
        &.{ .{ 0, 500 }, .{ 0.3, 320 } },
        0.9,
        &.{ .{ 0, 0 }, .{ 0.06, 1 }, .{ 0.3, 0 } },
    );
    return mix(gpa, long, 0.9, &.{
        .{ one, 0, 0.85 },
        .{
            two,
            0.19 + 0.01 * @as(f32, @floatFromInt(seed % 7)),
            0.3,
        },
        .{ lap, 0.08, 0.34 },
    });
}

// a plank's end on stone, short and full
fn plank(gpa: Gpa, long: f32, seed: usize) !Samples {
    const off = 1 + 0.015 * @as(f32, @floatFromInt(seed % 11));
    const wood = [_]Mode{
        .{ 292 * off, 1, 0.09 }, .{ 705 * off, 0.6, 0.05 }, .{ 1280 * off, 0.3, 0.028 },
    };
    const one = try matter.struck(gpa, 0.2, &wood, 0.0013);
    return mix(gpa, long, 0.6, &.{ .{ one, 0, 0.8 }, .{ one, 0.13, 0.25 } });
}

// the barrel rocks on the sand: grit under it, the hollow inside answers
fn rolling(gpa: Gpa, long: f32, seed: usize) !Samples {
    const swell: []const [2]f32 = &.{
        .{ 0, 0 },
        .{ 0.5, 1 },
        .{ 0.95, 0.35 },
        .{ 1.3, 0.7 },
        .{ long, 0 },
    };
    const grit = try matter.pieces(
        gpa,
        seed,
        long,
        &.{ .{ 0, 40 }, .{ 0.6, 130 }, .{ long, 30 } },
        300,
        1500,
        0.008,
        swell,
    );
    matter.muffle(grit, &.{.{ 0, 1700 }});
    const drag = try matter.rush(
        gpa,
        seed + 2,
        long,
        &.{ .{ 0, 380 }, .{ 0.6, 620 }, .{ long, 340 } },
        0.8,
        swell,
    );
    const inside = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 120 }, .{ 0.6, 150 }, .{ long, 112 } },
        4,
        swell,
    );
    return mix(gpa, long, 0.65, &.{ .{ grit, 0, 0.22 }, .{ drag, 0, 0.7 }, .{ inside, 0, 0.3 } });
}

// a heavy sheet of water comes down at once: more felt than heard
fn boom(gpa: Gpa, long: f32, seed: usize) !Samples {
    const low = try matter.rush(
        gpa,
        seed,
        long,
        &.{ .{ 0, 90 }, .{ 0.4, 125 }, .{ long, 70 } },
        1.1,
        &.{ .{ 0, 0 }, .{ 0.35, 1 }, .{ 0.8, 0.4 }, .{ long, 0 } },
    );
    const mid = try matter.rush(
        gpa,
        seed + 1,
        long,
        &.{ .{ 0, 300 }, .{ long, 220 } },
        0.8,
        &.{ .{ 0, 0 }, .{ 0.4, 1 }, .{ long, 0 } },
    );
    return mix(gpa, long, 0.75, &.{ .{ low, 0, 0.9 }, .{ mid, 0, 0.18 } });
}
