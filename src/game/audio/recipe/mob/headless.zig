//! the headless man's sounds as code, the open neck: a cut windpipe, blood in it, no mouth to it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 whole to _4: how often he struck where nobody was; a windup is over 0.27 s before the blow,
// that is the time to roll
pub const headless_hears_1 = Deed.made(hears, 0.13, 0.46, .{ .seed = 15 });
pub const headless_hears_2 = Deed.made(hears, 0.13, 0.46, .{ .seed = 75, .gone = 1 });
pub const headless_hears_3 = Deed.made(hears, 0.13, 0.46, .{ .seed = 131, .gone = 2 });
pub const headless_hears_4 = Deed.made(hears, 0.13, 0.46, .{ .seed = 166, .gone = 3 });
pub const headless_step_1 = Deed.made(steps, 0.15, 0.34, .{ .seed = 80 });
pub const headless_step_1_b = Deed.made(steps, 0.15, 0.34, .{ .seed = 90 });
pub const headless_step_2 = Deed.made(steps, 0.15, 0.34, .{ .seed = 88, .gone = 1 });
pub const headless_step_2_b = Deed.made(steps, 0.15, 0.34, .{ .seed = 98, .gone = 1 });
pub const headless_step_3 = Deed.made(steps, 0.15, 0.34, .{ .seed = 136, .gone = 2 });
pub const headless_step_3_b = Deed.made(steps, 0.15, 0.34, .{ .seed = 146, .gone = 2 });
pub const headless_step_4 = Deed.made(steps, 0.15, 0.34, .{ .seed = 170, .gone = 3 });
pub const headless_step_4_b = Deed.made(steps, 0.15, 0.34, .{ .seed = 180, .gone = 3 });
pub const headless_winds_1 = Deed.made(winds, 0.312, 0.56, .{ .seed = 27, .lasts = 0.3 });
pub const headless_winds_2 = Deed.made(winds, 0.312, 0.56, .{
    .seed = 90,
    .gone = 1,
    .lasts = 0.3,
});
pub const headless_winds_3 = Deed.made(winds, 0.312, 0.56, .{
    .seed = 144,
    .gone = 2,
    .lasts = 0.3,
});
pub const headless_winds_4 = Deed.made(winds, 0.312, 0.56, .{
    .seed = 174,
    .gone = 3,
    .lasts = 0.3,
});
pub const headless_aims_1 = Deed.made(winds, 0.179, 0.56, .{ .seed = 28, .lasts = 0.167 });
pub const headless_aims_2 = Deed.made(winds, 0.179, 0.56, .{
    .seed = 91,
    .gone = 1,
    .lasts = 0.167,
});
pub const headless_aims_3 = Deed.made(winds, 0.179, 0.56, .{
    .seed = 145,
    .gone = 2,
    .lasts = 0.167,
});
pub const headless_aims_4 = Deed.made(winds, 0.179, 0.56, .{
    .seed = 175,
    .gone = 3,
    .lasts = 0.167,
});
pub const headless_strikes_1 = Deed.made(strikes, 0.25, 0.72, .{ .seed = 41 });
pub const headless_strikes_2 = Deed.made(strikes, 0.25, 0.72, .{ .seed = 104, .gone = 1 });
pub const headless_strikes_3 = Deed.made(strikes, 0.25, 0.72, .{ .seed = 161, .gone = 2 });
pub const headless_strikes_4 = Deed.made(strikes, 0.25, 0.72, .{ .seed = 184, .gone = 3 });
pub const headless_throws_1 = Deed.made(strikes, 0.34, 0.72, .{ .seed = 40, .nth = 1 });
pub const headless_throws_2 = Deed.made(strikes, 0.34, 0.72, .{ .seed = 103, .gone = 1, .nth = 1 });
pub const headless_throws_3 = Deed.made(strikes, 0.34, 0.72, .{ .seed = 162, .gone = 2, .nth = 1 });
pub const headless_throws_4 = Deed.made(strikes, 0.34, 0.72, .{ .seed = 185, .gone = 3, .nth = 1 });
pub const headless_sod = Deed.made(sod, 0.15, 0.66, .{ .seed = 44 });
pub const headless_sod_b = Deed.made(sod, 0.15, 0.66, .{ .seed = 105 });
pub const headless_wells_1 = Deed.made(wells, 0.33, 0.56, .{ .seed = 46 });
pub const headless_wells_2 = Deed.made(wells, 0.39, 0.56, .{ .seed = 107, .gone = 1 });
pub const headless_wells_3 = Deed.made(wells, 0.45, 0.56, .{ .seed = 166, .gone = 2 });
pub const headless_thud = Deed.made(thud, 0.11, 0.4, .{ .seed = 45 });
pub const headless_thud_b = Deed.made(thud, 0.11, 0.4, .{ .seed = 106 });
pub const headless_butts = Deed.made(butts, 0.26, 0.7, .{ .seed = 51 });
pub const headless_listens_1 = Deed.made(listens, 0.59, 0.3, .{ .seed = 56 });
pub const headless_listens_2 = Deed.made(listens, 0.59, 0.3, .{ .seed = 119, .gone = 1 });
pub const headless_listens_3 = Deed.made(listens, 0.59, 0.3, .{ .seed = 140, .gone = 2 });
pub const headless_listens_4 = Deed.made(listens, 0.59, 0.3, .{ .seed = 170, .gone = 3 });
pub const headless_hops = Deed.made(hops, 0.55, 0.4, .{ .seed = 57 });
pub const headless_hops_b = Deed.made(hops, 0.55, 0.4, .{ .seed = 118 });
pub const headless_sent = Deed.made(sent, 0.2, 0.6, .{ .seed = 60 });
pub const headless_rams = Deed.made(rams, 0.36, 0.8, .{ .seed = 63 });
pub const headless_jolts_1 = Deed.made(jolts, 0.14, 0.36, .{ .seed = 70 });
pub const headless_jolts_2 = Deed.made(jolts, 0.14, 0.36, .{ .seed = 75, .gone = 1 });
pub const headless_jolts_3 = Deed.made(jolts, 0.14, 0.36, .{ .seed = 80, .gone = 2 });
pub const headless_death = Deed.made(death, 1.48, 1.0, .{ .seed = 179 });

// seconds into its hop the head is in his hand (entity/Loose.zig life)
const caught_at = 0.433;

// air out of a round hole in gristle: a wide low rush, two soft resonances of the pipe, no vowel
fn pipe(gpa: Gpa, seed: u32, long: f32, hz: Curve, vol: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 48271 +% 53);
    var one: signal.Filter = .{};
    var two: signal.Filter = .{};
    var rim: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const air = signal.white(&rng) * Throat.at(vol, now);
        const hole = Throat.at(hz, now);
        sample.* = one.next(air, hole, 4).band * 3 + two.next(air, hole * 2.9, 3).band * 0.6 +
            rim.next(air, 2300, 1.2).band * 0.06;
    }
    matter.muffle(out, &.{.{ 0, 3400 }});
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.012);
    return out;
}

// blood in the way of it: wet grains of noise, thick, none with a note
fn froth(gpa: Gpa, seed: u32, long: f32, each_second: Curve, low: f32, vol: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 69621 +% 17);
    var now: f32 = 0.003;
    while (now < long - 0.02) {
        const hz = low * (1 + 2.6 * signal.chance(&rng));
        const lasts = 0.008 + 5 / hz;
        const loud = Throat.at(vol, now) * (0.35 + 0.65 * signal.chance(&rng));
        var skin: signal.Filter = .{};
        const start = signal.samples_in(now);
        for (out[start..@min(start + signal.samples_in(lasts), out.len)], 0..) |*sample, i| {
            const local = signal.seconds_at(i);
            const swells = @min(local / 0.0025, 1);
            const grain = skin.next(signal.white(&rng), hz, 1.8).band;
            sample.* += grain * swells * signal.decay(local, lasts) * loud;
        }
        now += (0.35 + 1.3 * signal.chance(&rng)) / Throat.at(each_second, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0, 0.012);
    return out;
}

// the air stops in the middle: he has heard something
fn hears(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try pipe(gpa, take.seed, 0.13, &.{.{ 0, 540 }}, &.{
            .{ 0, 0.2 }, .{ 0.06, 1 }, .{ 0.125, 0.9 }, .{ 0.13, 0 },
        }), 0, 0.8 },
        .{ try froth(gpa, take.seed + 1, 0.13, &.{
            .{ 0, 70 },
        }, 360, &.{.{ 0, 1 }}), 0, 0.3 + 0.12 * share_of(take.gone) },
    });
}

fn steps(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, take.seed, 0.07, &.{ .{ 0, 620 }, .{ 0.07, 300 } }, 0.9, &.{
            .{ 0, 1 }, .{ 0.07, 0 },
        }), 0, 0.6 },
        .{ try froth(gpa, take.seed + 1, 0.13, &.{.{ 0, 24 + 10 * share_of(take.gone) }}, 380, &.{
            .{ 0, 1 }, .{ 0.13, 0.3 },
        }), 0.02, 0.6 },
    });
}

// it fills from below: the rush gets duller and duller, and stands: now
fn winds(gpa: Gpa, take: Deed) !Samples {
    const wet = 0.4 + 0.2 * share_of(take.gone);
    return matter.sum(gpa, &.{
        .{ try pipe(gpa, take.seed, take.lasts + 0.012, &.{
            .{ 0, 860 }, .{ take.lasts, 290 },
        }, &.{ .{ 0, 0.4 }, .{ take.lasts, 1 } }), 0, 0.9 },
        .{ try froth(gpa, take.seed + 1, take.lasts + 0.012, &.{
            .{ 0, 30 }, .{ take.lasts, 150 },
        }, 260, &.{ .{ 0, 0.3 }, .{ take.lasts, 1 } }), 0, wet },
    });
}

// everything that stood in it goes out with the blow; with the head off the hole is wide open
fn strikes(gpa: Gpa, take: Deed) !Samples {
    const wide: f32 = if (take.nth == 1) 0.34 else 0.2;
    return matter.sum(gpa, &.{
        .{ try pipe(gpa, take.seed + 1, wide, &.{ .{ 0, 820 }, .{ 0.05, 560 }, .{ wide, 430 } }, &.{
            .{ 0, 0.5 }, .{ 0.03, 1 }, .{ wide * 0.5, 0.55 }, .{ wide, 0 },
        }), 0, 1 },
        .{ try froth(gpa, take.seed + 2, 0.24, &.{ .{ 0, 260 }, .{ 0.24, 40 } }, 520, &.{
            .{ 0, 1 }, .{ 0.24, 0.1 },
        }), 0.01, 0.6 + 0.12 * share_of(take.gone) },
    });
}

// into the turf, and nobody there
fn sod(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, 0.03, 5, &.{
            .{ 236, 1, 0.035 }, .{ 540, 0.7, 0.02 }, .{ 1490, 0.35, 0.02 },
        }), 0, 1 },
        .{ try matter.rush(gpa, take.seed + 1, 0.12, &.{ .{ 0, 900 }, .{ 0.12, 320 } }, 0.9, &.{
            .{ 0, 1 }, .{ 0.12, 0 },
        }), 0.01, 0.55 },
    });
}

// what a blow into silence cost him wells up a moment later
fn wells(gpa: Gpa, take: Deed) !Samples {
    const lost = 0.24 + 0.06 * share_of(take.gone);
    return matter.sum(gpa, &.{
        .{ try froth(gpa, take.seed, lost, &.{ .{ 0, 95 }, .{ lost, 22 } }, 215, &.{
            .{ 0, 0.4 }, .{ 0.05, 1 }, .{ lost, 0.2 },
        }), 0.09, 1 },
    });
}

// the head has no windpipe left: it comes down wet, once
fn thud(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 312, 1, 0.03 }, .{ 705, 0.6, 0.016 }, .{ 1240, 0.3, 0.01 },
        }, 0.0026), 0.01, 0.8 },
        .{ try matter.rush(gpa, take.seed, 0.06, &.{ .{ 0, 1100 }, .{ 0.06, 500 } }, 1, &.{
            .{ 0, 1 }, .{ 0.06, 0 },
        }), 0.012, 0.4 },
    });
}

// not a breath; it seeps all the same, twice
fn listens(gpa: Gpa, take: Deed) !Samples {
    const thick = 60 + 40 * share_of(take.gone);
    return matter.sum(gpa, &.{
        .{ try froth(gpa, take.seed, 0.09, &.{.{ 0, thick }}, 330, &.{
            .{ 0, 0.4 }, .{ 0.05, 1 }, .{ 0.09, 0.2 },
        }), 0.16, 0.7 },
        .{ try froth(gpa, take.seed + 1, 0.12, &.{.{ 0, thick }}, 300, &.{
            .{ 0, 0.4 }, .{ 0.08, 1 }, .{ 0.12, 0.2 },
        }), 0.47, 0.5 },
    });
}

// it kicks off the turf on its stump, wet hair behind, and is caught in his hand
fn hops(gpa: Gpa, take: Deed) !Samples {
    const out = try signal.silence(gpa, 0.55);
    for ([_]f32{ 0.02, 0.14, 0.26, caught_at }, 0..) |place, k| {
        const seed = take.seed + @as(u32, @intCast(k));
        signal.add(out, try thud(gpa, .{ .seed = seed }), place, 0.9 - 0.14 * share_of(k % 3));
        const hair = try matter.rush(gpa, seed + 9, 0.05, &.{.{ 0, 1300 }}, 0.9, &.{
            .{ 0, 1 }, .{ 0.05, 0 },
        });
        signal.add(out, hair, place + 0.05, 0.3);
    }
    signal.ends(out, 0, 0.02);
    return out;
}

// the neck gives all it has, standing; the head falls, then he does, and that presses the rest out
fn death(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try froth(gpa, take.seed, 0.45, &.{
            .{ 0, 320 }, .{ 0.45, 60 },
        }, 420, &.{ .{ 0, 1 }, .{ 0.45, 0.2 } }), 0, 1.1 },
        .{ try pipe(gpa, take.seed + 1, 0.8, &.{ .{ 0, 760 }, .{ 0.2, 540 }, .{ 0.8, 430 } }, &.{
            .{ 0, 0.8 }, .{ 0.03, 1 }, .{ 0.4, 0.5 }, .{ 0.8, 0 },
        }), 0, 1.2 },
        .{ try thud(gpa, .{ .seed = take.seed + 2 }), 0.52, 0.8 },
        .{ try matter.struck(gpa, 0.2, &.{
            .{ 143, 0.8, 0.09 }, .{ 317, 1, 0.05 }, .{ 760, 0.7, 0.025 },
        }, 0.0022), 0.86, 1.4 },
        .{ try pipe(gpa, take.seed + 3, 0.5, &.{ .{ 0, 620 }, .{ 0.5, 400 } }, &.{
            .{ 0, 1 }, .{ 0.12, 0.5 }, .{ 0.5, 0 },
        }), 0.875, 0.9 },
        .{ try froth(gpa, take.seed + 4, 0.6, &.{
            .{ 0, 200 }, .{ 0.6, 12 },
        }, 280, &.{ .{ 0, 1 }, .{ 0.6, 0.3 } }), 0.88, 0.8 },
    });
}

// his own skull in your ribs, and what was in it
fn butts(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.16, &.{
            .{ 187, 0.9, 0.06 }, .{ 441, 1, 0.04 }, .{ 1020, 0.7, 0.02 }, .{ 2150, 0.4, 0.009 },
        }, 0.0008), 0, 1 },
        .{ try froth(gpa, take.seed, 0.25, &.{ .{ 0, 280 }, .{ 0.25, 50 } }, 470, &.{
            .{ 0, 1 }, .{ 0.25, 0.1 },
        }), 0.01, 0.7 },
    });
}

// a blade on it as it flies: bone, and off it goes
fn sent(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &.{
            .{ 312, 1, 0.045 }, .{ 705, 0.9, 0.03 }, .{ 1640, 0.7, 0.014 }, .{ 2890, 0.4, 0.007 },
        }, 0.0005), 0, 1 },
        .{ try matter.rush(gpa, take.seed, 0.18, &.{ .{ 0, 700 }, .{ 0.18, 1500 } }, 1.1, &.{
            .{ 0, 1 }, .{ 0.18, 0 },
        }), 0.02, 0.5 },
    });
}

// it is rammed back on the open neck: the pipe is stopped, and it all comes out beside it
fn rams(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.2, &.{
            .{ 143, 0.7, 0.08 }, .{ 317, 1, 0.05 }, .{ 760, 0.8, 0.025 }, .{ 1720, 0.4, 0.01 },
        }, 0.001), 0, 1 },
        .{ try pipe(gpa, take.seed, 0.16, &.{ .{ 0, 300 }, .{ 0.16, 880 } }, &.{
            .{ 0, 1 }, .{ 0.13, 0.6 }, .{ 0.16, 0 },
        }), 0.03, 0.8 },
        .{ try froth(gpa, take.seed + 1, 0.32, &.{ .{ 0, 300 }, .{ 0.32, 40 } }, 340, &.{
            .{ 0, 1 }, .{ 0.32, 0.1 },
        }), 0.04, 0.8 },
    });
}

// a blow presses a mouthful out of him
fn jolts(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try pipe(gpa, take.seed, 0.12, &.{ .{ 0, 720 }, .{ 0.12, 420 } }, &.{
            .{ 0, 0.6 }, .{ 0.02, 1 }, .{ 0.12, 0 },
        }), 0, 0.8 },
        .{ try froth(gpa, take.seed + 1, 0.14, &.{.{ 0, 90 }}, 330, &.{
            .{ 0, 1 }, .{ 0.14, 0.2 },
        }), 0, 0.35 + 0.15 * share_of(take.gone) },
    });
}

fn share_of(count: usize) f32 {
    return @floatFromInt(count);
}
