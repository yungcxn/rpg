//! the cursed swordsman's sounds as code, the thirst: his blade is a throat, at last it drinks him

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

// _1 to _3: the misses in the blade, for him on his knees how often it has had him; what a quicker
// one of them draws is shorter; it is over 0.27 s before its cut, that is the time to roll
pub const cursed_notice = Deed.made(notice, 0.42, 0.42, .{ .seed = 5 });
pub const cursed_step = Deed.made(step, 0.11, 0.15, .{ .seed = 7 });
pub const cursed_step_b = Deed.made(step, 0.11, 0.15, .{ .seed = 88 });
pub const cursed_winds_1 = Deed.made(winds, 0.3267, 0.5, .{ .seed = 14, .lasts = 0.2667 });
pub const cursed_winds_1_second = Deed.made(winds, 0.2933, 0.5, .{ .seed = 114, .lasts = 0.2333 });
pub const cursed_winds_1_third = Deed.made(winds, 0.26, 0.5, .{ .seed = 214, .lasts = 0.2 });
pub const cursed_winds_2 = Deed.made(winds, 0.22, 0.5, .{ .seed = 44, .gone = 1, .lasts = 0.16 });
pub const cursed_winds_2_second = Deed.made(winds, 0.1933, 0.5, .{
    .seed = 144,
    .gone = 1,
    .lasts = 0.1333,
});
pub const cursed_winds_2_third = Deed.made(winds, 0.1667, 0.5, .{
    .seed = 244,
    .gone = 1,
    .lasts = 0.1067,
});
pub const cursed_winds_3 = Deed.made(winds, 0.2156, 0.5, .{
    .seed = 68,
    .gone = 2,
    .lasts = 0.1556,
});
pub const cursed_winds_3_second = Deed.made(winds, 0.1933, 0.5, .{
    .seed = 168,
    .gone = 2,
    .lasts = 0.1333,
});
pub const cursed_winds_3_third = Deed.made(winds, 0.1711, 0.5, .{
    .seed = 268,
    .gone = 2,
    .lasts = 0.1111,
});
pub const cursed_cuts_1 = Deed.made(cuts, 0.15, 0.6, .{ .seed = 31 });
pub const cursed_cuts_1_b = Deed.made(cuts, 0.15, 0.6, .{ .seed = 166 });
pub const cursed_cuts_2 = Deed.made(cuts, 0.15, 0.68, .{ .seed = 58, .gone = 1 });
pub const cursed_cuts_2_b = Deed.made(cuts, 0.15, 0.68, .{ .seed = 191, .gone = 1 });
pub const cursed_cuts_3 = Deed.made(cuts, 0.15, 0.76, .{ .seed = 82, .gone = 2 });
pub const cursed_cuts_3_b = Deed.made(cuts, 0.15, 0.76, .{ .seed = 217, .gone = 2 });
pub const cursed_hungry_1 = Deed.made(hungry, 0.192, 0.6, .{ .seed = 32, .lasts = 0.05 });
pub const cursed_hungry_2 = Deed.made(hungry, 0.282, 0.68, .{
    .seed = 59,
    .gone = 1,
    .lasts = 0.1,
});
pub const cursed_hungry_3 = Deed.made(hungry, 0.343, 0.76, .{
    .seed = 83,
    .gone = 2,
    .lasts = 0.121,
});
pub const cursed_fed = Deed.made(fed, 0.442, 0.72, .{ .seed = 131 });
pub const cursed_fed_b = Deed.made(fed, 0.442, 0.72, .{ .seed = 140 });
pub const cursed_sips = Deed.made(sips, 0.24, 0.42, .{ .seed = 133 });
pub const cursed_turns = Deed.made(turns, 0.5, 0.62, .{ .seed = 84, .lasts = 0.5 });
pub const cursed_drinks_1 = Deed.made(drinks, 1.18681, 1.0, .{ .seed = 99, .lasts = 1.6 });
pub const cursed_drinks_2 = Deed.made(drinks, 1.25653, 1, .{
    .seed = 150,
    .gone = 1,
    .lasts = 1.6,
});
pub const cursed_drinks_3 = Deed.made(drinks, 1.32844, 1, .{
    .seed = 207,
    .gone = 2,
    .lasts = 1.6,
});
pub const cursed_death = Deed.made(death, 1.755, 1.0, .{ .seed = 229 });
pub const cursed_draws_1 = Deed.made(draws, 0.2, 0.5, .{ .seed = 240 });
pub const cursed_draws_2 = Deed.made(draws, 0.25, 0.5, .{ .seed = 241, .nth = 1 });
pub const cursed_draws_3 = Deed.made(draws, 0.3, 0.5, .{ .seed = 242, .nth = 2 });
pub const cursed_dry = Deed.made(dry, 0.4, 0.4, .{ .seed = 250 });
pub const cursed_crumbles = Deed.made(crumbles, 0.6, 0.5, .{ .seed = 255 });
pub const cursed_hat = Deed.made(hat, 0.12, 0.2, .{ .seed = 1 });

// air drawn through a wet slit in steel; `full` 0 to 3: the more it holds the less room, so higher
fn suck(gpa: Gpa, seed: u32, long: f32, full: f32, wet: f32, bend: Curve, vol: Curve) !Samples {
    const out = try signal.silence(gpa, long);
    var rng: Rng = .init(seed *% 48271 +% 29);
    var neck: signal.Filter = .{};
    var gullet: signal.Filter = .{};
    var slit: signal.Filter = .{};
    var steel: [3]signal.Mode = @splat(.{});
    var gate: f32 = 1;
    var aim: f32 = 1;
    var next: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (now >= next) {
            // spit lets go and closes again, never at one pace
            aim = if (aim > 0.5) 1 - wet else 1;
            next = now + 0.006 + 0.022 * signal.chance(&rng);
        }
        gate += (aim - gate) * 0.012;
        const air = signal.white(&rng) * gate * Throat.at(vol, now);
        const room = (310 + 95 * full) * Throat.at(bend, now);
        const deep = neck.next(air, room, 6).band * 3 + gullet.next(air, room * 2.63, 5).band * 1.3;
        var sings: f32 = 0;
        for (&steel, [_]f32{ 1130, 1874, 2790 }) |*mode, hz| sings += mode.next(air, hz, 0.09);
        sample.* = deep + slit.next(air, 2100, 1.4).band * 0.16 + sings * 0.03;
    }
    matter.muffle(out, &.{.{ 0, 4200 }});
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.006);
    return out;
}

// one draught, the slit closing on it; it is shut: now he comes; the fuller the narrower
fn winds(gpa: Gpa, take: Deed) !Samples {
    const held: f32 = @floatFromInt(take.gone);
    return matter.sum(gpa, &.{
        .{ try suck(gpa, take.seed, take.lasts, held, 0.2 + 0.25 * held, &.{
            .{ 0, 0.85 }, .{ take.lasts, 1.05 },
        }, &.{
            .{ 0, 0.1 }, .{ take.lasts, 1 },
        }), 0, 0.9 },
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 1130, 0.7, 0.03 }, .{ 1874, 1, 0.03 }, .{ 2790, 0.5, 0.015 },
        }, 0.0004), take.lasts, 0.6 },
    });
}

// it goes through the air with its mouth open
fn cuts(gpa: Gpa, take: Deed) !Samples {
    const held: f32 = @floatFromInt(take.gone);
    return suck(gpa, take.seed, 0.15, held, 0.15, &.{
        .{ 0, 0.8 }, .{ 0.05, 1.25 }, .{ 0.15, 0.8 },
    }, &.{ .{ 0, 0.3 }, .{ 0.045, 1 }, .{ 0.15, 0.2 } });
}

// and got only air: it is a moment until it shuts
fn hungry(gpa: Gpa, take: Deed) !Samples {
    const held: f32 = @floatFromInt(take.gone);
    return matter.sum(gpa, &.{
        .{ try shuts(gpa, take.seed, held), take.lasts, 1 + 0.12 * held },
    });
}

// blood at last: it goes into flesh, draws, and is shut
fn fed(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.tear(gpa, take.seed, 0.03, 6, &.{
            .{ 340, 1, 0.02 }, .{ 890, 0.8, 0.012 }, .{ 1874, 0.4, 0.03 },
        }), 0, 1 },
        .{ try suck(gpa, take.seed + 1, 0.2, 0, 0.75, &.{.{ 0, 0.8 }}, &.{
            .{ 0, 0.2 }, .{ 0.07, 1 }, .{ 0.2, 0.4 },
        }), 0.03, 0.8 },
        .{ try shuts(gpa, take.seed + 2, 2), 0.22, 0.9 },
    });
}

// three times nothing: it pulls and there is nothing, the steel draws in on itself
fn turns(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try suck(gpa, take.seed, take.lasts, 3, 0.95, &.{ .{ 0, 1 }, .{ take.lasts, 0.72 } }, &.{
            .{ 0, 0.3 }, .{ take.lasts * 0.95, 1 }, .{ take.lasts, 0 },
        }), 0, 0.8 },
        .{ try matter.grind(gpa, take.seed + 1, take.lasts, &.{
            .{ 0, 28 }, .{ take.lasts, 170 },
        }, 0.8, &.{
            .{ 1130, 1, 0.02 }, .{ 1874, 0.8, 0.015 }, .{ 2790, 0.4, 0.008 },
        }, &.{ .{ 0, 0.2 }, .{ take.lasts, 1 } }), 0, 0.35 },
    });
}

// into its own man; then long pulls, each slower: it has time
fn drinks(gpa: Gpa, take: Deed) !Samples {
    var parts: [12]Part = undefined;
    parts[0] = .{ try matter.tear(gpa, take.seed, 0.045, 9, &.{
        .{ 290, 1, 0.03 }, .{ 760, 0.9, 0.016 }, .{ 1874, 0.5, 0.05 },
    }), 0, 1.3 };
    var n: usize = 1;
    var place: f32 = 0.09;
    var pull: f32 = 0.17;
    // the emptier he is the longer it has to pull
    const slower = 1.2 + 0.08 * @as(f32, @floatFromInt(take.gone));
    while (place + pull + 0.1 < take.lasts and n + 2 <= parts.len) {
        const k: u32 = @intCast(n);
        parts[n] = .{ try suck(gpa, take.seed + k, pull, 0, 0.7, &.{
            .{ 0, 0.75 }, .{ pull, 1.05 },
        }, &.{ .{ 0, 0 }, .{ pull * 0.8, 1 }, .{ pull, 0 } }), place, 1.3 };
        parts[n + 1] = .{ try shuts(gpa, take.seed + k + 20, 0), place + pull, 0.8 };
        n += 2;
        place += pull + 0.14 * slower;
        pull *= slower;
    }
    return matter.sum(gpa, parts[0..n]);
}

// all he has in one draught, up to the dregs, then not a sound while it flies; it comes down on its
// point and stands
fn death(gpa: Gpa, take: Deed) !Samples {
    const all_he_has = try suck(gpa, take.seed, 0.72, 0, 0.45, &.{
        .{ 0, 0.7 }, .{ 0.72, 1.15 },
    }, &.{
        .{ 0, 0.6 }, .{ 0.3, 0.8 }, .{ 0.7, 1 }, .{ 0.72, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try shuts(gpa, take.seed + 1, 3), 0, 1 },
        .{ all_he_has, 0.02, 1 },
        .{ try shuts(gpa, take.seed + 3, 3), 0.73, 0.8 },
        .{ try matter.struck(gpa, 0.6, &.{
            .{ 262, 0.8, 0.2 },  .{ 611, 1, 0.4 }, .{ 1130, 0.9, 0.5 }, .{ 1874, 0.6, 0.35 },
            .{ 2790, 0.3, 0.2 },
        }, 0.0006), 1.155, 1.5 },
        .{ try matter.pieces(gpa, take.seed + 4, 0.2, &.{
            .{ 0, 130 }, .{ 0.2, 15 },
        }, 360, 1500, 0.01, &.{
            .{ 0, 1 }, .{ 0.2, 0.1 },
        }), 1.16, 0.7 },
    });
}

// the slit slams shut, steel on wet; what it took runs down dark inside
fn shuts(gpa: Gpa, seed: u32, full: f32) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 487, 1, 0.03 }, .{ 1130, 0.8, 0.05 }, .{ 1874, 0.6, 0.04 }, .{ 2790, 0.3, 0.02 },
        }, 0.0006), 0, 0.9 },
        .{ try matter.rush(gpa, seed, 0.13 + 0.04 * full, &.{
            .{ 0, 620 }, .{ 0.05, 390 }, .{ 0.13 + 0.04 * full, 230 },
        }, 1.3, &.{
            .{ 0, 0.3 }, .{ 0.03, 1 }, .{ 0.13 + 0.04 * full, 0 },
        }), 0.012, 0.5 + 0.15 * full },
    });
}

// a blow it was given is steel, as good as blood: one small swallow
fn sips(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try suck(gpa, take.seed, 0.1, 0, 0.7, &.{ .{ 0, 1.1 }, .{ 0.1, 0.8 } }, &.{
            .{ 0, 0.3 }, .{ 0.06, 1 }, .{ 0.1, 0.2 },
        }), 0, 0.9 },
        .{ try shuts(gpa, take.seed + 1, 0), 0.098, 0.6 },
    });
}

// it stands in what is left of him and draws, slower each time, and each time gets less
fn draws(gpa: Gpa, take: Deed) !Samples {
    const less: f32 = @floatFromInt(take.nth);
    const long = 0.2 + 0.05 * less;
    return matter.sum(gpa, &.{
        .{ try suck(gpa, take.seed, long, less, 0.8 - 0.3 * less, &.{
            .{ 0, 0.75 }, .{ long, 1.05 },
        }, &.{ .{ 0, 0 }, .{ long * 0.8, 1 }, .{ long, 0 } }), 0, 0.8 - 0.15 * less },
    });
}

// the last pull: not a drop, only air through steel
fn dry(gpa: Gpa, take: Deed) !Samples {
    const long = 0.4;
    return suck(gpa, take.seed, long, 3, 0, &.{ .{ 0, 1 }, .{ long, 1.3 } }, &.{
        .{ 0, 0.2 }, .{ 0.24, 1 }, .{ long, 0 },
    });
}

// what it left of him is dust and cloth
fn crumbles(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.pieces(gpa, take.seed, 0.6, &.{
            .{ 0, 120 }, .{ 0.6, 14 },
        }, 260, 900, 0.014, &.{
            .{ 0, 1 }, .{ 0.6, 0.2 },
        }), 0, 0.8 },
        .{ try matter.rush(gpa, take.seed + 1, 0.4, &.{ .{ 0, 1100 }, .{ 0.4, 380 } }, 0.8, &.{
            .{ 0, 0.3 }, .{ 0.05, 1 }, .{ 0.4, 0 },
        }), 0, 0.5 },
    });
}

// straw, on the blade it comes down on
fn hat(gpa: Gpa, _: Deed) !Samples {
    return matter.struck(gpa, 0.12, &.{
        .{ 320, 1, 0.02 }, .{ 1130, 0.5, 0.05 }, .{ 1874, 0.3, 0.03 },
    }, 0.003);
}

// straw soles, and nothing in the step: he goes where it pulls him
fn step(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.rush(gpa, take.seed, 0.11, &.{ .{ 0, 900 }, .{ 0.11, 420 } }, 0.9, &.{
            .{ 0, 0.5 }, .{ 0.02, 1 }, .{ 0.06, 0.4 }, .{ 0.11, 0 },
        }), 0, 0.8 },
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 178, 1, 0.03 }, .{ 402, 0.5, 0.014 },
        }, 0.004), 0, 0.5 },
    });
}

// it has smelled you: the slit opens a finger's breadth, draws once, and waits
fn notice(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 1130, 0.7, 0.03 }, .{ 1874, 1, 0.03 },
        }, 0.0006), 0, 0.4 },
        .{ try suck(gpa, take.seed, 0.36, 1, 0.1, &.{ .{ 0, 0.7 }, .{ 0.36, 1.12 } }, &.{
            .{ 0, 0 }, .{ 0.3, 1 }, .{ 0.35, 0.8 }, .{ 0.36, 0 },
        }), 0.02, 0.9 },
        .{ try matter.struck(gpa, 0.04, &.{
            .{ 1130, 1, 0.02 }, .{ 2790, 0.5, 0.01 },
        }, 0.0006), 0.38, 0.4 },
    });
}
