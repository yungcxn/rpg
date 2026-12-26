//! the wolves' sounds as code, the whimper: he snarls once, the one he means whimpers behind you

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Part = matter.Part;

// young, old: the two under him, nth 0 and 1; a number: how often he was struck by his own
pub const wolves_notice = Deed.made(notice, 0.6, 0.26, .{ .seed = 801 });
pub const wolves_pads_1 = Deed.made(walks, 0.137, 0.14, .{ .seed = 10 });
pub const wolves_pads_2 = Deed.made(walks, 0.137, 0.14, .{ .seed = 11 });
pub const wolves_pads_3 = Deed.made(walks, 0.137, 0.14, .{ .seed = 12 });
pub const wolves_sobs_young = Deed.made(sobs, 0.16, 0.09, .{ .seed = 58 });
pub const wolves_sobs_old = Deed.made(sobs, 0.16, 0.09, .{ .seed = 125, .nth = 1 });
pub const wolves_calls_1 = Deed.made(calls, 0.31, 0.31, .{ .seed = 25 });
pub const wolves_calls_1_b = Deed.made(calls, 0.31, 0.31, .{ .seed = 75 });
pub const wolves_calls_2 = Deed.made(calls, 0.31, 0.31, .{ .seed = 127, .gone = 1 });
pub const wolves_calls_3 = Deed.made(calls, 0.31, 0.31, .{ .seed = 184, .gone = 2 });
pub const wolves_crouches_young = Deed.made(crouches, 0.17, 0.46, .{ .seed = 35 });
pub const wolves_crouches_young_b = Deed.made(crouches, 0.17, 0.46, .{ .seed = 85 });
pub const wolves_crouches_old = Deed.made(crouches, 0.17, 0.46, .{ .seed = 137, .nth = 1 });
pub const wolves_crouches_old_b = Deed.made(crouches, 0.17, 0.46, .{ .seed = 193, .nth = 1 });
pub const wolves_leaps_young = Deed.made(leaps, 0.34, 0.31, .{ .seed = 42 });
pub const wolves_leaps_young_b = Deed.made(leaps, 0.34, 0.31, .{ .seed = 92 });
pub const wolves_leaps_old = Deed.made(leaps, 0.34, 0.31, .{ .seed = 144, .nth = 1 });
pub const wolves_leaps_old_b = Deed.made(leaps, 0.34, 0.31, .{ .seed = 203, .nth = 1 });
pub const wolves_lands = Deed.made(lands, 0.218, 0.37, .{ .seed = 49 });
pub const wolves_lands_b = Deed.made(lands, 0.218, 0.37, .{ .seed = 802 });
// the reward: his own in his ribs
pub const wolves_crash_1_young = Deed.made(crash, 0.39, 0.47, .{ .seed = 98, .gone = 1 });
pub const wolves_crash_2_young = Deed.made(crash, 0.39, 0.47, .{ .seed = 103, .gone = 2 });
pub const wolves_crash_3_young = Deed.made(crash, 0.39, 0.47, .{ .seed = 107, .gone = 3 });
pub const wolves_crash_1_old = Deed.made(crash, 0.39, 0.47, .{ .seed = 149, .gone = 1, .nth = 1 });
pub const wolves_crash_2_old = Deed.made(crash, 0.39, 0.47, .{ .seed = 152, .gone = 2, .nth = 1 });
pub const wolves_crash_3_old = Deed.made(crash, 0.39, 0.47, .{ .seed = 211, .gone = 3, .nth = 1 });
pub const wolves_drops_young = Deed.made(drops, 0.18, 0.25, .{ .seed = 105 });
pub const wolves_drops_old = Deed.made(drops, 0.18, 0.25, .{ .seed = 159, .nth = 1 });
pub const wolves_bites_young = Deed.made(bites, 0.52, 0.33, .{ .seed = 108 });
pub const wolves_bites_old = Deed.made(bites, 0.52, 0.33, .{ .seed = 162, .nth = 1 });
// nobody left to send
pub const wolves_gathers = Deed.made(gathers, 0.2, 0.41, .{ .seed = 442, .lasts = 0.2 });
pub const wolves_comes = Deed.made(calls, 0.31, 0.39, .{ .seed = 803, .gone = 3 });
pub const wolves_snarls = Deed.made(snarls, 0.16, 0.26, .{ .seed = 844 });
pub const wolves_snaps = Deed.made(snaps, 0.12, 0.31, .{ .seed = 885 });
pub const wolves_winces = Deed.made(winces, 0.16, 0.26, .{ .seed = 806 });
pub const wolves_yelps_young = Deed.made(yelps, 0.15, 0.25, .{ .seed = 807 });
pub const wolves_yelps_old = Deed.made(yelps, 0.15, 0.25, .{ .seed = 848, .nth = 1 });
pub const wolves_dies_young = Deed.made(dies, 0.26, 0.30, .{ .seed = 809 });
pub const wolves_dies_old = Deed.made(dies, 0.26, 0.30, .{ .seed = 810, .nth = 1 });
pub const wolves_falls = Deed.made(falls, 0.144, 0.26, .{ .seed = 811 });
pub const wolves_death = Deed.made(death, 0.804, 0.48, .{ .seed = 247 });
pub const wolves_flees_young = Deed.made(flees, 0.9, 0.21, .{ .seed = 247 });
pub const wolves_flees_old = Deed.made(flees, 0.9, 0.21, .{ .seed = 248, .nth = 1 });

// the two under him: how high they cry, how long their muzzles are, the breath in it
const Under = struct { hz: f32, long: f32, sand: f32 };
const under = [_]Under{
    .{ .hz = 452, .long = 0.21, .sand = 0.3 }, .{ .hz = 356, .long = 0.26, .sand = 0.4 },
};

// one sob through a shut muzzle: up, held a moment, let go; the nose more than the mouth
fn sob(gpa: Gpa, seed: u32, who: usize, long: f32, up: f32) !Samples {
    const wolf = under[who];
    const hz = wolf.hz * (0.95 + 0.013 * @as(f32, @floatFromInt(seed % 9)));
    const voice: Throat = .{
        .seconds = long,
        .length = wolf.long,
        .seed = seed,
        .hz = &.{
            .{ 0, hz * 0.86 },    .{ long * 0.35, hz * up }, .{ long * 0.7, hz * up * 0.97 },
            .{ long, hz * 0.72 },
        },
        .vol = &.{ .{ 0, 0 }, .{ long * 0.22, 1 }, .{ long * 0.6, 0.8 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.42 }},
        .open = &.{ .{ 0, 0.05 }, .{ long * 0.4, 0.2 }, .{ long, 0.04 } },
        .hump = &.{.{ 0, 0.66 }},
        .tight = &.{.{ 0, 0.5 }},
        .breath = &.{ .{ 0, wolf.sand }, .{ long, wolf.sand * 1.8 } },
        .wild = &.{ .{ 0, 0.05 }, .{ long * 0.6, 0.1 }, .{ long, 0.5 } },
        .sub = &.{ .{ 0, 0 }, .{ long * 0.6, 0.1 }, .{ long, 0.5 } },
        .flutter_hz = &.{.{ 0, 19 }},
        .flutter = &.{.{ 0, 0.3 }},
        .chest = 0.15,
        .bright = 2300,
    };
    const out = try voice.render(gpa);
    matter.muffle(out, &.{.{ 0, 3000 }});
    signal.level(out, 0.9);
    return out;
}

// a cry with the mouth open: struck, or thrown at you
fn cry(gpa: Gpa, seed: u32, who: usize, long: f32, up: f32) !Samples {
    const wolf = under[who];
    const hz = wolf.hz;
    const voice: Throat = .{
        .seconds = long,
        .length = wolf.long,
        .seed = seed,
        .hz = &.{
            .{ 0, hz * up },            .{ long * 0.18, hz * up * 1.25 },
            .{ long * 0.6, hz * 0.95 }, .{ long, hz * 0.55 },
        },
        .vol = &.{ .{ 0, 0.4 }, .{ long * 0.08, 1 }, .{ long * 0.5, 0.7 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.8 }},
        .open = &.{ .{ 0, 0.5 }, .{ long * 0.2, 1 }, .{ long, 0.15 } },
        .hump = &.{.{ 0, 0.42 }},
        .tight = &.{.{ 0, 0.35 }},
        .breath = &.{.{ 0, 0.3 }},
        .wild = &.{ .{ 0, 0.35 }, .{ long * 0.3, 0.15 }, .{ long, 0.6 } },
        .sub = &.{ .{ 0, 0.3 }, .{ long * 0.3, 0.1 }, .{ long, 0.6 } },
        .chest = 0.25,
        .drive = 0.9,
        .bright = 3000,
    };
    return voice.render(gpa);
}

// his own throat: the scar goes through the lip, half of the breath leaves by the side
fn snarl(gpa: Gpa, seed: u32, long: f32, hz: f32, torn: f32) !Samples {
    const voice: Throat = .{
        .seconds = long,
        .length = 0.4,
        .seed = seed,
        .hz = &.{ .{ 0, hz * 0.8 }, .{ long * 0.3, hz * 1.25 }, .{ long, hz * 0.7 } },
        .vol = &.{ .{ 0, 0.2 }, .{ long * 0.16, 1 }, .{ long * 0.7, 0.8 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.95 }},
        .open = &.{ .{ 0, 0.2 }, .{ long * 0.3, 0.7 }, .{ long, 0.12 } },
        .hump = &.{.{ 0, 0.58 }},
        .tight = &.{.{ 0, 0.55 }},
        .breath = &.{.{ 0, 0.5 }},
        .jet = &.{ .{ 0, 0.1 }, .{ long * 0.3, 0.16 + 0.12 * torn }, .{ long, 0.05 } },
        .sub = &.{.{ 0, 0.7 }},
        .wild = &.{.{ 0, 0.35 + 0.4 * torn }},
        .flutter_hz = &.{ .{ 0, 34 }, .{ long, 22 } },
        .flutter = &.{.{ 0, 0.55 }},
        .chest = 0.6,
        .drive = 2.2,
        .bright = 2700,
    };
    return voice.render(gpa);
}

const most_pads = 12;

// soft feet with claws in them, one at each of `times`
fn pads(gpa: Gpa, seed: u32, times: []const f32, hard: f32) !Samples {
    var parts: [most_pads]Part = undefined;
    for (times, parts[0..times.len], 0..) |from, *part, k| {
        const salt = seed + @as(u32, @intCast(k));
        const off = 1 + 0.07 * @as(f32, @floatFromInt((salt + 4 * k) % 5));
        const pad = try matter.struck(gpa, 0.09, &.{
            .{ 131 * off, 1, 0.06 }, .{ 288 * off, 0.8, 0.035 }, .{ 690 * off, 0.35, 0.014 },
        }, 0.004);
        part.* = .{ pad, from, hard * (0.7 + 0.1 * @as(f32, @floatFromInt(salt % 4))) };
    }
    return matter.sum(gpa, parts[0..times.len]);
}

// turf thrown up, thick at first
fn turf(gpa: Gpa, seed: u32, long: f32, thick: f32) !Samples {
    return matter.pieces(gpa, seed, long, &.{
        .{ 0, thick }, .{ long, thick / 6 },
    }, 390, 1800, 0.006, &.{ .{ 0, 1 }, .{ long, 0 } });
}

const jaw = [_]matter.Mode{
    .{ 366, 1, 0.045 }, .{ 902, 1, 0.026 }, .{ 1790, 0.7, 0.013 },
};

// they go round you and keep their mouths shut
fn walks(gpa: Gpa, take: Deed) !Samples {
    return pads(gpa, take.seed, &.{ 0, 0.047 }, 1);
}

// once, one of them cannot
fn sobs(gpa: Gpa, take: Deed) !Samples {
    return sob(gpa, take.seed, take.nth, 0.16, 1.02);
}

// he lifts his lip: the other two know what comes
fn notice(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try snarl(gpa, seed, 0.36, 78, 0.2), 0, 0.8 },
        .{ try sob(gpa, seed + 1, 1, 0.17, 1.05), 0.3, 0.4 },
        .{ try sob(gpa, seed + 2, 0, 0.15, 1.12), 0.45, 0.45 },
    }), 1.5);
}

// one word, and it is not for you
fn calls(gpa: Gpa, take: Deed) !Samples {
    const cracks: f32 = @floatFromInt(take.gone);
    const word = try snarl(gpa, take.seed, 0.27, 92 + 9 * cracks, cracks / 3);
    const shuts = try matter.struck(gpa, 0.06, &.{
        .{ 418, 1, 0.03 }, .{ 1130, 0.8, 0.016 }, .{ 2350, 0.4, 0.008 },
    }, 0.001);
    return signal.bent(try matter.sum(gpa, &.{ .{ word, 0, 0.95 }, .{ shuts, 0.25, 0.7 } }), 1.8);
}

// behind you: it draws the sob in and holds it
fn crouches(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try sob(gpa, take.seed, take.nth, 0.17, 1.24), 0, 1 },
        .{ try pads(gpa, take.seed, &.{0.02}, 0.5), 0, 0.5 },
    });
}

// fear with its mouth open, coming
fn leaps(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try cry(gpa, take.seed, take.nth, 0.34, 1.15), 0, 0.95 },
        .{ try pads(gpa, take.seed, &.{ 0, 0.022 }, 1), 0, 0.8 },
        .{ try turf(gpa, take.seed, 0.12, 220), 0, 0.5 },
    }), 1.5);
}

fn lands(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try pads(gpa, take.seed, &.{ 0, 0.031, 0.105, 0.128 }, 1), 0, 1 },
        .{ try turf(gpa, take.seed, 0.18, 240), 0, 0.55 },
    });
}

// it hits him, not you: ribs on ribs, and what it cries is about him
fn crash(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const n: f32 = @floatFromInt(take.gone);
    const ribs = try matter.struck(gpa, 0.22, &.{
        .{ 104, 1, 0.13 },     .{ 221, 1, 0.08 },    .{ 476, 0.9, 0.045 },
        .{ 1010, 0.7, 0.022 }, .{ 2180, 0.4, 0.01 },
    }, 0.0018);
    const cracks = try matter.tear(gpa, seed + 1, 0.05, 6 + 2 * take.gone, &.{
        .{ 610, 1, 0.02 }, .{ 1480, 0.8, 0.012 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ ribs, 0, 1.3 },
        .{ try matter.blast(gpa, seed, 0.11, 6200, 700, 0.3), 0, 0.9 + 0.1 * n },
        .{ cracks, 0.004, 0.5 + 0.12 * n },
        .{ try cry(gpa, seed + 2, take.nth, 0.24, 1.45), 0.03, 0.75 },
        .{ try snarl(gpa, seed + 3, 0.3, 84 + 12 * n, n / 3), 0.09, 0.7 },
    }), 2.2);
}

fn body(gpa: Gpa, seed: u32) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 98, 1, 0.09 }, .{ 217, 0.8, 0.05 }, .{ 540, 0.4, 0.02 },
        }, 0.005), 0, 1 },
        .{ try turf(gpa, seed, 0.14, 200), 0.004, 0.6 },
    });
}

fn falls(gpa: Gpa, take: Deed) !Samples {
    return body(gpa, take.seed);
}

fn drops(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try body(gpa, take.seed), 0, 1 },
        .{ try sob(gpa, take.seed, take.nth, 0.13, 1.3), 0.05, 0.6 },
    });
}

// he makes it pay: teeth in its neck, and it lies down under him
fn bites(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try snarl(gpa, seed, 0.2, 108, 0.5), 0, 0.7 },
        .{ try matter.struck(gpa, 0.08, &jaw, 0.0008), 0.09, 1 },
        .{ try cry(gpa, seed + 1, take.nth, 0.17, 1.35), 0.11, 0.6 },
        .{ try sob(gpa, seed + 2, take.nth, 0.2, 1), 0.32, 0.4 },
    }), 1.5);
}

// nobody left to send: now it is in his throat
fn gathers(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const own: Throat = .{
        .seconds = long,
        .length = 0.38,
        .seed = take.seed,
        .hz = &.{ .{ 0, 178 }, .{ long * 0.4, 236 }, .{ long, 168 } },
        .vol = &.{ .{ 0, 0.1 }, .{ long * 0.2, 1 }, .{ long * 0.7, 0.8 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.55 }},
        .open = &.{ .{ 0, 0.08 }, .{ long * 0.5, 0.26 }, .{ long, 0.06 } },
        .hump = &.{.{ 0, 0.64 }},
        .tight = &.{.{ 0, 0.5 }},
        .breath = &.{.{ 0, 0.5 }},
        .wild = &.{ .{ 0, 0.2 }, .{ long, 0.6 } },
        .sub = &.{ .{ 0, 0.15 }, .{ long, 0.6 } },
        .flutter_hz = &.{.{ 0, 17 }},
        .flutter = &.{.{ 0, 0.4 }},
        .bright = 2300,
    };
    return signal.bent(try own.render(gpa), 1.4);
}

// you stand too near: this one is for you
fn snarls(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try snarl(gpa, take.seed, 0.16, 118, 0.4), 1.6);
}

fn snaps(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.08, &jaw, 0.0008), 0.03, 1.1 },
        .{ try snarl(gpa, take.seed, 0.12, 132, 0.6), 0, 0.6 },
        .{ try turf(gpa, take.seed, 0.1, 200), 0, 0.4 },
    }), 1.6);
}

// a blade over the mane: it only angers him
fn winces(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try snarl(gpa, take.seed, 0.14, 126, 0.8), 0.02, 0.8 },
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 402, 1, 0.03 }, .{ 1130, 0.8, 0.016 }, .{ 2470, 0.4, 0.008 },
        }, 0.0011), 0, 0.7 },
    }), 1.6);
}

fn yelps(gpa: Gpa, take: Deed) !Samples {
    return cry(gpa, take.seed, take.nth, 0.15, 1.35);
}

// the cry is cut off where it is highest
fn dies(gpa: Gpa, take: Deed) !Samples {
    const last = try cry(gpa, take.seed, take.nth, 0.3, 1.5);
    const end = signal.samples_in(0.17);
    signal.ends(last[0..end], 0, 0.02);
    return signal.bent(try matter.sum(gpa, &.{
        .{ last[0..end], 0, 0.95 },
        .{ try matter.struck(gpa, 0.16, &.{
            .{ 112, 1, 0.11 }, .{ 243, 1, 0.06 }, .{ 560, 0.7, 0.03 }, .{ 1310, 0.4, 0.013 },
        }, 0.002), 0, 1.1 },
        .{ try sob(gpa, take.seed + 1, take.nth, 0.08, 0.8), 0.18, 0.3 },
    }), 1.8);
}

// his teeth shut on nothing, and the word he had in his throat breaks up and only sinks
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const last: Throat = .{
        .seconds = 0.8,
        .length = 0.41,
        .seed = seed + 5,
        .hz = &.{ .{ 0, 176 }, .{ 0.12, 168 }, .{ 0.8, 151 } },
        .vol = &.{
            .{ 0, 0.8 },    .{ 0.06, 1 },  .{ 0.17, 0.75 }, .{ 0.21, 0.15 },
            .{ 0.27, 0.6 }, .{ 0.4, 0.1 }, .{ 0.47, 0.3 },  .{ 0.8, 0 },
        },
        .press = &.{ .{ 0, 0.95 }, .{ 0.3, 0.6 }, .{ 0.8, 0.2 } },
        .open = &.{ .{ 0, 0.9 }, .{ 0.3, 0.4 }, .{ 0.8, 0.05 } },
        .hump = &.{ .{ 0, 0.46 }, .{ 0.5, 0.6 } },
        .tight = &.{.{ 0, 0.5 }},
        .breath = &.{ .{ 0, 0.5 }, .{ 0.4, 0.9 }, .{ 0.8, 1.2 } },
        .wild = &.{ .{ 0, 0.7 }, .{ 0.8, 0.9 } },
        .sub = &.{.{ 0, 0.25 }},
        .chest = 0.6,
        .drive = 2.4,
        .bright = 2700,
    };
    const teeth = try matter.struck(gpa, 0.1, &.{
        .{ 366, 1, 0.045 }, .{ 902, 1, 0.026 }, .{ 1790, 0.8, 0.013 }, .{ 3100, 0.4, 0.006 },
    }, 0.0007);
    const ribs = try matter.struck(gpa, 0.3, &.{
        .{ 88, 1, 0.19 }, .{ 193, 1, 0.11 }, .{ 431, 0.9, 0.06 }, .{ 960, 0.6, 0.028 },
    }, 0.0022);
    return signal.bent(try matter.sum(gpa, &.{
        .{ teeth, 0, 1.3 },
        .{ try last.render(gpa), 0.004, 1.2 },
        .{ ribs, 0.075, 1.4 },
        .{ try matter.blast(gpa, seed, 0.16, 5200, 500, 0.4), 0.075, 0.8 },
        .{ try turf(gpa, seed, 0.3, 200), 0.09, 0.5 },
    }), 3);
}

// free of him, and it still cries, farther and farther
fn flees(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const who = take.nth;
    const all = try matter.sum(gpa, &.{
        .{ try cry(gpa, seed, who, 0.16, 1.3), 0, 0.8 },
        .{ try pads(gpa, seed, &.{
            0.05, 0.09, 0.21, 0.26, 0.4, 0.44, 0.57, 0.62, 0.77, 0.81,
        }, 0.9), 0, 0.6 },
        .{ try sob(gpa, seed + 1, who, 0.15, 1.15), 0.31, 0.6 },
        .{ try sob(gpa, seed + 2, who, 0.14, 1.05), 0.66, 0.5 },
    });
    matter.muffle(all, &.{ .{ 0, 5000 }, .{ 0.4, 2000 }, .{ 0.95, 700 } });
    return matter.shaped(all, &.{ .{ 0, 1 }, .{ 0.4, 0.7 }, .{ 0.95, 0.15 } });
}
