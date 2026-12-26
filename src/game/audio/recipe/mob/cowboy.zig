//! the zombie cowboy's sounds as code, the rope: wet hemp that slaps, whirls, creaks and parts

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;
const Part = matter.Part;

pub const cowboy_notice = Deed.made(notice, 0.46, 0.39, .{ .seed = 841 });
// loops: the coil knocks at his knee as long as he rides
pub const cowboy_rides = Deed.made(rides, 2.6, 0.28, .{ .seed = 11 });
pub const cowboy_rides_b = Deed.made(rides, 2.6, 0.28, .{ .seed = 90 });
// _1 to _3: ropes of his you have cut, each leaves you less time
pub const cowboy_flogs_1 = Deed.made(flogs, 0.27, 0.57, .{ .seed = 33, .lasts = 0.17 });
pub const cowboy_flogs_2 = Deed.made(flogs, 0.21, 0.57, .{ .seed = 34, .lasts = 0.11 });
pub const cowboy_flogs_3 = Deed.made(flogs, 0.16, 0.57, .{ .seed = 35, .lasts = 0.06 });
pub const cowboy_passes = Deed.made(passes, 0.957, 0.43, .{ .seed = 48, .lasts = 0.957 });
pub const cowboy_passes_b = Deed.made(passes, 0.957, 0.43, .{ .seed = 842, .lasts = 0.957 });
pub const cowboy_strikes = Deed.made(strikes, 0.21, 0.56, .{ .seed = 843 });
pub const cowboy_skids = Deed.made(skids, 0.62, 0.28, .{ .seed = 77 });
pub const cowboy_skids_b = Deed.made(skids, 0.62, 0.28, .{ .seed = 844 });
// the rounds over his head, quicker and quicker, then a loop of the last ones
pub const cowboy_whirls = Deed.made(whirls, 1.10856, 0.32, .{ .seed = 94 });
pub const cowboy_whirls_on = Deed.made(whirls_on, 0.44119, 0.32, .{ .seed = 100 });
pub const cowboy_throws = Deed.made(throws, 0.23, 0.27, .{ .seed = 119 });
pub const cowboy_throws_b = Deed.made(throws, 0.23, 0.27, .{ .seed = 202 });
pub const cowboy_misses = Deed.made(misses, 0.264, 0.28, .{ .seed = 845 });
pub const cowboy_coils = Deed.made(coils, 0.99, 0.32, .{ .seed = 125, .lasts = 1.0 });
pub const cowboy_tangles = Deed.made(tangles, 0.3, 0.42, .{ .seed = 846 });
pub const cowboy_holds = Deed.made(holds, 0.138, 0.35, .{ .seed = 847 });
// as long as it is taut (entity/mob/cowboy.zig tows): the strands tell what is left of it
pub const cowboy_creaks_1 = Deed.made(creaks, 0.78666, 0.35, .{
    .seed = 138,
    .lasts = 46.0 / 60.0,
});
pub const cowboy_creaks_2 = Deed.made(creaks, 0.68666, 0.35, .{
    .seed = 221,
    .gone = 1,
    .lasts = 40.0 / 60.0,
});
pub const cowboy_creaks_3 = Deed.made(creaks, 0.61634, 0.35, .{
    .seed = 222,
    .gone = 2,
    .lasts = 35.0 / 60.0,
});
pub const cowboy_jerks = Deed.made(jerks, 0.34, 0.63, .{ .seed = 848 });
// the reward: cut
pub const cowboy_parts_1 = Deed.made(parts, 0.5, 0.70, .{ .seed = 154, .gone = 1 });
pub const cowboy_parts_2 = Deed.made(parts, 0.5, 0.70, .{ .seed = 155, .gone = 2 });
pub const cowboy_parts_3 = Deed.made(parts, 0.5, 0.70, .{ .seed = 237, .gone = 3 });
pub const cowboy_flung = Deed.made(flung, 0.31, 0.42, .{ .seed = 237 });
pub const cowboy_falls = Deed.made(falls, 0.31, 0.53, .{ .seed = 244 });
pub const cowboy_calls = Deed.made(calls, 0.235, 0.43, .{ .seed = 247 });
pub const cowboy_comes = Deed.made(passes, 1.3, 0.25, .{ .seed = 256, .lasts = 1.3 });
pub const cowboy_stops = Deed.made(stops, 0.29, 0.27, .{ .seed = 849 });
// a loop: his bike stands there without him
pub const cowboy_waits = Deed.made(waits, 2.4, 0.42, .{ .seed = 268 });
pub const cowboy_hand_1 = Deed.made(hand, 0.15, 0.36, .{ .seed = 274 });
pub const cowboy_hand_2 = Deed.made(hand, 0.15, 0.36, .{ .seed = 284 });
pub const cowboy_hand_3 = Deed.made(hand, 0.15, 0.36, .{ .seed = 334 });
pub const cowboy_catches = Deed.made(catches, 0.42, 0.41, .{ .seed = 306, .lasts = 0.4 });
pub const cowboy_clinks = Deed.made(clinks, 0.12, 0.29, .{ .seed = 850 });
pub const cowboy_death = Deed.made(death, 1.9, 0.70, .{ .seed = 312 });

// a wet end as thick as a wrist against leather
fn slap(gpa: Gpa, seed: u32, hard: f32) !Samples {
    const off = 1 + 0.05 * @as(f32, @floatFromInt((seed * 3) % 5));
    const end = try matter.struck(gpa, 0.1, &.{
        .{ 218 * off, 1, 0.055 },    .{ 487 * off, 1, 0.032 },
        .{ 1060 * off, 0.8, 0.016 }, .{ 2140 * off, 0.4, 0.007 },
    }, 0.0026 - 0.0018 * hard);
    const water = try matter.rush(gpa, seed, 0.05, &.{ .{ 0, 2600 }, .{ 0.05, 900 } }, 0.7, &.{
        .{ 0, 1 }, .{ 0.05, 0 },
    });
    return matter.sum(gpa, &.{ .{ end, 0, 1 }, .{ water, 0, 0.3 + 0.5 * hard } });
}

// strands that rub in the lay of it
fn creak(gpa: Gpa, seed: u32, long: f32, hz: Curve, vol: Curve) !Samples {
    return matter.grind(gpa, seed, long, hz, 0.5, &.{
        .{ 267, 1, 0.045 }, .{ 593, 1, 0.026 }, .{ 1130, 0.7, 0.014 }, .{ 2080, 0.3, 0.007 },
    }, vol);
}

// far under it all what he sits on: dull, even, never the thing you listen to
fn motor(gpa: Gpa, seed: u32, long: f32, vol: Curve) !Samples {
    const out = try matter.grind(gpa, seed, long, &.{.{ 0, 36 }}, 0.25, &.{
        .{ 92, 1, 0.05 }, .{ 187, 1, 0.034 }, .{ 361, 0.7, 0.018 }, .{ 690, 0.3, 0.008 },
    }, vol);
    matter.muffle(out, &.{.{ 0, 700 }});
    signal.level(out, 0.9);
    return out;
}

// he takes it off the horn and draws it between his hands
fn notice(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try slap(gpa, seed, 0.3), 0, 0.6 },
        .{ try creak(gpa, seed + 1, 0.28, &.{ .{ 0, 40 }, .{ 0.28, 118 } }, &.{
            .{ 0, 0.3 }, .{ 0.26, 1 }, .{ 0.28, 0.5 },
        }), 0.08, 0.8 },
        .{ try slap(gpa, seed + 2, 1), 0.36, 1 },
    }), 1.7);
}

// seconds before a loop that fade into its end
const loop_lead = 0.3;

// the coil hangs at his knee and knocks as he rides, tyres in the grass under it
fn rides(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = loop_lead + 2.6;
    const out = try matter.pieces(gpa, seed, long, &.{.{ 0, 250 }}, 500, 1400, 0.004, &.{
        .{ 0, 0.65 },
    });
    matter.muffle(out, &.{.{ 0, 1600 }});
    signal.level(out, 0.3);
    signal.add(out, try motor(gpa, seed, long, &.{.{ 0, 1 }}), 0, 0.5);
    var rng: Rng = .init(seed *% 271 +% 9);
    var from: f32 = 0.06;
    var k: u32 = 0;
    while (from < long - 0.12) : (k += 1) {
        const loud = 0.35 + 0.35 * signal.chance(&rng);
        signal.add(out, try slap(gpa, seed + k, 0.1), from, loud);
        if (k % 3 == 2 and from + 0.3 < long) {
            const rubs = try creak(gpa, seed + k, 0.15, &.{ .{ 0, 40 }, .{ 0.15, 66 } }, &.{
                .{ 0, 0.2 }, .{ 0.09, 1 }, .{ 0.15, 0 },
            });
            signal.add(out, rubs, from + 0.1, 0.45);
        }
        from += 0.19 + 0.2 * signal.chance(&rng);
    }
    return signal.from_rest(signal.looped(out, loop_lead));
}

// on the flank of it, twice: go
fn flogs(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try slap(gpa, take.seed, 0.8), 0, 0.85 },
        .{ try slap(gpa, take.seed + 1, 1), take.lasts, 1 },
    }), 2);
}

// the end of it drags after him through the grass and hisses past you
fn passes(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = take.lasts;
    const near = long * 0.42;
    const drags = try matter.rush(gpa, seed, long, &.{
        .{ 0, 620 }, .{ near, 1500 }, .{ near + 0.12, 1000 }, .{ long, 480 },
    }, 0.7, &.{ .{ 0, 0.25 }, .{ near, 1 }, .{ near + 0.2, 0.5 }, .{ long, 0.05 } });
    const grass = try matter.pieces(gpa, seed + 1, long, &.{
        .{ 0, 180 }, .{ near, 360 }, .{ long, 90 },
    }, 420, 1700, 0.007, &.{ .{ 0, 0.3 }, .{ near, 1 }, .{ long, 0.05 } });
    const under = try motor(gpa, seed, long, &.{ .{ 0, 0.3 }, .{ near, 1 }, .{ long, 0.1 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ drags, 0, 0.85 },
        .{ grass, 0, 0.75 },
        .{ try slap(gpa, seed + 2, 0.4), near * 0.9, 0.6 },
        .{ under, 0, 0.9 },
    }), 1.5);
}

// knee, tank and rope into you, one after the other
fn strikes(gpa: Gpa, take: Deed) !Samples {
    const weight = try matter.struck(gpa, 0.2, &.{
        .{ 101, 1, 0.14 }, .{ 227, 1, 0.08 }, .{ 503, 0.9, 0.04 }, .{ 1180, 0.6, 0.018 },
    }, 0.0016);
    return signal.bent(try matter.sum(gpa, &.{
        .{ weight, 0, 1.3 },
        .{ try matter.blast(gpa, take.seed, 0.09, 5600, 700, 0.3), 0, 0.8 },
        .{ try slap(gpa, take.seed + 1, 1), 0.045, 0.8 },
        .{ try slap(gpa, take.seed + 2, 0.5), 0.11, 0.5 },
    }), 2.1);
}

fn skids(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const tyre = try matter.grind(gpa, seed, 0.42, &.{ .{ 0, 210 }, .{ 0.42, 60 } }, 0.9, &.{
        .{ 340, 1, 0.016 }, .{ 760, 1, 0.01 }, .{ 1590, 0.5, 0.006 },
    }, &.{ .{ 0, 1 }, .{ 0.42, 0 } });
    return matter.sum(gpa, &.{
        .{ tyre, 0, 0.9 },
        .{ try slap(gpa, seed + 1, 0.3), 0.3, 0.6 },
        .{ try creak(gpa, seed + 2, 0.22, &.{ .{ 0, 60 }, .{ 0.22, 35 } }, &.{
            .{ 0, 0.8 }, .{ 0.22, 0 },
        }), 0.4, 0.5 },
    });
}

const Round = struct { long: f32, hz: f32, loud: f32 };

// once round over his head, heavy with water; a breath before the next
fn round_of(gpa: Gpa, seed: u32, of: Round) !Samples {
    const air = of.long * 0.86;
    const middle = of.long * 0.45;
    const out = try matter.rush(gpa, seed, air, &.{
        .{ 0, 190 }, .{ middle, of.hz }, .{ air, 210 },
    }, 1.7, &.{ .{ 0, 0 }, .{ middle, 1 }, .{ air, 0 } });
    return signal.scaled(out, of.loud);
}

const rounds = 6;
const first_round = 0.28;
const closes_up = 0.83;

fn round_at(which: usize) Round {
    const n: f32 = @floatFromInt(which);
    return .{
        .long = first_round * std.math.pow(f32, closes_up, n),
        .hz = 470 + 60 * n,
        .loud = 0.7 + 0.06 * n,
    };
}

// round, and round, and round: each quicker than the one before
fn whirls(gpa: Gpa, take: Deed) !Samples {
    var long: f32 = 0;
    for (0..rounds) |which| long += round_at(which).long;
    const out = try signal.silence(gpa, long);
    var from: f32 = 0;
    for (0..rounds) |which| {
        const round = round_at(which);
        const seed = take.seed + @as(u32, @intCast(which));
        signal.add(out, try round_of(gpa, seed, round), from, 1);
        from += round.long;
    }
    return signal.bent(out, 1.7);
}

fn whirls_on(gpa: Gpa, take: Deed) !Samples {
    const round = round_at(rounds - 1);
    const more = 4;
    const out = try signal.silence(gpa, round.long * more);
    for (0..more) |which| {
        const seed = take.seed + @as(u32, @intCast(which));
        const from = round.long * @as(f32, @floatFromInt(which));
        signal.add(out, try round_of(gpa, seed, round), from, 1);
    }
    return signal.bent(out, 1.7);
}

fn throws(gpa: Gpa, take: Deed) !Samples {
    const air = try matter.rush(gpa, take.seed, 0.23, &.{
        .{ 0, 420 }, .{ 0.1, 1250 }, .{ 0.23, 640 },
    }, 0.9, &.{ .{ 0, 0.4 }, .{ 0.09, 1 }, .{ 0.23, 0.1 } });
    const strands = try creak(gpa, take.seed + 1, 0.12, &.{ .{ 0, 150 }, .{ 0.12, 90 } }, &.{
        .{ 0, 1 }, .{ 0.12, 0 },
    });
    return signal.bent(try matter.sum(gpa, &.{ .{ air, 0, 1 }, .{ strands, 0.01, 0.4 } }), 1.5);
}

// it comes down on turf and nobody is in it
fn misses(gpa: Gpa, take: Deed) !Samples {
    const grass = try matter.pieces(gpa, take.seed, 0.26, &.{
        .{ 0, 260 }, .{ 0.26, 24 },
    }, 420, 1700, 0.006, &.{ .{ 0, 1 }, .{ 0.26, 0.1 } });
    return matter.sum(gpa, &.{
        .{ try slap(gpa, take.seed + 1, 0), 0, 0.8 },
        .{ try slap(gpa, take.seed + 2, 0), 0.083, 0.5 },
        .{ grass, 0.004, 0.7 },
    });
}

// it falls round you, coil on coil, and he takes in what is loose
fn coils(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = take.lasts - 0.2;
    const loose = try matter.pieces(gpa, seed + 3, long, &.{
        .{ 0, 110 }, .{ 0.24, 380 }, .{ long, 460 },
    }, 700, 2100, 0.004, &.{ .{ 0, 0.4 }, .{ 0.24, 0.9 }, .{ long, 1 } });
    return matter.sum(gpa, &.{
        .{ try slap(gpa, seed, 0.35), 0, 0.9 },
        .{ try slap(gpa, seed + 1, 0.2), 0.071, 0.7 },
        .{ try slap(gpa, seed + 2, 0.2), 0.163, 0.5 },
        .{ loose, 0.19, 0.5 },
    });
}

// you hacked at it as it hung: now it is round your arms
fn tangles(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try slap(gpa, seed, 0.6), 0, 0.9 },
        .{ try slap(gpa, seed + 1, 0.8), 0.055, 0.8 },
        .{ try slap(gpa, seed + 2, 0.9), 0.094, 0.9 },
        .{ try creak(gpa, seed + 3, 0.19, &.{ .{ 0, 190 }, .{ 0.19, 74 } }, &.{
            .{ 0, 1 }, .{ 0.19, 0 },
        }), 0.11, 0.9 },
    }), 1.8);
}

// a blade on so much wet hemp: it gives and holds
fn holds(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try slap(gpa, take.seed, 0.5), 0, 0.8 },
        .{ try creak(gpa, take.seed + 1, 0.13, &.{ .{ 0, 130 }, .{ 0.13, 210 } }, &.{
            .{ 0, 1 }, .{ 0.13, 0 },
        }), 0.008, 0.7 },
    }), 1.5);
}

const strands_whole = 3;

// it bears; it bears less; you hear how many are left
fn creaks(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = take.lasts;
    const strands = strands_whole + take.gone;
    var all: [2 + strands_whole + 2]Part = undefined;
    // the jerk that takes you off your feet
    const jerk = try matter.struck(gpa, 0.16, &.{
        .{ 129, 1, 0.11 }, .{ 288, 1, 0.07 }, .{ 640, 0.9, 0.035 }, .{ 1420, 0.5, 0.014 },
    }, 0.0011);
    const bears = try creak(gpa, seed, long, &.{
        .{ 0, 46 }, .{ long * 0.5, 74 }, .{ long, 128 },
    }, &.{ .{ 0, 0.5 }, .{ long * 0.3, 0.8 }, .{ long, 1 } });
    all[0..2].* = .{ .{ jerk, 0, 1.1 }, .{ bears, 0.02, 0.9 } };
    for (all[2..][0..strands], 0..) |*part, which| {
        const n: f32 = @floatFromInt(which);
        const share = n / @as(f32, @floatFromInt(strands));
        const salt = seed + 5 + @as(u32, @intCast(which));
        const goes = try matter.tear(gpa, salt, 0.012, 3, &.{
            .{ 830 + 110 * n, 1, 0.022 }, .{ 1930, 0.8, 0.012 }, .{ 3300, 0.3, 0.005 },
        });
        part.* = .{ goes, long * (0.24 + 0.66 * @sqrt(share)), 0.65 + 0.07 * n };
    }
    return signal.bent(try matter.sum(gpa, all[0 .. 2 + strands]), 1.8);
}

// nobody cut it: all his weight goes through it at once, and through you
fn jerks(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const snap = try matter.struck(gpa, 0.2, &.{
        .{ 107, 1, 0.14 }, .{ 236, 1, 0.09 }, .{ 540, 1, 0.045 }, .{ 1260, 0.7, 0.02 },
    }, 0.0009);
    const turf = try matter.pieces(gpa, seed + 1, 0.3, &.{
        .{ 0, 240 }, .{ 0.3, 20 },
    }, 400, 1700, 0.01, &.{ .{ 0, 1 }, .{ 0.3, 0.1 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ snap, 0, 1.4 },
        .{ try creak(gpa, seed + 2, 0.1, &.{ .{ 0, 260 }, .{ 0.1, 120 } }, &.{
            .{ 0, 1 }, .{ 0.1, 0 },
        }), 0, 0.8 },
        .{ turf, 0.04, 0.7 },
        .{ try slap(gpa, seed + 3, 0.7), 0.13, 0.7 },
    }), 2.1);
}

// the last of it goes with a shot, and the long end whips home to him
fn parts(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const shot = try matter.struck(gpa, 0.2, &.{
        .{ 141, 1, 0.13 },     .{ 312, 1, 0.08 },     .{ 706, 1, 0.04 },
        .{ 1510, 0.8, 0.018 }, .{ 2900, 0.4, 0.008 },
    }, 0.0006);
    const strands = try matter.tear(gpa, seed + 1, 0.05, 12, &.{
        .{ 690, 1, 0.016 }, .{ 1580, 0.9, 0.009 },
    });
    const whips = try matter.rush(gpa, seed + 2, 0.22, &.{
        .{ 0, 700 }, .{ 0.12, 1700 }, .{ 0.22, 800 },
    }, 1, &.{ .{ 0, 0.1 }, .{ 0.12, 1 }, .{ 0.22, 0 } });
    const wide = 0.09 + 0.02 * @as(f32, @floatFromInt(take.gone));
    return signal.bent(try matter.sum(gpa, &.{
        .{ shot, 0, 1.4 },
        .{ try matter.blast(gpa, seed, wide, 9500, 1100, 0.25), 0, 1.3 },
        .{ strands, 0.004, 0.7 },
        .{ whips, 0.05, 0.75 },
        .{ try slap(gpa, seed + 3, 1), 0.25, 0.8 },
        .{ try creak(gpa, seed + 4, 0.2, &.{ .{ 0, 90 }, .{ 0.2, 34 } }, &.{
            .{ 0, 1 }, .{ 0.2, 0 },
        }), 0.3, 0.4 },
    }), 2.1);
}

// over its tail, the coil with him
fn flung(gpa: Gpa, take: Deed) !Samples {
    const air = try matter.rush(gpa, take.seed, 0.24, &.{
        .{ 0, 260 }, .{ 0.12, 640 }, .{ 0.24, 300 },
    }, 1.2, &.{ .{ 0, 0.2 }, .{ 0.12, 1 }, .{ 0.24, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ air, 0, 0.9 },
        .{ try slap(gpa, take.seed, 0.6), 0.14, 0.7 },
        .{ try slap(gpa, take.seed + 1, 0.4), 0.21, 0.5 },
    }), 1.3);
}

fn falls(gpa: Gpa, take: Deed) !Samples {
    const bones = try matter.struck(gpa, 0.18, &.{
        .{ 99, 1, 0.12 }, .{ 219, 1, 0.07 }, .{ 509, 0.7, 0.03 },
    }, 0.003);
    const turf = try matter.pieces(gpa, take.seed, 0.3, &.{
        .{ 0, 130 }, .{ 0.3, 14 },
    }, 420, 1700, 0.012, &.{ .{ 0, 1 }, .{ 0.3, 0.1 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ bones, 0, 1.1 },
        .{ turf, 0.01, 0.6 },
        .{ try slap(gpa, take.seed + 1, 0.3), 0.13, 0.6 },
        .{ try slap(gpa, take.seed + 2, 0.3), 0.21, 0.4 },
    }), 1.5);
}

// no lips to whistle with: he cracks what is left of it on the ground
fn calls(gpa: Gpa, take: Deed) !Samples {
    const swings = try matter.rush(gpa, take.seed, 0.14, &.{
        .{ 0, 400 }, .{ 0.13, 1500 },
    }, 1, &.{ .{ 0, 0.1 }, .{ 0.13, 1 }, .{ 0.14, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ swings, 0, 0.5 },
        .{ try slap(gpa, take.seed + 1, 1), 0.135, 1 },
        .{ try matter.blast(gpa, take.seed + 2, 0.04, 8000, 1500, 0.2), 0.135, 0.7 },
    }), 1.8);
}

// it brakes on its own, what hangs from the saddle swings on
fn stops(gpa: Gpa, take: Deed) !Samples {
    const tyre = try matter.grind(gpa, take.seed, 0.2, &.{ .{ 0, 150 }, .{ 0.2, 52 } }, 0.9, &.{
        .{ 340, 1, 0.016 }, .{ 760, 1, 0.01 }, .{ 1590, 0.4, 0.006 },
    }, &.{ .{ 0, 1 }, .{ 0.2, 0 } });
    return matter.sum(gpa, &.{
        .{ tyre, 0, 0.9 }, .{ try slap(gpa, take.seed + 1, 0.2), 0.19, 0.7 },
    });
}

// it hangs from the saddle and drips
fn waits(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = 2.4;
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 877 +% 3);
    var from: f32 = 0.12;
    var k: u32 = 0;
    while (from < long - 0.35) : (k += 1) {
        const swings = try creak(gpa, seed + k, 0.26, &.{
            .{ 0, 28 }, .{ 0.14, 44 }, .{ 0.26, 24 },
        }, &.{ .{ 0, 0.2 }, .{ 0.13, 1 }, .{ 0.26, 0 } });
        signal.add(out, swings, from, 0.6 + 0.3 * signal.chance(&rng));
        if (k % 2 == 0) signal.add(out, try slap(gpa, seed + k, 0), from + 0.2, 0.5);
        from += 0.38 + 0.3 * signal.chance(&rng);
    }
    return out;
}

fn hand(gpa: Gpa, take: Deed) !Samples {
    const grass = try matter.pieces(gpa, take.seed, 0.15, &.{
        .{ 0, 90 }, .{ 0.06, 240 }, .{ 0.15, 40 },
    }, 360, 1400, 0.007, &.{ .{ 0, 0.3 }, .{ 0.06, 1 }, .{ 0.15, 0 } });
    return matter.sum(gpa, &.{
        .{ grass, 0, 0.8 }, .{ try slap(gpa, take.seed + 1, 0), 0.05, 0.4 },
    });
}

// the bike goes, and the end round its saddle is still round him
fn catches(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = take.lasts;
    const runs = try matter.pieces(gpa, seed + 1, long, &.{
        .{ 0, 200 }, .{ long, 700 },
    }, 600, 2000, 0.004, &.{ .{ 0, 0.4 }, .{ long, 1 } });
    const tight = long * 0.6;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try slap(gpa, seed, 1), 0, 0.8 },
        .{ runs, 0.02, 0.6 },
        .{ try creak(gpa, seed + 2, tight, &.{ .{ 0, 70 }, .{ tight, 190 } }, &.{
            .{ 0, 0.4 }, .{ tight, 1 },
        }), long - tight, 1 },
    }), 1.7);
}

// saddle, horns and tank: the blade slides off
fn clinks(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 331, 1, 0.06 }, .{ 912, 1, 0.045 }, .{ 2270, 0.7, 0.03 }, .{ 3410, 0.3, 0.015 },
        }, 0.0006), 0, 0.9 },
        .{ try slap(gpa, take.seed, 0.4), 0.006, 0.5 },
    }), 1.4);
}

// it holds this time, he does not: what is left swings and comes to rest
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const under = try matter.struck(gpa, 0.3, &.{
        .{ 88, 1, 0.19 },     .{ 193, 1, 0.12 },     .{ 436, 1, 0.06 },
        .{ 990, 0.8, 0.028 }, .{ 2190, 0.5, 0.012 },
    }, 0.0018);
    const bones = try matter.pieces(gpa, seed + 3, 0.6, &.{
        .{ 0, 140 }, .{ 0.6, 9 },
    }, 460, 2100, 0.017, &.{ .{ 0, 1 }, .{ 0.6, 0.1 } });
    // the rope snaps tight under him first
    const tight = try creak(gpa, seed + 7, 0.09, &.{ .{ 0, 170 }, .{ 0.09, 260 } }, &.{
        .{ 0, 1 }, .{ 0.09, 0.4 },
    });
    const swings = [_]struct { f32, f32, f32, f32, f32 }{
        .{ 0.42, 0.34, 70, 30, 0.6 },
        .{ 0.93, 0.36, 46, 22, 0.4 },
        .{ 1.52, 0.38, 32, 15, 0.24 },
    };
    var all: [5 + swings.len]Part = undefined;
    all[0..5].* = .{
        .{ try slap(gpa, seed + 1, 1), 0, 1.5 },
        .{ tight, 0, 1.1 },
        .{ under, 0.085, 1.5 },
        .{ try matter.blast(gpa, seed, 0.14, 5600, 700, 0.35), 0.085, 0.9 },
        .{ bones, 0.11, 0.6 },
    };
    for (swings, all[5..], 0..) |swing, *part, k| {
        const from, const long, const hz, const down, const loud = swing;
        const salt = seed + 4 + @as(u32, @intCast(k));
        part.* = .{ try creak(gpa, salt, long, &.{ .{ 0, hz }, .{ long, down } }, &.{
            .{ 0, 0.3 }, .{ long * 0.38, 1 }, .{ long, 0 },
        }), from, loud };
    }
    return signal.bent(try matter.sum(gpa, &all), 3);
}
