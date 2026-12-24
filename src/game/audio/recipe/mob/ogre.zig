//! the ogre's sounds as code, the bull: one huge pair of lungs, every deed a breath, then the club

const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Gpa = @import("std").mem.Allocator;

const Made = layered.Made;
const Samples = signal.Samples;

pub const ogre_step_left: Made = .of(0.24, step, .{ .left, 6 });
pub const ogre_step_right: Made = .of(0.24, step, .{ .right, 12 });
pub const ogre_step_left_b: Made = .of(0.24, step, .{ .left, 59 });
pub const ogre_step_right_b: Made = .of(0.24, step, .{ .right, 73 });
pub const ogre_notice: Made = .of(0.92, notice, .{});
pub const ogre_grab: Made = .of(0.54, grab, .{});
pub const ogre_throw: Made = .of(0.34, throw, .{});
pub const ogre_stump: Made = .of(0.65, stump_lands, .{});
pub const ogre_breath: Made = .of(0.75, through_nose, .{66});
pub const ogre_breath_b: Made = .of(0.75, through_nose, .{156});
pub const ogre_belly: Made = .of(0.4, belly, .{ 82, 0 });
pub const ogre_belly_b: Made = .of(0.4, belly, .{ 94, 1 });
pub const ogre_raise: Made = .of(0.43333, raise, .{103});
pub const ogre_raise_b: Made = .of(0.43333, raise, .{174});
pub const ogre_blow_1: Made = .of(0.67, blow, .{1});
pub const ogre_blow_2: Made = .of(0.67, blow, .{2});
pub const ogre_blow_3: Made = .of(1.66, blow, .{3});
pub const ogre_blow_4: Made = .of(1.7, blow, .{4});
pub const ogre_tear_1: Made = .of(0.55, tear, .{ 1, 0.55 });
pub const ogre_tear_2: Made = .of(0.36, tear, .{ 2, 0.36 });
pub const ogre_tear_3: Made = .of(0.36, tear, .{ 3, 0.36 });
pub const ogre_rest: Made = .of(0.6, rest, .{139});
pub const ogre_rest_b: Made = .of(0.6, rest, .{209});
pub const ogre_sinks: Made = .of(0.95, sinks, .{});
pub const ogre_stuck: Made = .of(0.55, stuck, .{0});
pub const ogre_stuck_b: Made = .of(0.55, stuck, .{4});
pub const ogre_death: Made = .of(1.0, death, .{});
pub const ogre_under: Made = .of(0.46667, under, .{});
pub const ogre_closed: Made = .of(0.85, closed, .{});

const turf_low = [_]matter.Mode{ .{ 62, 1, 0.22 }, .{ 97, 0.7, 0.16 }, .{ 171, 0.4, 0.09 } };
const green_wood = [_]matter.Mode{
    .{ 210, 1, 0.09 },    .{ 540, 0.7, 0.06 },   .{ 905, 0.5, 0.04 },
    .{ 1460, 0.4, 0.03 }, .{ 2350, 0.25, 0.02 },
};
// metres of his throat
const bulk: f32 = 0.56;

const Foot = enum { left, right };

fn step(gpa: Gpa, foot: Foot, seed: usize) !Samples {
    const down = switch (foot) {
        .left => try matter.weight(gpa, 96, 47, 0.24),
        .right => try matter.weight(gpa, 88, 43, 0.24),
    };
    signal.ends(down, 0.006, 0);
    const grass = try matter.rush(gpa, seed, 0.16, &.{ .{ 0, 900 }, .{ 0.16, 320 } }, 0.9, &.{
        .{ 0, 0.1 }, .{ 0.02, 1 }, .{ 0.05, 0.5 }, .{ 0.16, 0 },
    });
    const all = try matter.sum(gpa, &.{ .{ down, 0, 0.75 }, .{ grass, 0.004, 0.4 } });
    return signal.scaled(all, 0.27);
}

fn notice(gpa: Gpa) !Samples {
    const blown: Throat = .{
        .seconds = 0.28,
        .length = bulk,
        .hz = &.{.{ 0, 55 }},
        .vol = &.{ .{ 0, 0 }, .{ 0.025, 1 }, .{ 0.12, 0.5 }, .{ 0.28, 0 } },
        .press = &.{.{ 0, 0.1 }},
        .open = &.{.{ 0, 0.1 }},
        .breath = &.{.{ 0, 2.4 }},
        .flutter_hz = &.{ .{ 0, 34 }, .{ 0.28, 19 } },
        .flutter = &.{.{ 0, 0.8 }},
    };
    const grumble: Throat = .{
        .seconds = 0.62,
        .length = bulk,
        .seed = 4,
        .hz = &.{ .{ 0, 58 }, .{ 0.2, 74 }, .{ 0.62, 52 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.09, 1 }, .{ 0.4, 0.8 }, .{ 0.62, 0 } },
        .press = &.{.{ 0, 0.7 }},
        .open = &.{ .{ 0, 0.04 }, .{ 0.25, 0.2 }, .{ 0.62, 0.05 } },
        .sub = &.{.{ 0, 0.5 }},
        .wild = &.{.{ 0, 0.2 }},
        .breath = &.{.{ 0, 0.3 }},
        .chest = 0.6,
    };
    const all = try matter.sum(gpa, &.{
        .{ try blown.render(gpa), 0, 0.8 }, .{ try grumble.render(gpa), 0.3, 0.8 },
    });
    return signal.scaled(all, 0.5);
}

fn through_nose(gpa: Gpa, seed: u32) !Samples {
    const air: Throat = .{
        .seconds = 0.75,
        .length = bulk,
        .seed = seed,
        .hz = &.{.{ 0, 42 }},
        .vol = &.{ .{ 0, 0 }, .{ 0.2, 0.6 }, .{ 0.34, 0.05 }, .{ 0.42, 1 }, .{ 0.75, 0 } },
        .press = &.{.{ 0, 0.05 }},
        .open = &.{ .{ 0, 0.05 }, .{ 0.36, 0.05 }, .{ 0.5, 0.25 } },
        .hump = &.{ .{ 0, 0.75 }, .{ 0.38, 0.75 }, .{ 0.45, 0.35 } },
        .breath = &.{.{ 0, 3 }},
        .wild = &.{.{ 0, 0.4 }},
    };
    return signal.scaled(try air.render(gpa), 0.25);
}

fn rest(gpa: Gpa, seed: u32) !Samples {
    const air: Throat = .{
        .seconds = 0.6,
        .length = bulk,
        .seed = seed,
        .hz = &.{ .{ 0, 66 }, .{ 0.6, 40 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.25, 0.55 }, .{ 0.6, 0 } },
        .press = &.{ .{ 0, 0.4 }, .{ 0.3, 0 } },
        .open = &.{ .{ 0, 0.45 }, .{ 0.6, 0.15 } },
        .sub = &.{.{ 0, 0.6 }},
        .wild = &.{.{ 0, 0.5 }},
        .breath = &.{ .{ 0, 1 }, .{ 0.3, 3 } },
    };
    return signal.scaled(try air.render(gpa), 0.34);
}

// the breath he held comes out: `torn` 0 a hard huff, 1 all he has
fn roar(gpa: Gpa, seconds: f32, seed: u32, torn: f32) !Samples {
    const voice: Throat = .{
        .seconds = seconds,
        .length = bulk,
        .seed = seed,
        .hz = if (seed % 2 == 0)
            &.{ .{ 0, 52 }, .{ 0.06, 82 }, .{ 0.2, 70 }, .{ 0.8, 44 } }
        else
            &.{ .{ 0, 60 }, .{ 0.05, 74 }, .{ 0.25, 76 }, .{ 0.8, 40 } },
        .vol = if (seconds > 0.5) &.{
            .{ 0, 0 },      .{ 0.02, 0.8 }, .{ 0.08, 1 },
            .{ 0.16, 0.5 }, .{ 0.4, 0.45 }, .{ 0.9, 0 },
        } else &.{
            .{ 0, 0 }, .{ 0.015, 0.8 }, .{ 0.07, 1 }, .{ 0.13, 0.35 }, .{ seconds, 0 },
        },
        .press = &.{ .{ 0, 1 }, .{ 0.5, 0.7 } },
        .open = &.{ .{ 0, 0.1 }, .{ 0.07, 0.3 + 0.7 * torn }, .{ 0.25, 0.5 }, .{ 0.6, 0.15 } },
        .hump = &.{ .{ 0, 0.55 }, .{ 0.1, 0.32 } },
        .tight = &.{.{ 0, 0.55 }},
        .sub = &.{.{ 0, 0.35 }},
        .wild = &.{ .{ 0, 0.45 }, .{ 0.12, 0.6 + 0.4 * torn } },
        .flutter_hz = &.{ .{ 0, 38 }, .{ 0.4, 24 } },
        .flutter = &.{.{ 0, 0.4 + 0.25 * torn }},
        .breath = &.{.{ 0, 0.7 }},
        .chest = 0.4,
        .drive = 1.6 + 1.6 * torn,
        .bright = 1400 + 1800 * torn,
    };
    return voice.render(gpa);
}

// he bends for it with a full chest: an open breath that sinks, and the roots over it
fn grab(gpa: Gpa) !Samples {
    const roots = try matter.tear(gpa, 3, 0.42, 34, &green_wood);
    const lets: Throat = .{
        .seconds = 0.46,
        .length = bulk * 0.8,
        .seed = 2,
        .hz = &.{ .{ 0, 84 }, .{ 0.46, 71 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.04, 1 }, .{ 0.2, 0.7 }, .{ 0.46, 0 } },
        .press = &.{.{ 0, 0.6 }},
        .open = &.{ .{ 0, 0.3 }, .{ 0.12, 0.62 }, .{ 0.46, 0.35 } },
        .hump = &.{.{ 0, 0.3 }},
        .tight = &.{.{ 0, 0.6 }},
        .wild = &.{.{ 0, 0.5 }},
        .breath = &.{.{ 0, 1.6 }},
        .chest = 0.12,
        .bright = 1700,
    };
    return matter.sum(gpa, &.{
        .{ roots, 0, 0.5 }, .{ try lets.render(gpa), 0.05, 0.34 },
    });
}

// it turns over twice on its way and comes closer: each turn a push of air
fn throw(gpa: Gpa) !Samples {
    const flight = 0.28;
    const air = try matter.rush(gpa, 5, flight, &.{ .{ 0, 260 }, .{ flight, 620 } }, 1.4, &.{
        .{ 0, 0 }, .{ 0.07, 0.6 }, .{ 0.13, 0.1 }, .{ 0.22, 1 }, .{ flight, 0.05 },
    });
    return matter.sum(gpa, &.{
        .{ try roar(gpa, 0.34, 7, 0.3), 0, 0.6 }, .{ air, 0, 0.4 },
    });
}

fn stump_lands(gpa: Gpa) !Samples {
    const burst = try matter.tear(gpa, 8, 0.03, 9, &green_wood);
    const down = try matter.weight(gpa, 150, 58, 0.3);
    const thins: Throat.Curve = &.{ .{ 0, 70 }, .{ 0.5, 6 } };
    const splinters = try matter.pieces(gpa, 9, 0.6, thins, 420, 1900, 0.03, &.{
        .{ 0, 1 }, .{ 0.6, 0.15 },
    });
    const all = try matter.sum(gpa, &.{
        .{ burst, 0, 0.9 }, .{ down, 0.003, 0.7 }, .{ splinters, 0.05, 0.35 },
    });
    return signal.scaled(all, 0.7);
}

// the fat gives, comes back, and once more, slower: three soft knocks, then he huffs at it
fn belly(gpa: Gpa, seed: u32, take: usize) !Samples {
    const fat = [_]matter.Mode{ .{ 88, 1, 0.12 }, .{ 143, 0.5, 0.07 }, .{ 236, 0.25, 0.04 } };
    const slap = try matter.rush(gpa, seed, 0.09, &.{ .{ 0, 1500 }, .{ 0.09, 350 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.03, 0.35 }, .{ 0.09, 0 },
    });
    const knock = try matter.struck(gpa, 0.2, &fat, 0.012);
    const huff: Throat = .{
        .seconds = 0.3,
        .length = bulk,
        .seed = seed,
        .hz = if (take == 0) &.{ .{ 0, 64 }, .{ 0.3, 78 } } else &.{ .{ 0, 82 }, .{ 0.3, 60 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.14, 0.7 }, .{ 0.3, 0 } },
        .press = &.{.{ 0, 0.75 }},
        .open = &.{ .{ 0, 0.03 }, .{ 0.1, 0.22 }, .{ 0.3, 0.04 } },
        .sub = &.{.{ 0, 0.7 }},
        .wild = &.{.{ 0, 0.25 }},
        .breath = &.{.{ 0, 0.8 }},
        .chest = 0.7,
    };
    const all = try matter.sum(gpa, &.{
        .{ slap, 0, 0.5 },     .{ knock, 0, 0.8 },                  .{ knock, 0.085, 0.4 },
        .{ knock, 0.19, 0.2 }, .{ try huff.render(gpa), 0.1, 0.6 },
    });
    return signal.scaled(all, 0.5);
}

// four gulps of air, each bigger and closer to the last; the fourth is the word to go, 0.27 s
// before the club; then he holds it, and there is nothing until it is down
fn raise(gpa: Gpa, seed: u32) !Samples {
    const last = 0.33333;
    var gulps: [4]matter.Part = undefined;
    for (&gulps, [_]f32{ 0, 0.46, 0.78, 1 }, 0..) |*gulp, place, k| {
        const big = @as(f32, @floatFromInt(k)) / 3;
        const long = 0.13 - 0.03 * big;
        const air: Throat = .{
            .seconds = long,
            .length = bulk * (1 - 0.2 * big),
            .seed = seed + @as(u32, @intCast(k)),
            .hz = &.{.{ 0, 46 + 14 * big }},
            .vol = &.{ .{ 0, 0 }, .{ 0.012, 0.8 }, .{ long * 0.7, 1 }, .{ long, 0 } },
            .press = &.{.{ 0, 0.2 }},
            .open = &.{ .{ 0, 0.15 }, .{ long, 0.3 + 0.35 * big } },
            .hump = &.{ .{ 0, 0.8 }, .{ long, 0.45 } },
            .tight = &.{.{ 0, 0.75 }},
            .wild = &.{.{ 0, 0.7 }},
            .breath = &.{.{ 0, 3.2 }},
            .chest = 0.15,
        };
        gulp.* = .{ try air.render(gpa), place * last, (0.36 + 0.3 * big) };
    }
    return matter.sum(gpa, &gulps);
}

// the ground has the first word, then his breath goes out over it
fn blow(gpa: Gpa, stage: usize) !Samples {
    const k = stage - 1;
    const torn = ([_]f32{ 0, 0.35, 0.65, 1 })[k];
    const long = ([_]f32{ 0.24, 0.34, 0.46, 0.95 })[k];
    const late = ([_]f32{ 0.07, 0.07, 0.08, 0.14 })[k];
    const voice = try roar(gpa, long, @intCast(stage), torn);
    return matter.sum(gpa, &.{
        .{ try ground(gpa, stage), 0, if (stage == 4) 1 else 0.68 },
        .{ voice, late, (0.26 + 0.26 * torn) },
    });
}

// 1 whole turf, 2 its roots go, 3 there is a hollow under it, 4 the hollow falls in
fn ground(gpa: Gpa, stage: usize) !Samples {
    const heavy = stage >= 3;
    const sinks_for = ([_]f32{ 0.24, 0.42, 0.62, 0.62 })[stage - 1];
    const down = try matter.weight(gpa, 165, if (heavy) 40 else 50, sinks_for);
    const turf = try matter.struck(gpa, 0.3, &turf_low, 0.006);
    const dulls: Throat.Curve = &.{ .{ 0, 2300 }, .{ 0.07, 700 }, .{ 0.26, 240 } };
    const earth = try matter.rush(gpa, stage, 0.26, dulls, 0.7, &.{
        .{ 0, 1 }, .{ 0.04, 0.6 }, .{ 0.26, 0 },
    });
    const club = try matter.tear(gpa, stage + 20, 0.012, 4, &green_wood);
    const thins: Throat.Curve = &.{ .{ 0, 60 }, .{ 0.5, 8 } };
    const clods = try matter.pieces(gpa, stage, 0.55, thins, 140, 620, 0.025, &.{
        .{ 0, 0.4 }, .{ 0.1, 1 }, .{ 0.55, 0.2 },
    });
    const base = try matter.sum(gpa, &.{
        .{ down, 0, 0.9 },  .{ turf, 0, 0.6 },      .{ earth, 0, 0.55 },
        .{ club, 0, 0.45 }, .{ clods, 0.12, 0.22 },
    });
    if (stage == 1) return base;
    const roots = try matter.tear(gpa, 40 + stage, 0.16, 12, &.{
        .{ 330, 1, 0.05 }, .{ 760, 0.7, 0.03 }, .{ 1700, 0.4, 0.015 },
    });
    if (stage == 2) return matter.sum(gpa, &.{ .{ base, 0, 0.7 }, .{ roots, 0.05, 0.9 } });
    const answer = try matter.hollow(gpa, base, 0.9, 0.62, 0.5);
    const deep = try stones_fall(gpa, 60 + stage);
    if (stage == 3) return matter.sum(gpa, &.{
        .{ answer, 0, 0.8 }, .{ roots, 0.05, 0.35 }, .{ deep, 0.16, 0.4 },
    });
    const gives = try matter.weight(gpa, 90, 33, 0.7);
    const slide = try matter.rush(gpa, 77, 0.9, &.{ .{ 0, 1300 }, .{ 0.9, 180 } }, 0.7, &.{
        .{ 0, 0 }, .{ 0.08, 1 }, .{ 0.4, 0.5 }, .{ 0.9, 0 },
    });
    return matter.sum(gpa, &.{
        .{ answer, 0, 0.85 },   .{ roots, 0.03, 0.45 }, .{ gives, 0.17, 0.7 },
        .{ slide, 0.14, 0.35 }, .{ deep, 0.2, 0.5 },
    });
}

// into the hollow, further off each
fn stones_fall(gpa: Gpa, seed: usize) !Samples {
    const thins: Throat.Curve = &.{ .{ 0, 5 }, .{ 0.3, 26 }, .{ 1.1, 4 } };
    const stones = try matter.pieces(gpa, seed, 1.1, thins, 190, 1100, 0.05, &.{
        .{ 0, 1 }, .{ 1.1, 0.25 },
    });
    matter.muffle(stones, &.{ .{ 0, 2600 }, .{ 1.1, 500 } });
    return matter.hollow(gpa, stones, 1.1, 0.6, 0.4);
}

// root after root, away from him, each a little further
fn tear(gpa: Gpa, take: usize, long: f32) !Samples {
    const thins: Throat.Curve = &.{ .{ 0, 55 }, .{ long, 30 } };
    const rip = try matter.pieces(gpa, take + 80, long, thins, 260, 1300, 0.022, &.{
        .{ 0, 1 }, .{ long, 0.35 },
    });
    const sinks_to: Throat.Curve = &.{ .{ 0, 420 }, .{ long, 210 } };
    const under_it = try matter.rush(gpa, take + 90, long, sinks_to, 1.1, &.{
        .{ 0, 0.2 }, .{ 0.05, 1 }, .{ long, 0 },
    });
    const all = try matter.sum(gpa, &.{ .{ rip, 0, 0.6 }, .{ under_it, 0, 0.7 } });
    return signal.scaled(all, 0.42);
}

fn sinks(gpa: Gpa) !Samples {
    const startled = try signal.pitched(gpa, try roar(gpa, 0.42, 12, 0.7), -2);
    const gives = try matter.weight(gpa, 84, 36, 0.6);
    const slide = try matter.rush(gpa, 71, 0.8, &.{ .{ 0, 900 }, .{ 0.8, 200 } }, 0.8, &.{
        .{ 0, 0.3 }, .{ 0.12, 1 }, .{ 0.8, 0 },
    });
    const thins: Throat.Curve = &.{ .{ 0, 70 }, .{ 0.9, 10 } };
    const clods = try matter.pieces(gpa, 72, 0.9, thins, 150, 800, 0.03, &.{
        .{ 0, 1 }, .{ 0.9, 0.2 },
    });
    const slump = try matter.sum(gpa, &.{
        .{ gives, 0, 0.8 }, .{ slide, 0, 0.4 }, .{ clods, 0.05, 0.4 },
    });
    return matter.sum(gpa, &.{ .{ slump, 0, 0.6 }, .{ startled, 0.07, 0.45 } });
}

// he pants through the nose, short and quick, and the earth moves with it
fn stuck(gpa: Gpa, take: u32) !Samples {
    const places = [_]f32{ 0, 0.17, 0.31, 0.42 };
    var parts: [2 * places.len]matter.Part = undefined;
    for (places, 0..) |at, k| {
        const out = k % 2 == 0;
        const seed = take + @as(u32, @intCast(k));
        const pant: Throat = .{
            .seconds = 0.12,
            .length = bulk * 0.6,
            .seed = 30 + seed,
            .hz = &.{.{ 0, 44 }},
            .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.05, 0.6 }, .{ 0.12, 0 } },
            .press = &.{.{ 0, 0 }},
            .open = &.{.{ 0, if (out) 0.12 else 0.4 }},
            .hump = &.{.{ 0, if (out) 0.8 else 0.45 }},
            .tight = &.{.{ 0, 0.8 }},
            .breath = &.{.{ 0, 3.5 }},
            .chest = 0,
        };
        const earth = try matter.pieces(gpa, 100 + seed, 0.13, &.{.{ 0, 70 }}, 220, 1000, 0.02, &.{
            .{ 0, 1 }, .{ 0.13, 0.1 },
        });
        parts[2 * k] = .{ try pant.render(gpa), at, 0.4 };
        parts[2 * k + 1] = .{ earth, at, 0.3 };
    }
    return matter.sum(gpa, &parts);
}

// the last breath: loud, it breaks, and the earth closes over it
fn death(gpa: Gpa) !Samples {
    const voice: Throat = .{
        .seconds = 1.0,
        .length = bulk * 1.08,
        .seed = 21,
        .hz = &.{
            .{ 0, 70 },    .{ 0.05, 104 }, .{ 0.25, 86 },
            .{ 0.45, 78 }, .{ 0.47, 58 },  .{ 1.0, 34 },
        },
        .vol = &.{ .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.35, 0.8 }, .{ 0.65, 0.45 }, .{ 1.0, 0 } },
        .press = &.{ .{ 0, 1 }, .{ 1.0, 0.4 } },
        .open = &.{ .{ 0, 0.4 }, .{ 0.06, 1 }, .{ 0.5, 0.6 }, .{ 1.0, 0.1 } },
        .hump = &.{ .{ 0, 0.4 }, .{ 0.3, 0.3 }, .{ 1.2, 0.6 } },
        .tight = &.{.{ 0, 0.55 }},
        .sub = &.{ .{ 0, 0.2 }, .{ 0.3, 0.6 }, .{ 0.9, 1 } },
        .wild = &.{ .{ 0, 0.7 }, .{ 1.0, 1 } },
        .flutter_hz = &.{ .{ 0, 48 }, .{ 0.7, 31 }, .{ 1.0, 14 } },
        .flutter = &.{ .{ 0, 0.4 }, .{ 0.8, 0.75 } },
        .breath = &.{ .{ 0, 0.5 }, .{ 1.0, 1.6 } },
        .chest = 0.6,
        .drive = 3,
        .bright = 3600,
    };
    const out = try voice.render(gpa);
    matter.muffle(out, &.{ .{ 0, 9000 }, .{ 0.35, 5000 }, .{ 1.0, 260 } });
    return signal.scaled(out, 0.62);
}

fn under(gpa: Gpa) !Samples {
    const long = 0.46667;
    const thickens: Throat.Curve = &.{ .{ 0, 30 }, .{ long, 75 } };
    const falls = try matter.pieces(gpa, 120, long, thickens, 130, 800, 0.03, &.{
        .{ 0, 0.3 }, .{ long * 0.85, 1 }, .{ long, 0.3 },
    });
    const slides = try matter.rush(gpa, 121, long, &.{ .{ 0, 300 }, .{ long, 760 } }, 0.8, &.{
        .{ 0, 0.1 }, .{ long * 0.9, 1 }, .{ long, 0.2 },
    });
    const all = try matter.sum(gpa, &.{ .{ falls, 0, 0.6 }, .{ slides, 0, 0.45 } });
    return signal.scaled(all, 0.45);
}

// the ground shuts, and the club still stands in it and swings out
fn closed(gpa: Gpa) !Samples {
    const lid = try matter.weight(gpa, 105, 38, 0.5);
    const earth = try matter.rush(gpa, 130, 0.2, &.{ .{ 0, 800 }, .{ 0.2, 200 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.2, 0 },
    });
    const slows: Throat.Curve = &.{ .{ 0, 46 }, .{ 0.75, 15 } };
    const swings = try matter.grind(gpa, 140, 0.75, slows, 0.35, &green_wood, &.{
        .{ 0, 0.2 },    .{ 0.08, 1 },   .{ 0.18, 0.15 }, .{ 0.28, 0.7 },
        .{ 0.38, 0.1 }, .{ 0.5, 0.35 }, .{ 0.75, 0 },
    });
    return matter.sum(gpa, &.{
        .{ lid, 0, 0.45 }, .{ earth, 0, 0.2 }, .{ swings, 0.1, 0.3 },
    });
}
