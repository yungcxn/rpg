//! the gargoyle's sounds as code, the spout: a stone throat full of rain; empty statues are dry

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Gorge = @import("engine:audio/made/Gorge.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;
const Mode = matter.Mode;

// a drop far down in him, each time his eyes open: that is the statue he is in
pub const gargoyle_drips = Deed.made(drips, 0.21, 0.34, .{ .seed = 5 });
pub const gargoyle_drips_b = Deed.made(drips, 0.21, 0.34, .{ .seed = 9 });
pub const gargoyle_rings = Deed.made(rings, 0.42, 0.47, .{ .seed = 31 });
pub const gargoyle_rings_b = Deed.made(rings, 0.42, 0.47, .{ .seed = 32 });
// as long as he trembles in there
pub const gargoyle_wakes = Deed.made(wakes, 0.33, 0.47, .{ .seed = 21, .lasts = 0.33 });
pub const gargoyle_wakes_b = Deed.made(wakes, 0.33, 0.47, .{ .seed = 151, .lasts = 0.33 });
pub const gargoyle_bursts = Deed.made(bursts, 0.36, 0.47, .{ .seed = 470 });
pub const gargoyle_bursts_b = Deed.made(bursts, 0.36, 0.47, .{ .seed = 463 });
// _1 to _3: his level, each raises his claw quicker; over a roll before it falls
pub const gargoyle_raises_1 = Deed.made(raises, 0.17667, 0.47, .{ .seed = 41, .lasts = 0.16667 });
pub const gargoyle_raises_1_b = Deed.made(raises, 0.17667, 0.47, .{
    .seed = 96,
    .lasts = 0.16667,
});
pub const gargoyle_raises_2 = Deed.made(raises, 0.14333, 0.47, .{ .seed = 169, .lasts = 0.13333 });
pub const gargoyle_raises_2_b = Deed.made(raises, 0.14333, 0.47, .{
    .seed = 194,
    .lasts = 0.13333,
});
pub const gargoyle_raises_3 = Deed.made(raises, 0.11, 0.47, .{ .seed = 254, .lasts = 0.1 });
pub const gargoyle_raises_3_b = Deed.made(raises, 0.11, 0.47, .{ .seed = 272, .lasts = 0.1 });
pub const gargoyle_rakes = Deed.made(rakes, 0.2, 0.6, .{ .seed = 53 });
pub const gargoyle_rakes_b = Deed.made(rakes, 0.2, 0.6, .{ .seed = 108 });
pub const gargoyle_drenches = Deed.made(drenches, 0.17, 0.64, .{ .seed = 181 });
pub const gargoyle_sinks = Deed.made(sinks, 0.3, 0.26, .{ .seed = 56 });
pub const gargoyle_sinks_b = Deed.made(sinks, 0.3, 0.26, .{ .seed = 111 });
pub const gargoyle_step_1 = Deed.made(step, 0.16, 0.26, .{ .seed = 77 });
pub const gargoyle_step_2 = Deed.made(step, 0.16, 0.26, .{ .seed = 84 });
pub const gargoyle_sets = Deed.made(sets, 0.55, 0.51, .{ .seed = 139 });
pub const gargoyle_sets_b = Deed.made(sets, 0.55, 0.51, .{ .seed = 140 });
// an empty statue, _1 to _3 which of them it is: each a bigger hollow
pub const gargoyle_breaks_1 = Deed.made(breaks, 0.52, 0.5, .{ .seed = 33, .gone = 1 });
pub const gargoyle_breaks_2 = Deed.made(breaks, 0.6, 0.5, .{ .seed = 163, .gone = 2 });
pub const gargoyle_breaks_3 = Deed.made(breaks, 0.68, 0.5, .{ .seed = 236, .gone = 3 });
// undone, _1 to _3: each time less to gargle with
pub const gargoyle_tries_1 = Deed.made(tries, 0.56, 0.47, .{ .seed = 463, .gone = 1 });
pub const gargoyle_tries_2 = Deed.made(tries, 0.49, 0.47, .{ .seed = 442, .gone = 2 });
pub const gargoyle_tries_3 = Deed.made(tries, 0.46667, 0.47, .{ .seed = 331, .gone = 3 });
pub const gargoyle_death = Deed.made(death, 0.55, 0.85, .{ .seed = 328 });
pub const gargoyle_goes = Deed.made(goes, 0.99, 0.38, .{ .seed = 341 });

const stone = [_]Mode{ .{ 142, 1, 0.05 }, .{ 367, 0.8, 0.03 }, .{ 820, 0.45, 0.014 } };
const crust = [_]Mode{ .{ 198, 1, 0.08 }, .{ 455, 0.9, 0.06 }, .{ 1010, 0.5, 0.03 } };

// water in a narrow place: each air that comes through it closes with a rising note of its own
fn water(
    gpa: Gpa,
    seed: u32,
    long: f32,
    each_second: Curve,
    low: f32,
    high: f32,
    vol: Curve,
) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 39916801 +% 29);
    var now: f32 = 0.002;
    while (now < long - 0.012) {
        const size = signal.chance(&rng);
        const hz = low * std.math.pow(f32, high / low, size * size);
        const lasts = 0.012 + 9 / hz;
        const loud = Throat.at(vol, now) * (0.35 + 0.65 * signal.chance(&rng));
        const rises = 0.25 + 0.7 * signal.chance(&rng);
        var phase: f32 = 0;
        const start = signal.samples_in(now);
        for (out[start..@min(start + signal.samples_in(lasts), out.len)], 0..) |*sample, i| {
            const local = signal.seconds_at(i);
            const swells = @min(local / 0.0018, 1);
            const note = signal.sine(signal.turn(&phase, hz * (1 + rises * local / lasts)));
            sample.* += note * swells * signal.decay(local, lasts) * loud;
        }
        now += (0.3 + 1.4 * signal.chance(&rng)) / Throat.at(each_second, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.012);
    return out;
}

fn gush(gpa: Gpa, seed: u32, long: f32, hz: Curve, vol: Curve) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, seed, long, hz, 0.8, vol), 0, 0.7 },
        .{ try water(gpa, seed + 1, long, &.{
            .{ 0, 190 }, .{ long, 60 },
        }, 380, 1500, vol), 0, 0.6 },
    });
}

// the throat itself, a stone pipe half a metre long
fn gargle(gpa: Gpa, seed: u32, long: f32, hz: Curve, vol: Curve, wet: f32) !Samples {
    return (Gorge{
        .seconds = long,
        .length = 0.46,
        .seed = seed,
        .hz = hz,
        .vol = vol,
        .lungs = &.{.{ 0, 1.5 }},
        .even = &.{.{ 0, 0.5 }},
        .open = &.{ .{ 0, 0.35 }, .{ long, 0.7 } },
        .breath = &.{.{ 0, 0.18 }},
        .slap_hz = &.{ .{ 0, 24 }, .{ long, 38 } },
        .slap = &.{.{ 0, 0.55 }},
        .wet = &.{.{ 0, wet }},
        .wild = &.{.{ 0, 0.12 }},
        .bright = 2400,
    }).render(gpa);
}

// one drop, far down in him
fn drips(gpa: Gpa, take: Deed) !Samples {
    const drop = try water(gpa, take.seed, 0.07, &.{.{ 0, 20 }}, 720, 760, &.{.{ 0, 1 }});
    return matter.hollow(gpa, drop, 0.5, 0.45, 0.14);
}

fn rings(gpa: Gpa, take: Deed) !Samples {
    const slosh = try water(gpa, take.seed, 0.3, &.{ .{ 0, 70 }, .{ 0.3, 14 } }, 240, 620, &.{
        .{ 0, 1 }, .{ 0.3, 0.2 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.16, &stone, 0.0009), 0, 1 },
        .{ try matter.hollow(gpa, slosh, 0.5, 0.35, 0.08), 0.04, 0.5 },
    });
}

// it rises in him
fn wakes(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    return matter.sum(gpa, &.{
        .{ try water(gpa, take.seed, long, &.{ .{ 0, 34 }, .{ long, 150 } }, 260, 900, &.{
            .{ 0, 0.4 }, .{ long, 1 },
        }), 0, 0.9 },
        .{ try matter.grind(gpa, take.seed + 1, long, &.{
            .{ 0, 40 }, .{ long, 90 },
        }, 1, &stone, &.{
            .{ 0, 0.4 }, .{ long, 1 },
        }), 0, 0.5 },
    });
}

fn bursts(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.14, &stone, 0.0008), 0, 0.9 },
        .{ try gush(gpa, take.seed, 0.3, &.{
            .{ 0, 1500 }, .{ 0.3, 500 },
        }, &.{ .{ 0, 1 }, .{ 0.3, 0 } }), 0, 0.8 },
        .{ try gargle(gpa, take.seed, 0.34, &.{ .{ 0, 150 }, .{ 0.34, 96 } }, &.{
            .{ 0, 0.4 }, .{ 0.06, 1 }, .{ 0.34, 0 },
        }, 0.5), 0.02, 0.8 },
    });
}

// sucked up the pipe to the lips, and held there
fn raises(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, take.seed, long + 0.01, &.{ .{ 0, 420 }, .{ long, 1500 } }, 2.4, &.{
            .{ 0, 0.4 }, .{ long, 1 }, .{ long + 0.01, 0 },
        }), 0, 0.8 },
        .{ try water(gpa, take.seed + 1, long + 0.01, &.{
            .{ 0, 60 }, .{ long, 170 },
        }, 330, 1300, &.{
            .{ 0, 0.5 }, .{ long, 1 },
        }), 0, 0.6 },
    });
}

fn rakes(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try gush(gpa, take.seed, 0.2, &.{
            .{ 0, 2100 }, .{ 0.2, 700 },
        }, &.{ .{ 0, 1 }, .{ 0.2, 0 } }), 0, 0.8 },
        .{ try matter.struck(gpa, 0.12, &stone, 0.0012), 0.035, 0.9 },
        .{ try matter.weight(gpa, 140, 76, 0.12), 0.035, 0.3 },
        .{ try matter.grind(gpa, take.seed + 2, 0.12, &.{
            .{ 0, 260 }, .{ 0.12, 90 },
        }, 0.8, &stone, &.{
            .{ 0, 1 }, .{ 0.12, 0 },
        }), 0.05, 0.4 },
    });
}

fn drenches(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.weight(gpa, 165, 74, 0.13), 0, 0.55 },
        .{ try matter.struck(gpa, 0.1, &stone, 0.002), 0, 0.6 },
        .{ try gush(gpa, take.seed, 0.16, &.{ .{ 0, 1300 }, .{ 0.16, 500 } }, &.{
            .{ 0, 1 }, .{ 0.16, 0 },
        }), 0.01, 0.6 },
    });
}

// what is left runs back down
fn sinks(gpa: Gpa, take: Deed) !Samples {
    return water(gpa, take.seed, 0.3, &.{ .{ 0, 90 }, .{ 0.3, 16 } }, 240, 640, &.{
        .{ 0, 1 }, .{ 0.3, 0.3 },
    });
}

fn step(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.07, &stone, 0.003), 0, 0.8 },
        .{ try water(gpa, take.seed, 0.13, &.{.{ 0, 46 }}, 250, 560, &.{
            .{ 0, 1 }, .{ 0.13, 0.2 },
        }), 0.03, 0.5 },
    });
}

// swallowed, stopped with a stone, and a drop
fn sets(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try water(gpa, take.seed, 0.1, &.{ .{ 0, 170 }, .{ 0.1, 60 } }, 240, 900, &.{
            .{ 0, 1 }, .{ 0.1, 0.5 },
        }), 0, 0.6 },
        .{ try matter.struck(gpa, 0.12, &stone, 0.002), 0.1, 1 },
        .{ try matter.weight(gpa, 130, 92, 0.08), 0.1, 0.3 },
        .{ try drips(gpa, .{ .seed = take.seed + 3 }), 0.34, 0.45 },
    });
}

// no water in it: a crust round nothing
fn breaks(gpa: Gpa, take: Deed) !Samples {
    const n: f32 = @floatFromInt(take.gone);
    const shell = try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.2, &crust, 0.0008), 0, 1 },
        .{ try matter.tear(gpa, take.seed, 0.07, 6, &crust), 0, 0.6 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.hollow(gpa, shell, 0.5 + 0.12 * n, 0.5, 0.16), 0, 1 },
        .{ try matter.pieces(gpa, take.seed + 1, 0.4 + 0.08 * n, &.{
            .{ 0, 60 + 14 * n }, .{ 0.4, 6 },
        }, 300, 1700, 0.02, &.{
            .{ 0, 1 }, .{ 0.4, 0.3 },
        }), 0.04, 0.6 },
    });
}

// he gargles and there is less and less to gargle with
fn tries(gpa: Gpa, take: Deed) !Samples {
    const less = 1 / @as(f32, @floatFromInt(take.gone));
    const long = 0.2 + 0.14 * less;
    return matter.sum(gpa, &.{
        .{ try gargle(gpa, take.seed, long, &.{ .{ 0, 118 }, .{ long, 82 } }, &.{
            .{ 0, 0 }, .{ 0.05, 1 }, .{ long, 0 },
        }, 0.45 * less), 0, 0.9 },
        .{ try water(gpa, take.seed + 1, long, &.{.{ 0, 120 * less * less + 8 }}, 300, 1000, &.{
            .{ 0, 1 }, .{ long, 0.3 },
        }), 0, 0.7 * less },
        .{ try matter.pieces(gpa, take.seed + 2, 0.24, &.{
            .{ 0, 40 }, .{ 0.24, 140 },
        }, 700, 2200, 0.009, &.{.{ 0, 1 }}), long - 0.02, 0.5 },
    });
}

// burst, and all of it runs out
fn death(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.24, &crust, 0.0006), 0, 1.1 },
        .{ try matter.weight(gpa, 175, 64, 0.2), 0, 0.5 },
        .{ try gargle(gpa, take.seed, 0.44, &.{ .{ 0, 168 }, .{ 0.44, 70 } }, &.{
            .{ 0, 1 }, .{ 0.2, 0.7 }, .{ 0.44, 0 },
        }, 0.8), 0.01, 0.8 },
        .{ try gush(gpa, take.seed + 1, 0.55, &.{ .{ 0, 1700 }, .{ 0.55, 420 } }, &.{
            .{ 0, 1 }, .{ 0.55, 0.1 },
        }), 0, 0.7 },
    });
}

fn goes(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try water(gpa, take.seed, 0.6, &.{ .{ 0, 60 }, .{ 0.6, 5 } }, 380, 900, &.{
            .{ 0, 1 }, .{ 0.6, 0.5 },
        }), 0, 0.6 },
        .{ try matter.rush(gpa, take.seed + 1, 0.9, &.{ .{ 0, 700 }, .{ 0.9, 1300 } }, 0.8, &.{
            .{ 0, 0 }, .{ 0.4, 1 }, .{ 0.9, 0 },
        }), 0, 0.5 },
        .{ try drips(gpa, .{ .seed = take.seed + 9 }), 0.78, 0.4 },
    });
}
