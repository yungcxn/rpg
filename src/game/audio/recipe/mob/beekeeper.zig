//! the beekeeper's sounds as code, the swarm: bees and nothing else; deep on him, thin at your ear

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

pub const beekeeper_notice = Deed.made(notice, 0.55, 0.27, .{ .seed = 821 });
// _1 to _4: the holes in his comb, each has them quicker; a loop as long as they sit on him
pub const beekeeper_sits_1 = Deed.made(sits, loop_long, 0.26, .{ .seed = 3 });
pub const beekeeper_sits_2 = Deed.made(sits, loop_long, 0.26, .{ .seed = 152, .gone = 1 });
pub const beekeeper_sits_3 = Deed.made(sits, loop_long, 0.26, .{ .seed = 153, .gone = 2 });
pub const beekeeper_sits_4 = Deed.made(sits, loop_long, 0.26, .{ .seed = 154, .gone = 3 });
pub const beekeeper_roused_1 = Deed.made(roused, 0.267, 0.27, .{ .seed = 11, .lasts = 0.267 });
pub const beekeeper_roused_2 = Deed.made(roused, 0.267, 0.27, .{
    .seed = 90,
    .gone = 1,
    .lasts = 0.267,
});
pub const beekeeper_roused_3 = Deed.made(roused, 0.267, 0.27, .{
    .seed = 202,
    .gone = 2,
    .lasts = 0.267,
});
pub const beekeeper_roused_4 = Deed.made(roused, 0.267, 0.27, .{
    .seed = 203,
    .gone = 3,
    .lasts = 0.267,
});
// a blow into them
pub const beekeeper_swells_1 = Deed.made(roused, 0.16, 0.29, .{ .seed = 822, .lasts = 0.16 });
pub const beekeeper_swells_2 = Deed.made(roused, 0.16, 0.29, .{
    .seed = 823,
    .gone = 1,
    .lasts = 0.16,
});
pub const beekeeper_swells_3 = Deed.made(roused, 0.16, 0.29, .{
    .seed = 824,
    .gone = 2,
    .lasts = 0.16,
});
pub const beekeeper_swells_4 = Deed.made(roused, 0.16, 0.29, .{
    .seed = 825,
    .gone = 3,
    .lasts = 0.16,
});
// a blade through them
pub const beekeeper_into = Deed.made(into, 0.14, 0.34, .{ .seed = 832 });
pub const beekeeper_sends = Deed.made(sends, 0.24, 0.40, .{ .seed = 25 });
pub const beekeeper_sends_b = Deed.made(sends, 0.24, 0.40, .{ .seed = 157 });
// loops at a whole comb's pace, the play bends them quicker
pub const beekeeper_hunts = Deed.made(hunts, loop_long, 0.33, .{ .seed = 26 });
pub const beekeeper_loses = Deed.made(loses, lost_lead, 0.22, .{ .seed = 70 });
pub const beekeeper_searches = Deed.made(searches, loop_long, 0.22, .{ .seed = 70 });
pub const beekeeper_returns = Deed.made(returns, loop_long, 0.26, .{ .seed = 100 });
pub const beekeeper_home = Deed.made(home, 0.4, 0.27, .{ .seed = 826 });
pub const beekeeper_home_b = Deed.made(home, 0.4, 0.27, .{ .seed = 827 });
pub const beekeeper_stings = Deed.made(stings, 0.42, 0.33, .{ .seed = 828 });
pub const beekeeper_stings_b = Deed.made(stings, 0.42, 0.33, .{ .seed = 829 });
// the reward: they are far from it and it breaks
pub const beekeeper_gives_1 = Deed.made(gives, 0.52, 0.64, .{ .seed = 58, .gone = 1 });
pub const beekeeper_gives_2 = Deed.made(gives, 0.52, 0.64, .{ .seed = 188, .gone = 2 });
pub const beekeeper_gives_3 = Deed.made(gives, 0.52, 0.64, .{ .seed = 245, .gone = 3 });
pub const beekeeper_struck = Deed.made(struck, 0.204, 0.32, .{ .seed = 830 });
pub const beekeeper_struck_b = Deed.made(struck, 0.204, 0.32, .{ .seed = 831 });
pub const beekeeper_death = Deed.made(death, 1.92, 0.58, .{ .seed = 278 });
pub const beekeeper_falls = Deed.made(falls, 0.8, 0.40, .{ .seed = 306 });

// seconds of a loop, and what lies before it and fades into its end
const loop_long = 1.6;
const loop_lead = 0.3;

const Swarm = struct {
    bees: usize,
    long: f32,
    hz: Curve,
    // how far each one's own tone lies from it, a share
    apart: f32,
    vol: Curve,
};

// each bee its own wings: its hz, how it wanders, how near it comes
fn swarm(gpa: Gpa, seed: u32, of: Swarm) !Samples {
    const out = try signal.silence(gpa, of.long);
    const share = 1 / @sqrt(@as(f32, @floatFromInt(of.bees)));
    var rng: Rng = .init(seed *% 2621 +% 31);
    for (0..of.bees) |_| {
        const own = 1 + of.apart * (signal.chance(&rng) * 2 - 1);
        const passes = 0.7 + 2.6 * signal.chance(&rng);
        const begins = signal.chance(&rng);
        const wobble = 5 + 6 * signal.chance(&rng);
        const near = 0.35 + 0.65 * signal.chance(&rng);
        var turn: f32 = signal.chance(&rng);
        var wander: f32 = 0;
        var air: signal.Filter = .{};
        for (out, 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            wander += (signal.white(&rng) * 0.9 - wander) * 0.0012;
            const round = (now * passes + begins) * std.math.tau;
            const comes = @max(@sin(round), 0);
            // it comes at you and goes: louder and a little higher, then lower
            const bends = 1 + 0.025 * @cos(round) + wander * 1.4 +
                0.006 * @sin(now * wobble * std.math.tau);
            const pitch = Throat.at(of.hz, now) * own * bends;
            const phase = signal.turn(&turn, pitch) * std.math.tau;
            const wing = @sin(phase) * 0.55 + @sin(2 * phase + 0.4) * 0.5 +
                @sin(3 * phase + 1.1) * 0.34 + @sin(5 * phase) * 0.13 +
                @sin(8 * phase + 0.7) * 0.05;
            const beat = 0.3 + 0.5 * @abs(@sin(phase));
            const gust = air.next(signal.white(&rng), pitch * 7, 0.8).band * beat;
            const loud = near * (0.3 + 0.7 * comes * comes) * Throat.at(of.vol, now);
            sample.* += (wing + gust * 0.32) * loud * share;
        }
    }
    signal.level(out, 0.85);
    signal.ends(out, 0.012, 0.03);
    return out;
}

// every crack a tone and a half more
fn quicker(cracks: usize) f32 {
    return 1 + 0.1 * @as(f32, @floatFromInt(cracks));
}

// packed on his back, wings half shut, his ribs take the top off
fn sits(gpa: Gpa, take: Deed) !Samples {
    const all = try swarm(gpa, take.seed, .{
        .bees = 18,
        .long = loop_lead + loop_long,
        .hz = &.{.{ 0, 118 * quicker(take.gone) }},
        .apart = 0.11,
        .vol = &.{.{ 0, 1 }},
    });
    matter.muffle(all, &.{.{ 0, 520 + 160 * @as(f32, @floatFromInt(take.gone)) }});
    signal.level(all, 0.85);
    return signal.from_rest(signal.looped(all, loop_lead));
}

// somebody is there: all wings at once, and they lie down again
fn notice(gpa: Gpa, take: Deed) !Samples {
    const long = 0.55;
    const all = try swarm(gpa, take.seed, .{
        .bees = 22,
        .long = long,
        .hz = &.{ .{ 0, 118 }, .{ 0.2, 168 }, .{ 0.32, 160 }, .{ long, 120 } },
        .apart = 0.13,
        .vol = &.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ long, 0.2 } },
    });
    matter.muffle(all, &.{ .{ 0, 520 }, .{ 0.2, 3200 }, .{ long, 560 } });
    signal.level(all, 0.9);
    return all;
}

// they know before he moves: the whole back rises in tone, then is still
fn roused(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const hz = 132 * quicker(take.gone);
    const all = try swarm(gpa, take.seed, .{
        .bees = 22,
        .long = long,
        .hz = &.{ .{ 0, hz }, .{ long * 0.8, hz * 1.34 }, .{ long, hz * 1.36 } },
        .apart = 0.09,
        .vol = &.{ .{ 0, 0.4 }, .{ long * 0.75, 1 }, .{ long, 0.7 } },
    });
    matter.muffle(all, &.{ .{ 0, 600 }, .{ long * 0.8, 6000 } });
    signal.level(all, 0.9);
    return signal.bent(all, 1.6);
}

// so many small bodies on a blade, nothing hard under them
fn into(gpa: Gpa, take: Deed) !Samples {
    const bodies = try matter.pieces(gpa, take.seed, 0.12, &.{
        .{ 0, 620 }, .{ 0.12, 60 },
    }, 900, 2800, 0.005, &.{ .{ 0, 1 }, .{ 0.12, 0.05 } });
    const air = try matter.rush(gpa, take.seed + 1, 0.14, &.{
        .{ 0, 900 }, .{ 0.14, 420 },
    }, 0.8, &.{ .{ 0, 1 }, .{ 0.14, 0 } });
    return signal.bent(try matter.sum(gpa, &.{ .{ bodies, 0, 1 }, .{ air, 0, 0.6 } }), 1.6);
}

fn sends(gpa: Gpa, take: Deed) !Samples {
    const air = try matter.rush(gpa, take.seed, 0.24, &.{
        .{ 0, 420 }, .{ 0.07, 1300 }, .{ 0.24, 600 },
    }, 0.7, &.{ .{ 0, 0.3 }, .{ 0.06, 1 }, .{ 0.24, 0 } });
    const bodies = try matter.pieces(gpa, take.seed, 0.12, &.{
        .{ 0, 330 }, .{ 0.12, 60 },
    }, 900, 2600, 0.006, &.{ .{ 0, 1 }, .{ 0.12, 0.1 } });
    const arm = try matter.struck(gpa, 0.1, &.{ .{ 171, 1, 0.07 }, .{ 392, 0.7, 0.03 } }, 0.004);
    return signal.bent(try matter.sum(gpa, &.{
        .{ air, 0, 0.9 }, .{ bodies, 0, 0.7 }, .{ arm, 0, 0.6 },
    }), 1.5);
}

// all of it after you, nothing low in it
fn hunts(gpa: Gpa, take: Deed) !Samples {
    const all = try swarm(gpa, take.seed, .{
        .bees = 20,
        .long = loop_lead + loop_long,
        .hz = &.{.{ 0, 222 }},
        .apart = 0.09,
        .vol = &.{.{ 0, 1 }},
    });
    var low: signal.Filter = .{};
    for (all) |*sample| sample.* = low.next(sample.*, 210, 0.7).high;
    signal.level(all, 0.9);
    return signal.from_rest(signal.looped(all, loop_lead));
}

// seconds they need to know that they have lost you
const lost_lead = 0.4;

// where are you: one by one they spread, lower, no two together
fn spread(gpa: Gpa, take: Deed) !Samples {
    const hz = 196;
    return swarm(gpa, take.seed, .{
        .bees = 4,
        .long = lost_lead + loop_long,
        .hz = &.{ .{ 0, hz * 1.1 }, .{ 0.3, hz * 0.92 }, .{ lost_lead, hz * 0.9 } },
        .apart = 0.24,
        .vol = &.{ .{ 0, 1 }, .{ lost_lead, 0.55 } },
    });
}

// the head of it, then what goes on until they have a tone again
fn loses(gpa: Gpa, take: Deed) !Samples {
    return (try spread(gpa, take))[0..signal.samples_in(lost_lead)];
}

fn searches(gpa: Gpa, take: Deed) !Samples {
    return signal.looped(try spread(gpa, take), lost_lead);
}

// one tone again: that is the way home
fn returns(gpa: Gpa, take: Deed) !Samples {
    const all = try swarm(gpa, take.seed, .{
        .bees = 18,
        .long = loop_lead + loop_long,
        .hz = &.{.{ 0, 172 }},
        .apart = 0.05,
        .vol = &.{.{ 0, 1 }},
    });
    matter.muffle(all, &.{.{ 0, 3200 }});
    signal.level(all, 0.88);
    return signal.from_rest(signal.looped(all, loop_lead));
}

// down on him, one over the other, and his back closes over the tone
fn home(gpa: Gpa, take: Deed) !Samples {
    const long = 0.4;
    const all = try swarm(gpa, take.seed, .{
        .bees = 20,
        .long = long,
        .hz = &.{ .{ 0, 158 }, .{ long, 116 } },
        .apart = 0.08,
        .vol = &.{ .{ 0, 0.8 }, .{ 0.08, 1 }, .{ long, 0.1 } },
    });
    matter.muffle(all, &.{ .{ 0, 2800 }, .{ 0.18, 900 }, .{ long, 520 } });
    signal.level(all, 0.85);
    const feet = try matter.pieces(gpa, take.seed, 0.2, &.{
        .{ 0, 260 }, .{ 0.2, 30 },
    }, 700, 2100, 0.004, &.{ .{ 0, 1 }, .{ 0.2, 0.1 } });
    return matter.sum(gpa, &.{ .{ all, 0, 1 }, .{ feet, 0, 0.35 } });
}

// in your ears and through your sleeves
fn stings(gpa: Gpa, take: Deed) !Samples {
    const long = 0.42;
    const all = try swarm(gpa, take.seed, .{
        .bees = 16,
        .long = long,
        .hz = &.{ .{ 0, 262 }, .{ 0.07, 372 }, .{ long, 236 } },
        .apart = 0.16,
        .vol = &.{ .{ 0, 0.7 }, .{ 0.06, 1 }, .{ 0.18, 0.7 }, .{ long, 0 } },
    });
    const pricks = try matter.tear(gpa, take.seed, 0.14, 11, &.{
        .{ 1420, 1, 0.009 }, .{ 2630, 0.8, 0.005 },
    });
    return signal.bent(try matter.sum(gpa, &.{ .{ all, 0, 1 }, .{ pricks, 0, 0.5 } }), 1.8);
}

// comb: a hundred thin walls, then what was in them
fn gives(gpa: Gpa, take: Deed) !Samples {
    const back = try matter.struck(gpa, 0.13, &.{
        .{ 143, 1, 0.09 }, .{ 307, 1, 0.05 }, .{ 711, 0.7, 0.022 },
    }, 0.002);
    const walls = try matter.tear(gpa, take.seed, 0.13, 24 + 5 * take.gone, &.{
        .{ 402, 1, 0.024 }, .{ 893, 1, 0.014 }, .{ 1730, 0.8, 0.008 }, .{ 2900, 0.3, 0.004 },
    });
    const crumbs = try matter.pieces(gpa, take.seed + 1, 0.34, &.{
        .{ 0, 260 }, .{ 0.34, 20 },
    }, 620, 2500, 0.008, &.{ .{ 0, 1 }, .{ 0.34, 0.08 } });
    const lump = try matter.struck(gpa, 0.12, &.{ .{ 188, 1, 0.07 }, .{ 421, 0.8, 0.035 } }, 0.006);
    return signal.bent(try matter.sum(gpa, &.{
        .{ back, 0, 1.1 }, .{ walls, 0, 1.3 }, .{ crumbs, 0.1, 0.8 }, .{ lump, 0.4, 0.55 },
    }), 2.2);
}

// nobody is home: wax and what is under it
fn struck(gpa: Gpa, take: Deed) !Samples {
    const hide = try matter.struck(gpa, 0.16, &.{
        .{ 151, 1, 0.1 }, .{ 332, 1, 0.055 }, .{ 742, 0.7, 0.024 },
    }, 0.0022);
    const walls = try matter.tear(gpa, take.seed, 0.08, 9, &.{
        .{ 402, 1, 0.02 }, .{ 893, 1, 0.012 }, .{ 1730, 0.7, 0.007 },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ hide, 0, 1 }, .{ walls, 0.004, 0.8 },
    }), 1.7);
}

// it has no back any more: all of them at once, up and out over the field
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = 1.9;
    const all = try swarm(gpa, seed + 1, .{
        .bees = 34,
        .long = long,
        .hz = &.{ .{ 0, 176 }, .{ 0.22, 318 }, .{ 0.7, 270 }, .{ long, 214 } },
        .apart = 0.2,
        .vol = &.{ .{ 0, 0.5 }, .{ 0.12, 1 }, .{ 0.55, 0.62 }, .{ 1.1, 0.24 }, .{ long, 0 } },
    });
    matter.muffle(all, &.{ .{ 0, 6500 }, .{ 0.7, 4000 }, .{ long, 900 } });
    signal.level(all, 0.9);
    // wax first, all its walls; then his back
    const walls = try matter.pieces(gpa, seed + 2, 0.16, &.{
        .{ 0, 1100 }, .{ 0.16, 200 },
    }, 480, 2300, 0.012, &.{ .{ 0, 1 }, .{ 0.16, 0.2 } });
    const wax = try matter.struck(gpa, 0.16, &.{
        .{ 402, 1, 0.04 }, .{ 893, 1, 0.024 }, .{ 1730, 0.8, 0.012 },
    }, 0.0008);
    const chest = try matter.struck(gpa, 0.28, &.{
        .{ 97, 1, 0.18 }, .{ 214, 1, 0.1 }, .{ 468, 0.9, 0.05 }, .{ 1120, 0.6, 0.022 },
    }, 0.003);
    return signal.bent(try matter.sum(gpa, &.{
        .{ walls, 0, 1.4 }, .{ wax, 0, 1.1 }, .{ chest, 0.07, 1.4 }, .{ all, 0.02, 1.1 },
    }), 3);
}

// he goes over; two are left and look for him
fn falls(gpa: Gpa, take: Deed) !Samples {
    const trunk = try matter.struck(gpa, 0.2, &.{
        .{ 89, 1, 0.15 }, .{ 193, 1, 0.08 }, .{ 447, 0.7, 0.035 },
    }, 0.004);
    const turf = try matter.pieces(gpa, take.seed, 0.3, &.{
        .{ 0, 190 }, .{ 0.3, 14 },
    }, 380, 1800, 0.009, &.{ .{ 0, 1 }, .{ 0.3, 0.1 } });
    const two = try swarm(gpa, take.seed + 1, .{
        .bees = 2,
        .long = 0.5,
        .hz = &.{ .{ 0, 205 }, .{ 0.5, 168 } },
        .apart = 0.12,
        .vol = &.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ 0.5, 0 } },
    });
    return signal.bent(try matter.sum(gpa, &.{
        .{ trunk, 0, 1.2 }, .{ turf, 0.01, 0.6 }, .{ two, 0.3, 0.24 },
    }), 1.5);
}
