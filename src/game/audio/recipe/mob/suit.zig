//! the suit's sounds as code, the fish: knocks on an air bladder, gills that slap, a hollow jaw

const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Curve = @import("engine:audio/made/Throat.zig").Curve;
const Gpa = @import("std").mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;

pub const suit_knock: Made = .of(0.13, knocks, .{ 0, &[_]f32{0}, 0.32 });
pub const suit_knocks: Made = .of(0.55, knocks, .{ 1, &[_]f32{ 0, 0.42 }, 0.3 });
pub const suit_lid: Made = .of(0.19, lid, .{});
pub const suit_cloud: Made = .of(0.743, cloud, .{});
pub const suit_soft: Made = .of(0.29, soft, .{ 0, 0.16 });
pub const suit_soft_b: Made = .of(0.24, soft, .{ 1, 0.11 });
pub const suit_gape: Made = .of(0.31582, gape, .{});
pub const suit_snap: Made = .of(0.3, snap, .{ 72, 0 });
pub const suit_snap_b: Made = .of(0.355, snap, .{ 239, 0.35 });
pub const suit_bitten: Made = .of(0.1, bitten, .{});
pub const suit_miss: Made = .of(0.25, miss, .{});
pub const suit_shove_1: Made = .of(0.21, shove, .{ 119, 1 });
pub const suit_shove_2: Made = .of(0.27, shove, .{ 136, 2 });
pub const suit_shove_3: Made = .of(0.295, shove, .{ 153, 3 });
pub const suit_step: Made = .of(0.09, step, .{ 207, 146 });
pub const suit_step_b: Made = .of(0.09, step, .{ 211, 162 });
pub const suit_choke_1: Made = .of(1.225, choke, .{ 163, 1 });
pub const suit_choke_2: Made = .of(1.225, choke, .{ 255, 2 });
pub const suit_choke_3: Made = .of(1.225, choke, .{ 331, 3 });
pub const suit_crack_1: Made = .of(0.26, crack, .{ 171, 1 });
pub const suit_crack_2: Made = .of(0.26, crack, .{ 264, 2 });
pub const suit_crack_3: Made = .of(0.26, crack, .{ 338, 3 });
pub const suit_shut: Made = .of(0.36, shut, .{});
pub const suit_death: Made = .of(0.77, death, .{});
pub const suit_falls: Made = .of(0.302, flop, .{ 390, 1, 1 });
pub const suit_flop_1: Made = .of(0.302, flop, .{ 413, 1, 0.71 });
pub const suit_flop_2: Made = .of(0.324, flop, .{ 427, 2, 0.57 });
pub const suit_flop_3: Made = .of(0.346, flop, .{ 440, 3, 0.43 });
pub const suit_flop_4: Made = .of(0.368, flop, .{ 455, 4, 0.29 });
pub const suit_flop_5: Made = .of(0.39, flop, .{ 471, 5, 0.15 });
pub const suit_spills: Made = .of(0.52, spills, .{});
pub const suit_flick_1: Made = .of(0.11, flick, .{ 483, 0.24, 0.16 });
pub const suit_flick_2: Made = .of(0.11, flick, .{ 493, 0.19, 0.11 });
pub const suit_dark: Made = .of(0.215, dark, .{});

// one knock on the bladder: `full` 1 tight with air, 0 slack
fn knock(gpa: Gpa, full: f32, take: usize) !Samples {
    const hz = (96 + 58 * full) * (1 + 0.04 * @as(f32, @floatFromInt(take % 3)));
    const skin = try matter.struck(gpa, 0.13, &.{
        .{ hz, 0.8, 0.05 + 0.05 * full }, .{ hz * 1.59, 0.8, 0.05 },
        .{ hz * 2.9, 0.8, 0.03 },         .{ hz * 5.3, 0.45, 0.013 },
    }, 0.0032);
    const muscle = try matter.rush(gpa, take + 3, 0.02, &.{.{ 0, 620 }}, 1, &.{
        .{ 0, 1 }, .{ 0.02, 0 },
    });
    return matter.sum(gpa, &.{ .{ skin, 0, 0.9 }, .{ muscle, 0, 0.25 } });
}

fn knocks(gpa: Gpa, take: usize, places: []const f32, share: f32) !Samples {
    const parts = try gpa.alloc(matter.Part, places.len);
    for (parts, places, 0..) |*part, at, k| {
        part.* = .{ try knock(gpa, 1, take + k), at, share };
    }
    return matter.sum(gpa, parts);
}

// one gill lid on wet flesh; `dry` 1 when there is nothing left between them
fn gill(gpa: Gpa, seed: usize, dry: f32) !Samples {
    const opens: Curve = &.{ .{ 0, 700 }, .{ 0.045, 1500 + 700 * dry }, .{ 0.07, 800 } };
    const air = try matter.rush(gpa, seed, 0.07, opens, 1.4, &.{
        .{ 0, 0 }, .{ 0.045, 1 }, .{ 0.07, 0 },
    });
    const claps = try matter.struck(gpa, 0.05, &.{
        .{ 330 + 200 * dry, 1, 0.022 }, .{ 860 + 400 * dry, 0.7, 0.012 },
    }, 0.0022 - 0.0014 * dry);
    return matter.sum(gpa, &.{ .{ air, 0, 0.5 }, .{ claps, 0.045, 0.8 } });
}

// the case comes open
fn lid(gpa: Gpa) !Samples {
    const box = try matter.struck(gpa, 0.12, &.{
        .{ 262, 1, 0.06 }, .{ 575, 0.7, 0.03 }, .{ 1390, 0.4, 0.012 },
    }, 0.0012);
    const brass = [_]matter.Mode{ .{ 640, 1, 0.012 }, .{ 1350, 0.6, 0.007 } };
    const slows: Curve = &.{ .{ 0, 70 }, .{ 0.16, 38 } };
    const hinge = try matter.grind(gpa, 4, 0.16, slows, 0.5, &brass, &.{
        .{ 0, 1 }, .{ 0.16, 0.2 },
    });
    const all = try matter.sum(gpa, &.{ .{ box, 0, 0.8 }, .{ hinge, 0.03, 0.4 } });
    return signal.scaled(all, 0.42);
}

// he gulps it: three mouthfuls, each closed off by both gills at once
fn cloud(gpa: Gpa) !Samples {
    var parts: [3]matter.Part = undefined;
    for (&parts, [_]f32{ 0, 0.23, 0.52 }, 0..) |*part, at, k| {
        const big = 1 - 0.25 * @as(f32, @floatFromInt(k));
        const closes: Curve = &.{ .{ 0, 880 }, .{ 0.1, 330 }, .{ 0.13, 260 } };
        const gulp = try matter.rush(gpa, 11 + k, 0.13, closes, 2, &.{
            .{ 0, 0.3 }, .{ 0.07, 1 }, .{ 0.13, 0 },
        });
        const shuts = try gill(gpa, 15 + k, 0);
        const all = try matter.sum(gpa, &.{
            .{ gulp, 0, 0.8 }, .{ shuts, 0.1, 0.7 }, .{ shuts, 0.128, 0.5 },
        });
        part.* = .{ all, at, 0.42 * big };
    }
    return matter.sum(gpa, &parts);
}

// a drum hit from outside: it gives, and he answers with one knock, he does not care
fn soft(gpa: Gpa, take: usize, late: f32) !Samples {
    const flesh = try matter.struck(gpa, 0.13, &.{
        .{ 121, 1, 0.09 }, .{ 262, 0.9, 0.045 },
    }, 0.007);
    return matter.sum(gpa, &.{ .{ flesh, 0, 0.55 }, .{ try knock(gpa, 1, take), late, 0.4 } });
}

// knock, knock, knock: closer each time, the third is the word to go, 0.27 s before the jaw
// shuts; then it hangs, silent
fn gape(gpa: Gpa) !Samples {
    var parts: [3]matter.Part = undefined;
    for (&parts, [_]f32{ 0, 0.12, 0.2 }, 0..) |*part, at, k| {
        const big = @as(f32, @floatFromInt(k)) / 2;
        const drum = try knock(gpa, 0.6 + 0.4 * big, k);
        part.* = .{ try signal.pitched(gpa, drum, 2 * big), at, 0.55 + 0.2 * big };
    }
    return matter.sum(gpa, &parts);
}

// two halves of a hollow box full of needles, on the tick they meet
fn snap(gpa: Gpa, seed: usize, again: f32) !Samples {
    const box = try matter.struck(gpa, 0.3, &.{
        .{ 187, 0.8, 0.13 }, .{ 441, 1, 0.09 }, .{ 793, 0.9, 0.05 }, .{ 1660, 0.6, 0.02 },
    }, 0.0007);
    const thins: Curve = &.{ .{ 0, 420 }, .{ 0.12, 90 } };
    const needles = try matter.pieces(gpa, seed, 0.12, thins, 1500, 3200, 0.009, &.{
        .{ 0, 1 }, .{ 0.12, 0.2 },
    });
    const once: matter.Part = .{ box, 0, 1 };
    const teeth: matter.Part = .{ needles, 0.001, 0.45 };
    if (again == 0) return matter.sum(gpa, &.{ once, teeth });
    return matter.sum(gpa, &.{ once, teeth, .{ box, 0.055, again } });
}

// needles go in one after another
fn bitten(gpa: Gpa) !Samples {
    const goes_in = try matter.pieces(gpa, 33, 0.08, &.{.{ 0, 190 }}, 420, 1300, 0.012, &.{
        .{ 0, 1 }, .{ 0.08, 0.5 },
    });
    const flesh = try matter.struck(gpa, 0.1, &.{
        .{ 203, 1, 0.05 }, .{ 476, 0.8, 0.025 },
    }, 0.004);
    const all = try matter.sum(gpa, &.{ .{ flesh, 0, 0.8 }, .{ goes_in, 0, 0.6 } });
    return signal.scaled(all, 0.44);
}

fn miss(gpa: Gpa) !Samples {
    const turf = try matter.weight(gpa, 130, 55, 0.22);
    const thins: Curve = &.{ .{ 0, 90 }, .{ 0.25, 14 } };
    const earth = try matter.pieces(gpa, 243, 0.25, thins, 200, 800, 0.02, &.{
        .{ 0, 1 }, .{ 0.25, 0.2 },
    });
    const all = try matter.sum(gpa, &.{ .{ turf, 0, 0.8 }, .{ earth, 0, 0.4 } });
    return signal.scaled(all, 0.5);
}

// now it hurts: 1 the drum still answers full, 2 it is dented and answers late, 3 it only flaps
fn shove(gpa: Gpa, seed: usize, stage: usize) !Samples {
    const nth = @as(f32, @floatFromInt(stage - 1));
    const flesh = try matter.struck(gpa, 0.13, &.{
        .{ 152 + 34 * nth, 0.8, 0.07 },   .{ 368 + 90 * nth, 1, 0.04 },
        .{ 920 + 260 * nth, 0.8, 0.018 },
    }, 0.0024 - 0.0007 * nth);
    const answer = if (stage == 3)
        try gill(gpa, seed, 0.6)
    else
        try knock(gpa, 0.7 - 0.7 * nth, stage);
    const all = try matter.sum(gpa, &.{
        .{ flesh, 0, 0.9 }, .{ answer, 0.08 + 0.06 * nth, 0.75 },
    });
    return signal.scaled(all, 0.5);
}

fn step(gpa: Gpa, seed: usize, hz: f32) !Samples {
    const fin = try matter.struck(gpa, 0.09, &.{ .{ hz, 1, 0.05 }, .{ 392, 0.6, 0.02 } }, 0.003);
    const flat = try matter.rush(gpa, seed, 0.05, &.{ .{ 0, 900 }, .{ 0.05, 400 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.05, 0 },
    });
    const all = try matter.sum(gpa, &.{ .{ fin, 0, 0.8 }, .{ flat, 0, 0.4 } });
    return signal.scaled(all, 0.3);
}

// gills in dry air: two slaps, a wait, two slaps; then one of the two does not come any more
fn choke(gpa: Gpa, seed: usize, stage: usize) !Samples {
    const beats = [_]f32{ 0.01, 0.075, 0.3, 0.375, 0.62, 0.8, 1.05, 1.13 };
    const worse = 0.15 * @as(f32, @floatFromInt(stage - 1));
    var parts: [beats.len]matter.Part = undefined;
    for (&parts, beats, 0..) |*part, at, k| {
        const dry = @min(0.3 + 0.12 * @as(f32, @floatFromInt(k)) + worse, 1);
        part.* = .{ try gill(gpa, seed + k, dry), at, if (k % 2 == 0) 0.46 else 0.32 };
    }
    return matter.sum(gpa, &parts);
}

// the bladder is creased: the knock breaks in two, the second half slack, and air leaks between
fn crack(gpa: Gpa, seed: usize, stage: usize) !Samples {
    const slack = 0.8 - 0.3 * @as(f32, @floatFromInt(stage - 1));
    const leak = try matter.rush(gpa, seed, 0.2, &.{ .{ 0, 1150 }, .{ 0.2, 700 } }, 1.6, &.{
        .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.2, 0 },
    });
    const crease = try matter.tear(gpa, seed, 0.04, 5, &.{
        .{ 390, 1, 0.03 }, .{ 860, 0.8, 0.016 },
    });
    const all = try matter.sum(gpa, &.{
        .{ try knock(gpa, slack, 1), 0, 0.9 }, .{ crease, 0, 0.5 },
        .{ leak, 0.05, 0.35 },                 .{ try knock(gpa, 0, 2), 0.13, 0.55 },
    });
    return signal.scaled(all, 0.42);
}

// his own jaw's sound, but of leather and brass, and two knocks of fright right after it
fn shut(gpa: Gpa) !Samples {
    const claps = try matter.struck(gpa, 0.2, &.{
        .{ 298, 0.8, 0.08 },   .{ 690, 1, 0.045 },
        .{ 1480, 0.8, 0.022 }, .{ 2650, 0.4, 0.01 },
    }, 0.0005);
    const twice = try matter.sum(gpa, &.{ .{ claps, 0, 0.95 }, .{ claps, 0.06, 0.4 } });
    return matter.sum(gpa, &.{
        .{ twice, 0, 0.72 },                  .{ try knock(gpa, 1, 0), 0.17, 0.5 },
        .{ try knock(gpa, 1, 1), 0.23, 0.5 },
    });
}

// the bladder bursts, that is all of him: the hide splits, then his own knock, run empty
fn death(gpa: Gpa) !Samples {
    const hide = try matter.tear(gpa, 363, 0.03, 9, &.{
        .{ 310, 1, 0.05 }, .{ 740, 1, 0.03 }, .{ 1650, 0.7, 0.014 },
    });
    const skin = try matter.struck(gpa, 0.3, &.{
        .{ 154, 0.9, 0.18 }, .{ 245, 0.9, 0.12 }, .{ 447, 1, 0.07 }, .{ 990, 0.7, 0.03 },
    }, 0.0009);
    const air = try matter.rush(gpa, 363, 0.6, &.{ .{ 0, 1500 }, .{ 0.6, 480 } }, 1.3, &.{
        .{ 0, 1 }, .{ 0.08, 0.5 }, .{ 0.13, 0.9 }, .{ 0.6, 0 },
    });
    const bursts = try matter.sum(gpa, &.{
        .{ skin, 0, 0.95 }, .{ hide, 0, 0.8 }, .{ air, 0.01, 0.55 },
    });
    var parts: [6]matter.Part = undefined;
    parts[0] = .{ bursts, 0, 1 };
    for (parts[1..], [_]f32{ 0.12, 0.19, 0.29, 0.44, 0.64 }, 0..) |*part, at, k| {
        const nth = @as(f32, @floatFromInt(k));
        part.* = .{ try knock(gpa, 0.8 - 0.2 * nth, k), at, 0.5 - 0.08 * nth };
    }
    return matter.sum(gpa, &parts);
}

// the tail beats, then the head: which comes first changes, and a slack knock is shaken out of
// him; `high` 1 the fall, less with each leap
fn flop(gpa: Gpa, seed: usize, leap: usize, high: f32) !Samples {
    const nth = @as(f32, @floatFromInt(leap));
    const tail = try matter.struck(gpa, 0.09, &.{
        .{ 322 + 40 * nth, 1, 0.035 }, .{ 760 + 60 * nth, 0.9, 0.018 }, .{ 1620, 0.5, 0.008 },
    }, 0.0011);
    const head = try matter.struck(gpa, 0.14, &.{ .{ 161, 1, 0.09 }, .{ 338, 0.8, 0.04 } }, 0.005);
    const wet = try matter.rush(gpa, seed, 0.08, &.{ .{ 0, 1400 }, .{ 0.08, 600 } }, 1, &.{
        .{ 0, 1 }, .{ 0.08, 0 },
    });
    const gap = 0.05 + 0.022 * nth;
    const tail_first = leap % 2 == 1;
    const tail_at: f32 = if (tail_first) 0 else gap;
    const all = try matter.sum(gpa, &.{
        .{ tail, tail_at, 0.9 },
        .{ wet, tail_at, 0.4 },
        .{ head, if (tail_first) gap else 0, 0.8 },
        .{ tail, gap + 0.09, if (leap == 3) 0.5 else 0 },
        .{ try knock(gpa, 0, seed), gap + 0.1, 0.6 * @max(high - 0.3, 0) },
    });
    return signal.scaled(all, 0.24 + 0.3 * high);
}

fn spills(gpa: Gpa) !Samples {
    const box = try matter.struck(gpa, 0.12, &.{
        .{ 311, 1, 0.05 }, .{ 575, 0.8, 0.03 }, .{ 1390, 0.5, 0.012 },
    }, 0.001);
    const pours = try matter.rush(gpa, 397, 0.5, &.{ .{ 0, 820 }, .{ 0.5, 380 } }, 1.4, &.{
        .{ 0, 0.2 }, .{ 0.06, 1 }, .{ 0.5, 0 },
    });
    const all = try matter.sum(gpa, &.{
        .{ box, 0, 0.8 }, .{ box, 0.1, 0.4 }, .{ pours, 0.02, 0.5 },
    });
    return signal.scaled(all, 0.3);
}

// the muscle still twitches with the light, on nothing: a dry tick where a knock was
fn twitch(gpa: Gpa, seed: usize) !Samples {
    const muscle = try matter.rush(gpa, seed, 0.03, &.{.{ 0, 700 }}, 1.4, &.{
        .{ 0, 1 }, .{ 0.03, 0 },
    });
    const tick = try matter.struck(gpa, 0.05, &.{ .{ 238, 1, 0.02 }, .{ 530, 0.8, 0.012 } }, 0.002);
    return matter.sum(gpa, &.{ .{ muscle, 0, 0.7 }, .{ tick, 0, 0.7 } });
}

fn flick(gpa: Gpa, seed: usize, first: f32, second: f32) !Samples {
    return matter.sum(gpa, &.{
        .{ try twitch(gpa, seed), 0, first }, .{ try twitch(gpa, seed + 1), 0.06, second },
    });
}

// both gills fall shut
fn dark(gpa: Gpa) !Samples {
    return matter.sum(gpa, &.{
        .{ try gill(gpa, 3, 0.2), 0, 0.26 }, .{ try gill(gpa, 4, 0), 0.12, 0.16 },
    });
}
