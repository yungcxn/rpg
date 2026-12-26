//! the vultures' sounds as code, the croak: they talk about you, who has the last word comes

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 to _3, nth: which bird, each has its own gullet
pub const vultures_notice = Deed.made(notice, 0.62, 0.32, .{ .seed = 701 });
// what they say about you from up there
pub const vultures_far_1 = Deed.made(far, 0.14, 0.27, .{ .seed = 4, .lasts = 0.14 });
pub const vultures_far_1_b = Deed.made(far, 0.22, 0.27, .{ .seed = 711, .lasts = 0.22 });
pub const vultures_far_1_c = Deed.made(far, 0.17, 0.27, .{ .seed = 712, .lasts = 0.17 });
pub const vultures_far_2 = Deed.made(far, 0.13, 0.27, .{ .seed = 34, .nth = 1, .lasts = 0.13 });
pub const vultures_far_2_b = Deed.made(far, 0.19, 0.27, .{ .seed = 721, .nth = 1, .lasts = 0.19 });
pub const vultures_far_2_c = Deed.made(far, 0.25, 0.27, .{ .seed = 722, .nth = 1, .lasts = 0.25 });
pub const vultures_far_3 = Deed.made(far, 0.21, 0.27, .{ .seed = 73, .nth = 2, .lasts = 0.21 });
pub const vultures_far_3_b = Deed.made(far, 0.15, 0.27, .{ .seed = 731, .nth = 2, .lasts = 0.15 });
pub const vultures_far_3_c = Deed.made(far, 0.26, 0.27, .{ .seed = 732, .nth = 2, .lasts = 0.26 });
pub const vultures_folds_1 = Deed.made(folds, 0.147, 0.42, .{ .seed = 6 });
pub const vultures_folds_2 = Deed.made(folds, 0.147, 0.42, .{ .seed = 76, .nth = 1 });
pub const vultures_folds_3 = Deed.made(folds, 0.147, 0.42, .{ .seed = 96, .nth = 2 });
pub const vultures_dives_1 = Deed.made(dives, 0.267, 0.38, .{ .seed = 18 });
pub const vultures_dives_2 = Deed.made(dives, 0.267, 0.38, .{ .seed = 64, .nth = 1 });
pub const vultures_dives_3 = Deed.made(dives, 0.267, 0.38, .{ .seed = 88, .nth = 2 });
pub const vultures_lands_1 = Deed.made(lands, 0.27, 0.51, .{ .seed = 742 });
pub const vultures_lands_2 = Deed.made(lands, 0.27, 0.51, .{ .seed = 741, .nth = 1 });
pub const vultures_lands_3 = Deed.made(lands, 0.27, 0.51, .{ .seed = 26, .nth = 2 });
pub const vultures_lifts = Deed.made(lifts, 0.42, 0.23, .{ .seed = 51 });
pub const vultures_lifts_b = Deed.made(lifts, 0.42, 0.23, .{ .seed = 751 });
pub const vultures_pulls_1 = Deed.made(pulls, 0.25, 0.38, .{ .seed = 763, .lasts = 0.25 });
pub const vultures_pulls_2 = Deed.made(pulls, 0.25, 0.38, .{ .seed = 67, .nth = 1, .lasts = 0.25 });
pub const vultures_pulls_3 = Deed.made(pulls, 0.25, 0.38, .{
    .seed = 113,
    .nth = 2,
    .lasts = 0.25,
});
// the next one folds its wings at once: room for its word
pub const vultures_pulls_1_brief = Deed.made(pulls, 0.16, 0.38, .{ .seed = 763, .lasts = 0.16 });
pub const vultures_pulls_2_brief = Deed.made(pulls, 0.16, 0.38, .{
    .seed = 67,
    .nth = 1,
    .lasts = 0.16,
});
pub const vultures_pulls_3_brief = Deed.made(pulls, 0.16, 0.38, .{
    .seed = 113,
    .nth = 2,
    .lasts = 0.16,
});
pub const vultures_comes = Deed.made(comes, 1.0, 0.32, .{ .seed = 127 });
pub const vultures_walks_1 = Deed.made(walks, 0.15, 0.28, .{ .seed = 150 });
pub const vultures_walks_2 = Deed.made(walks, 0.15, 0.28, .{ .seed = 152 });
pub const vultures_walks_3 = Deed.made(walks, 0.15, 0.28, .{ .seed = 154 });
pub const vultures_draws = Deed.made(draws, 0.208, 0.38, .{ .seed = 163 });
pub const vultures_pecks = Deed.made(pecks, 0.15, 0.42, .{ .seed = 761 });
pub const vultures_pecks_b = Deed.made(pecks, 0.15, 0.42, .{ .seed = 762 });
pub const vultures_yelps_1 = Deed.made(yelps, 0.17, 0.38, .{ .seed = 771 });
pub const vultures_yelps_2 = Deed.made(yelps, 0.17, 0.38, .{ .seed = 772, .nth = 1 });
pub const vultures_yelps_3 = Deed.made(yelps, 0.17, 0.38, .{ .seed = 773, .nth = 2 });
pub const vultures_dies = Deed.made(dies, 0.36, 0.55, .{ .seed = 171 });
pub const vultures_dies_b = Deed.made(dies, 0.36, 0.55, .{ .seed = 178 });
pub const vultures_death = Deed.made(death, 1.06, 0.64, .{ .seed = 217 });

// three gullets: how fast the folds slap, the two rooms over them, how much sand is in it
const Bird = struct { slaps: f32, low: f32, high: f32, sand: f32 };
const birds = [_]Bird{
    .{ .slaps = 62, .low = 520, .high = 1240, .sand = 0.5 },
    .{ .slaps = 78, .low = 690, .high = 1610, .sand = 0.35 },
    .{ .slaps = 53, .low = 430, .high = 1080, .sand = 0.65 },
};

const Croak = struct {
    which: usize,
    seconds: f32,
    // how much faster its folds slap, how wide the gullet is, over its seconds
    speed: Curve,
    open: Curve,
    vol: Curve,
};

// a croak has no note: thick folds slap, each slap is a puff of coarse air through a bare neck
fn croak(gpa: Gpa, seed: u32, what: Croak) !Samples {
    const bird = birds[what.which];
    const out = try signal.silence(gpa, what.seconds);
    var rng: Rng = .init(seed *% 9973 +% 29);
    var low: signal.Filter = .{};
    var high: signal.Filter = .{};
    var neck: signal.Filter = .{};
    var turn: f32 = 0;
    var own: f32 = 1;
    var hard: f32 = 1;
    var flow: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        turn += bird.slaps * Throat.at(what.speed, now) * own / signal.rate;
        if (turn >= 1) {
            turn -= 1;
            own = 0.78 + 0.44 * signal.chance(&rng);
            hard = 0.5 + 0.5 * signal.chance(&rng);
        }
        const puff = hard * @exp(-4.2 * turn) * @min(turn / 0.1, 1);
        flow += (puff - flow) * 0.2;
        const wide = Throat.at(what.open, now);
        const through = signal.white(&rng) * (flow * 1.25 + 0.1 * bird.sand);
        const rooms = low.next(through, bird.low * wide, 4).band * 1.7 +
            high.next(through, bird.high * wide, 4.5).band * 1.1;
        const skin = neck.next(through, 2900, 1.2).band * 0.3 * bird.sand;
        sample.* = (rooms + skin) * Throat.at(what.vol, now);
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.003, 0.015);
    return signal.bent(out, 1.6);
}

// from up there: the top is gone
fn far(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const word = try croak(gpa, take.seed, .{
        .which = take.nth,
        .seconds = long,
        .speed = &.{ .{ 0, 1.1 }, .{ long, 0.85 } },
        .open = &.{ .{ 0, 0.85 }, .{ long * 0.4, 1.1 }, .{ long, 0.9 } },
        .vol = &.{ .{ 0, 0 }, .{ long * 0.2, 1 }, .{ long * 0.7, 0.7 }, .{ long, 0 } },
    });
    matter.muffle(word, &.{.{ 0, 1900 }});
    signal.level(word, 0.9);
    return word;
}

// one says there is somebody; the others come over to look
fn notice(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try far(gpa, .{ .seed = take.seed, .nth = 2, .lasts = 0.24 }), 0, 1 },
        .{ try far(gpa, .{ .seed = take.seed + 1, .nth = 1, .lasts = 0.12 }), 0.31, 0.7 },
        .{ try far(gpa, .{ .seed = take.seed + 2, .lasts = 0.15 }), 0.47, 0.8 },
    });
}

// the last word: near, short, thrown down; and nobody says another
fn folds(gpa: Gpa, take: Deed) !Samples {
    const last = 0.147;
    return croak(gpa, take.seed, .{
        .which = take.nth,
        .seconds = last,
        .speed = &.{ .{ 0, 1.2 }, .{ last, 1.9 } },
        .open = &.{ .{ 0, 0.8 }, .{ last * 0.5, 1.35 }, .{ last, 1.1 } },
        .vol = &.{ .{ 0, 0.5 }, .{ last * 0.3, 1 }, .{ last * 0.9, 0.9 }, .{ last, 0 } },
    });
}

// it holds its tongue on the way down: wind in an open beak
fn dives(gpa: Gpa, take: Deed) !Samples {
    const long = 0.267;
    const hollow = birds[take.nth].low;
    const beak = try matter.rush(gpa, take.seed, long, &.{
        .{ 0, hollow }, .{ long * 0.9, hollow * 2.2 }, .{ long, hollow * 1.6 },
    }, 2.6, &.{ .{ 0, 0.05 }, .{ long * 0.6, 0.4 }, .{ long * 0.93, 1 }, .{ long, 0.3 } });
    const wings = try matter.rush(gpa, take.seed + 1, long, &.{
        .{ 0, 1100 }, .{ long, 2300 },
    }, 0.7, &.{ .{ 0, 0 }, .{ long * 0.93, 1 }, .{ long, 0 } });
    return matter.sum(gpa, &.{ .{ beak, 0, 1 }, .{ wings, 0, 0.4 } });
}

fn lands(gpa: Gpa, take: Deed) !Samples {
    const word = try croak(gpa, take.seed + 1, .{
        .which = take.nth,
        .seconds = 0.24,
        .speed = &.{ .{ 0, 2 }, .{ 0.24, 1 } },
        .open = &.{ .{ 0, 1.4 }, .{ 0.24, 0.8 } },
        .vol = &.{ .{ 0, 0.4 }, .{ 0.03, 1 }, .{ 0.12, 0.6 }, .{ 0.24, 0 } },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.14, &.{
            .{ 196, 1, 0.06 }, .{ 431, 1, 0.035 }, .{ 905, 0.6, 0.018 },
        }, 0.003), 0, 0.9 },
        .{ try matter.rush(gpa, take.seed, 0.12, &.{ .{ 0, 1200 }, .{ 0.12, 450 } }, 0.7, &.{
            .{ 0, 1 }, .{ 0.12, 0 },
        }), 0, 0.7 },
        .{ word, 0.03, 1 },
    }), 1.6);
}

fn wing(gpa: Gpa, seed: u32, long: f32) !Samples {
    return matter.rush(gpa, seed, long, &.{
        .{ 0, 260 }, .{ long * 0.45, 560 }, .{ long, 280 },
    }, 0.8, &.{ .{ 0, 0 }, .{ long * 0.4, 1 }, .{ long, 0 } });
}

fn lifts(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try wing(gpa, take.seed, 0.19), 0, 1 },
        .{ try wing(gpa, take.seed + 1, 0.22), 0.2, 0.7 },
    });
}

// so close you smell it: it retches at the thought and turns away
fn pulls(gpa: Gpa, take: Deed) !Samples {
    const chokes = try croak(gpa, take.seed + 2, .{
        .which = take.nth,
        .seconds = 0.12,
        .speed = &.{ .{ 0, 2.2 }, .{ 0.12, 1.7 } },
        .open = &.{ .{ 0, 1.5 }, .{ 0.12, 1.2 } },
        .vol = &.{ .{ 0, 0.6 }, .{ 0.02, 1 }, .{ 0.12, 0 } },
    });
    const retches = try croak(gpa, take.seed + 3, .{
        .which = take.nth,
        .seconds = 0.27,
        .speed = &.{ .{ 0, 1.5 }, .{ 0.27, 0.75 } },
        .open = &.{ .{ 0, 1.3 }, .{ 0.27, 0.7 } },
        .vol = &.{ .{ 0, 0.5 }, .{ 0.05, 1 }, .{ 0.27, 0 } },
    });
    const all = signal.bent(try matter.sum(gpa, &.{
        .{ try wing(gpa, take.seed, 0.24), 0, 0.9 },
        .{ try matter.blast(gpa, take.seed + 1, 0.09, 4000, 900, 0.2), 0, 0.6 },
        .{ chokes, 0, 1.1 },
        .{ retches, 0.15, 0.95 },
    }), 1.7);
    const brief = all[0..signal.samples_in(take.lasts)];
    signal.ends(brief, 0, 0.07);
    return brief;
}

// it comes down beside a dead one: two beats of its wings, its feet, a word to itself
fn comes(gpa: Gpa, take: Deed) !Samples {
    const word = try croak(gpa, take.seed + 2, .{
        .which = 0,
        .seconds = 0.17,
        .speed = &.{ .{ 0, 0.9 }, .{ 0.17, 0.7 } },
        .open = &.{ .{ 0, 0.8 }, .{ 0.17, 0.9 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.05, 0.6 }, .{ 0.17, 0 } },
    });
    // its feet as it stands there (entity/mob/vultures.zig land_ticks)
    return matter.sum(gpa, &.{
        .{ try wing(gpa, take.seed, 0.24), 0.33, 0.7 },
        .{ try wing(gpa, take.seed + 1, 0.2), 0.57, 0.9 },
        .{ try matter.struck(gpa, 0.09, &.{
            .{ 149, 1, 0.06 }, .{ 330, 0.7, 0.035 },
        }, 0.005), 0.75, 0.8 },
        .{ word, 0.83, 0.7 },
    });
}

// it mutters to itself as it walks, beak shut
fn walks(gpa: Gpa, take: Deed) !Samples {
    const mutter = try croak(gpa, take.seed, .{
        .which = 0,
        .seconds = 0.1,
        .speed = &.{ .{ 0, 0.85 }, .{ 0.1, 0.95 } },
        .open = &.{.{ 0, 0.75 }},
        .vol = &.{ .{ 0, 0 }, .{ 0.04, 1 }, .{ 0.1, 0 } },
    });
    matter.muffle(mutter, &.{.{ 0, 1100 }});
    signal.level(mutter, 0.9);
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.05, &.{
            .{ 274, 1, 0.03 }, .{ 702, 0.5, 0.014 },
        }, 0.003), 0, 0.6 },
        .{ mutter, 0.05, 0.8 },
    });
}

// half a word, bitten off; a claw goes into the ground to hold it
fn draws(gpa: Gpa, take: Deed) !Samples {
    const last = 0.16;
    const word = try croak(gpa, take.seed + 1, .{
        .which = 1,
        .seconds = 0.07,
        .speed = &.{.{ 0, 1.5 }},
        .open = &.{.{ 0, 1.2 }},
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 1 }, .{ 0.07, 0 } },
    });
    return matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, last * 0.55, 6, &.{
            .{ 390, 1, 0.02 }, .{ 1020, 0.8, 0.012 }, .{ 2150, 0.4, 0.006 },
        }), 0, 0.6 },
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 283, 1, 0.035 }, .{ 760, 0.8, 0.018 }, .{ 1720, 0.4, 0.008 },
        }, 0.0016), last - 0.02, 1 },
        .{ word, 0, 0.5 },
    });
}

// a beak goes in as deep as it is long
fn pecks(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.rush(gpa, take.seed, 0.06, &.{ .{ 0, 1500 }, .{ 0.06, 700 } }, 0.8, &.{
            .{ 0, 0.3 }, .{ 0.045, 1 }, .{ 0.06, 0 },
        }), 0, 0.6 },
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 236, 1, 0.05 }, .{ 640, 1, 0.026 }, .{ 1710, 0.6, 0.011 },
        }, 0.0011), 0.05, 1 },
    }), 1.4);
}

// a blow that did not end it: the word it had in its neck comes out crushed
fn yelps(gpa: Gpa, take: Deed) !Samples {
    return croak(gpa, take.seed, .{
        .which = take.nth,
        .seconds = 0.17,
        .speed = &.{ .{ 0, 2.4 }, .{ 0.17, 1.4 } },
        .open = &.{ .{ 0, 1.6 }, .{ 0.06, 1.2 }, .{ 0.17, 0.8 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.06, 0.7 }, .{ 0.17, 0 } },
    });
}

// seconds after the cut it lies on the ground (system/fight/mob/vultures.zig falls_ticks)
const falls_after = 0.2;

// cut in the middle of a word
fn dies(gpa: Gpa, take: Deed) !Samples {
    const word = try croak(gpa, take.seed + 1, .{
        .which = 1,
        .seconds = 0.26,
        .speed = &.{ .{ 0, 2.1 }, .{ 0.26, 0.9 } },
        .open = &.{ .{ 0, 1.5 }, .{ 0.08, 1.2 }, .{ 0.26, 0.6 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.12, 0.7 }, .{ 0.26, 0 } },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, 0.05, 7, &.{
            .{ 350, 1, 0.04 }, .{ 920, 1, 0.02 }, .{ 2080, 0.6, 0.009 },
        }), 0, 0.9 },
        .{ word, 0.004, 1.1 },
        .{ try matter.struck(gpa, 0.14, &.{
            .{ 104, 1, 0.1 }, .{ 238, 0.8, 0.055 },
        }, 0.006), falls_after, 0.8 },
        .{ try wing(gpa, take.seed + 2, 0.16), falls_after, 0.5 },
    }), 1.7);
}

// it says all of it, on the way out; then one asks from the ground, and nobody is up there
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const all_of_it = try croak(gpa, seed + 1, .{
        .which = 1,
        .seconds = 0.5,
        .speed = &.{ .{ 0, 2.4 }, .{ 0.2, 1.7 }, .{ 0.5, 0.8 } },
        .open = &.{ .{ 0, 1.6 }, .{ 0.2, 1.3 }, .{ 0.5, 0.6 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.22, 0.8 }, .{ 0.5, 0 } },
    });
    const under_it = try croak(gpa, seed + 2, .{
        .which = 2,
        .seconds = 0.42,
        .speed = &.{ .{ 0, 1.8 }, .{ 0.42, 0.9 } },
        .open = &.{ .{ 0, 1.3 }, .{ 0.42, 0.7 } },
        .vol = &.{ .{ 0, 0.8 }, .{ 0.42, 0 } },
    });
    const asks = try croak(gpa, seed + 4, .{
        .which = 0,
        .seconds = 0.2,
        .speed = &.{ .{ 0, 0.8 }, .{ 0.2, 1 } },
        .open = &.{ .{ 0, 0.7 }, .{ 0.2, 0.95 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.06, 1 }, .{ 0.2, 0 } },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, seed, 0.28, 6200, 700, 0.35), 0, 1.1 },
        .{ all_of_it, 0, 1.2 },
        .{ under_it, 0.01, 0.8 },
        .{ try matter.struck(gpa, 0.24, &.{
            .{ 86, 1, 0.17 }, .{ 191, 1, 0.09 }, .{ 433, 0.5, 0.045 },
        }, 0.005), falls_after, 1.1 },
        .{ try matter.rush(gpa, seed + 3, 0.2, &.{ .{ 0, 800 }, .{ 0.2, 300 } }, 0.7, &.{
            .{ 0, 1 }, .{ 0.2, 0 },
        }), falls_after, 0.6 },
        .{ asks, 0.86, 0.22 },
    }), 1.9);
}
