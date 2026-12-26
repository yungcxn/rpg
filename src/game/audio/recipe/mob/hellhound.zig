//! the hellhound's sounds as code, behind the door: a pack barks inside him, an open neck frees it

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

// gone: the necks shut by now; an open one is `ajar`
pub const hellhound_notice = Deed.made(notice, 0.73, 0.31, .{ .seed = 501 });
// over and over while he waits: they are never still but before he strikes
pub const hellhound_inside_1 = Deed.made(inside, 1.43972, 0.26, .{ .seed = 5, .lasts = 1.4 });
pub const hellhound_inside_1_b = Deed.made(inside, 1.43953, 0.26, .{ .seed = 45, .lasts = 1.4 });
pub const hellhound_inside_2 = Deed.made(inside, 1.46622, 0.26, .{
    .seed = 81,
    .gone = 1,
    .lasts = 1.4,
});
pub const hellhound_inside_2_b = Deed.made(inside, 1.39694, 0.26, .{
    .seed = 135,
    .gone = 1,
    .lasts = 1.4,
});
pub const hellhound_inside_3 = Deed.made(inside, 1.46834, 0.26, .{
    .seed = 201,
    .gone = 2,
    .lasts = 1.4,
});
pub const hellhound_inside_3_b = Deed.made(inside, 1.37972, 0.26, .{
    .seed = 241,
    .gone = 2,
    .lasts = 1.4,
});
pub const hellhound_outside_1 = Deed.made(outside, 1.23956, 0.31, .{ .seed = 62, .lasts = 1.4 });
pub const hellhound_outside_1_b = Deed.made(outside, 1.39353, 0.31, .{ .seed = 102, .lasts = 1.4 });
pub const hellhound_outside_2 = Deed.made(outside, 1.17022, 0.31, .{
    .seed = 169,
    .gone = 1,
    .lasts = 1.4,
});
pub const hellhound_outside_2_b = Deed.made(outside, 1.32944, 0.31, .{
    .seed = 129,
    .gone = 1,
    .lasts = 1.4,
});
pub const hellhound_outside_3 = Deed.made(outside, 1.38878, 0.31, .{
    .seed = 224,
    .gone = 2,
    .lasts = 1.4,
});
pub const hellhound_outside_3_b = Deed.made(outside, 1.35188, 0.31, .{
    .seed = 257,
    .gone = 2,
    .lasts = 1.4,
});
pub const hellhound_gapes = Deed.made(gapes, 0.176, 0.37, .{ .seed = 10 });
pub const hellhound_gapes_b = Deed.made(gapes, 0.176, 0.37, .{ .seed = 117 });
pub const hellhound_shoots = Deed.made(shoots, 0.22, 0.27, .{ .seed = 22 });
pub const hellhound_shoots_b = Deed.made(shoots, 0.22, 0.27, .{ .seed = 129 });
pub const hellhound_hop_1 = Deed.made(hop, 0.07, 0.20, .{ .seed = 32 });
pub const hellhound_hop_2 = Deed.made(hop, 0.07, 0.20, .{ .seed = 34, .nth = 1 });
pub const hellhound_hop_3 = Deed.made(hop, 0.07, 0.20, .{ .seed = 36, .nth = 2 });
pub const hellhound_hop_4 = Deed.made(hop, 0.07, 0.20, .{ .seed = 38, .nth = 3 });
pub const hellhound_drops = Deed.made(drops, 0.122, 0.27, .{ .seed = 511 });
pub const hellhound_squats = Deed.made(squats, 0.06, 0.20, .{ .seed = 151 });
pub const hellhound_snaps = Deed.made(snaps, 0.18, 0.32, .{ .seed = 160 });
pub const hellhound_snaps_b = Deed.made(snaps, 0.18, 0.32, .{ .seed = 214 });
pub const hellhound_bites = Deed.made(bites, 0.2, 0.32, .{ .seed = 521 });
pub const hellhound_split = Deed.made(split, 0.19, 0.31, .{ .seed = 531 });
pub const hellhound_clinks = Deed.made(clinks, 0.19, 0.26, .{ .seed = 541 });
pub const hellhound_coils = Deed.made(coils, 0.31, 0.31, .{ .seed = 60 });
pub const hellhound_coils_b = Deed.made(coils, 0.31, 0.31, .{ .seed = 66 });
pub const hellhound_coils_ajar = Deed.made(coils, 0.31, 0.31, .{ .seed = 39, .nth = ajar });
pub const hellhound_coils_ajar_b = Deed.made(coils, 0.31, 0.31, .{ .seed = 202, .nth = ajar });
pub const hellhound_leaps = Deed.made(leaps, 0.41, 0.36, .{ .seed = 80 });
pub const hellhound_leaps_b = Deed.made(leaps, 0.41, 0.36, .{ .seed = 90 });
pub const hellhound_leaps_ajar = Deed.made(leaps, 0.41, 0.36, .{ .seed = 215, .nth = ajar });
pub const hellhound_leaps_ajar_b = Deed.made(leaps, 0.41, 0.36, .{ .seed = 230, .nth = ajar });
pub const hellhound_lands = Deed.made(lands, 0.338, 0.48, .{ .seed = 95 });
pub const hellhound_lands_b = Deed.made(lands, 0.338, 0.48, .{ .seed = 217 });
pub const hellhound_buds = Deed.made(buds, 0.28, 0.25, .{ .seed = 551 });
pub const hellhound_seared_1 = Deed.made(seared, 0.42, 0.62, .{ .seed = 41, .gone = 1 });
pub const hellhound_seared_2 = Deed.made(seared, 0.42, 0.62, .{ .seed = 161, .gone = 2 });
pub const hellhound_seared_3 = Deed.made(seared, 0.42, 0.62, .{ .seed = 243, .gone = 3 });
pub const hellhound_swells = Deed.made(swells, 0.68759, 0.34, .{ .seed = 243, .lasts = 0.66 });
pub const hellhound_death = Deed.made(death, 1.49978, 0.62, .{ .seed = 284 });
pub const hellhound_scorch = Deed.made(scorch, 0.13, 0.10, .{ .seed = 296 });

const ajar = 1;

// five of them: the hz they bark at and how long their muzzles are
const Dog = struct { hz: f32, long: f32, hoarse: f32 };
const pack = [_]Dog{
    .{ .hz = 186, .long = 0.29, .hoarse = 0.3 },
    .{ .hz = 268, .long = 0.23, .hoarse = 0.22 },
    .{ .hz = 159, .long = 0.33, .hoarse = 0.42 },
    .{ .hz = 341, .long = 0.19, .hoarse = 0.16 },
    .{ .hz = 227, .long = 0.26, .hoarse = 0.36 },
};

// one bark: slammed open, up, down, the jaw shut on it
fn bark(gpa: Gpa, seed: u32, which: usize, long: f32) !Samples {
    const dog = pack[which % pack.len];
    const high = dog.hz * (0.95 + 0.012 * @as(f32, @floatFromInt(seed % 9)));
    const voice: Throat = .{
        .seconds = long,
        .length = dog.long,
        .seed = seed,
        .hz = &.{
            .{ 0, high * 0.75 },    .{ long * 0.22, high * 1.32 }, .{ long * 0.6, high * 1.05 },
            .{ long, high * 0.62 },
        },
        .vol = &.{ .{ 0, 0.2 }, .{ long * 0.1, 1 }, .{ long * 0.5, 0.75 }, .{ long, 0 } },
        .press = &.{.{ 0, 0.95 }},
        .open = &.{ .{ 0, 0.1 }, .{ long * 0.25, 1 }, .{ long * 0.6, 0.7 }, .{ long, 0.08 } },
        .hump = &.{.{ 0, 0.55 }},
        .tight = &.{.{ 0, 0.35 }},
        .breath = &.{.{ 0, 0.3 }},
        .sub = &.{.{ 0, dog.hoarse }},
        .wild = &.{.{ 0, dog.hoarse }},
        .chest = 0.35,
        .drive = 1.4,
        .bright = 3400,
    };
    return voice.render(gpa);
}

const most_barks = 40;

// they bark at each other, twice and once and thrice, never all at one pace; `loud` how it goes on
fn barks(gpa: Gpa, seed: u32, dogs: usize, long: f32, loud: Curve) !Samples {
    var parts: [most_barks]Part = undefined;
    var n: usize = 0;
    var rng: Rng = .init(seed *% 1181 +% 23);
    for (0..dogs) |which| {
        const later: f32 = @floatFromInt(which);
        var from: f32 = 0.11 * later * signal.chance(&rng) + 0.03 * later;
        while (from + 0.12 < long and n < parts.len) {
            const times: usize = 1 + @as(usize, @intFromFloat(signal.chance(&rng) * 2.9));
            for (0..times) |_| {
                const lasts = 0.11 + 0.07 * signal.chance(&rng);
                if (from + lasts > long or n == parts.len) break;
                const one = try bark(gpa, seed + @as(u32, @intCast(n)) * 7, which, lasts);
                const share = 0.55 + 0.4 * signal.chance(&rng);
                parts[n] = .{ one, from, Throat.at(loud, from) * share };
                n += 1;
                from += lasts + 0.03 + 0.06 * signal.chance(&rng);
            }
            from += 0.12 + 0.3 * signal.chance(&rng);
        }
    }
    return matter.sum(gpa, parts[0..n]);
}

// a body against the inside of his ribs
fn door(gpa: Gpa, seed: u32, hard: f32) !Samples {
    const off = 1 + 0.05 * @as(f32, @floatFromInt(seed % 4));
    const scratch = try matter.pieces(gpa, seed, 0.09, &.{.{ 0, 110 }}, 260, 900, 0.012, &.{
        .{ 0, 1 }, .{ 0.09, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &.{
            .{ 116 * off, 1, 0.1 }, .{ 203 * off, 0.9, 0.06 }, .{ 447 * off, 0.5, 0.03 },
        }, 0.005), 0, hard },
        .{ scratch, 0.006, hard * 0.4 },
    });
}

// through hide and fat, in a room as big as a barrel; the fewer ways out, the more of them scratch
fn inside(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const heard = try barks(gpa, take.seed, 3 + take.gone, long, &.{.{ 0, 1 }});
    matter.muffle(heard, &.{.{ 0, 560 }});
    signal.level(heard, 0.9);
    const presses = 0.15 * @as(f32, @floatFromInt(take.gone));
    return matter.sum(gpa, &.{
        .{ try matter.hollow(gpa, heard, 0.8, 0.45, 0.1), 0, 0.9 },
        .{ try door(gpa, take.seed, 0.5 + presses), long * 0.37, 0.7 },
        .{ try door(gpa, take.seed + 1, 0.4 + presses), long * 0.71, 0.7 },
    });
}

fn outside(gpa: Gpa, take: Deed) !Samples {
    const long = take.lasts;
    const out = try barks(gpa, take.seed, 3 + take.gone, long, &.{ .{ 0, 1 }, .{ long, 0.7 } });
    return signal.scaled(out, 0.9);
}

// the biggest has heard somebody; then all of them have
fn notice(gpa: Gpa, take: Deed) !Samples {
    const all = try barks(gpa, take.seed, 4, 0.42, &.{ .{ 0, 0.5 }, .{ 0.42, 1 } });
    const both = try matter.sum(gpa, &.{
        .{ try bark(gpa, take.seed + 1, 2, 0.17), 0, 0.9 }, .{ all, 0.26, 0.9 },
    });
    matter.muffle(both, &.{ .{ 0, 480 }, .{ 0.7, 900 } });
    signal.level(both, 0.9);
    return matter.sum(gpa, &.{
        .{ both, 0, 1 }, .{ try door(gpa, take.seed + 2, 0.8), 0.6, 0.7 },
    });
}

// seconds the latch is worked: then what is left to the shot is the time to roll
const latches = 0.126;

// inside they have heard it too: all still, claws on the latch of a jaw
fn gapes(gpa: Gpa, take: Deed) !Samples {
    const latch = [_]matter.Mode{ .{ 389, 1, 0.03 }, .{ 962, 0.9, 0.018 }, .{ 2130, 0.4, 0.009 } };
    const claws = try matter.grind(gpa, take.seed, latches, &.{
        .{ 0, 64 }, .{ latches, 190 },
    }, 0.7, &latch, &.{ .{ 0, 0.4 }, .{ latches, 1 } });
    return matter.sum(gpa, &.{
        .{ claws, 0, 0.8 }, .{ try matter.struck(gpa, 0.06, &latch, 0.0012), latches - 0.01, 0.9 },
    });
}

// the door flies open and the first of them is through it
fn shoots(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try door(gpa, seed, 1), 0, 1 },
        .{ try matter.tear(gpa, seed + 1, 0.05, 8, &.{
            .{ 317, 1, 0.03 }, .{ 768, 0.9, 0.02 }, .{ 1890, 0.6, 0.01 },
        }), 0, 0.9 },
        .{ try bark(gpa, seed + 2, 2, 0.2), 0.02, 1 },
        .{ try bark(gpa, seed + 3, 1, 0.16), 0.06, 0.7 },
    }), 1.6);
}

// the head out there is only meat: they call it from in there, it says nothing
fn hop(gpa: Gpa, take: Deed) !Samples {
    const hz = 188 + 14 * @as(f32, @floatFromInt(take.nth));
    const turf = try matter.pieces(gpa, take.seed, 0.06, &.{.{ 0, 120 }}, 600, 2400, 0.005, &.{
        .{ 0, 1 }, .{ 0.06, 0 },
    });
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.07, &.{
            .{ hz, 1, 0.045 }, .{ 503, 0.8, 0.026 }, .{ 1210, 0.4, 0.012 },
        }, 0.0022), 0, 0.9 },
        .{ turf, 0.006, 0.6 },
    });
}

// it comes down after its flight, heavier than any hop, and the jaw knocks shut
fn drops(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 124, 1, 0.08 }, .{ 311, 0.8, 0.04 }, .{ 870, 0.5, 0.018 },
        }, 0.003), 0, 1 },
        .{ try hop(gpa, .{ .seed = take.seed }), 0.052, 0.5 },
    });
}

fn squats(gpa: Gpa, take: Deed) !Samples {
    return matter.grind(gpa, take.seed, 0.06, &.{ .{ 0, 110 }, .{ 0.06, 170 } }, 0.5, &.{
        .{ 612, 1, 0.02 }, .{ 1470, 0.7, 0.012 },
    }, &.{ .{ 0, 0.5 }, .{ 0.06, 1 } });
}

const jaw = [_]matter.Mode{
    .{ 331, 1, 0.05 }, .{ 877, 1, 0.03 }, .{ 1660, 0.8, 0.016 }, .{ 2890, 0.4, 0.008 },
};

fn snaps(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try bark(gpa, take.seed, 2, 0.1), 0, 0.5 },
        .{ try matter.struck(gpa, 0.09, &jaw, 0.0007), 0.09, 1.1 },
        .{ try matter.struck(gpa, 0.05, &.{
            .{ 1120, 1, 0.012 }, .{ 2410, 0.7, 0.008 },
        }, 0.0005), 0.101, 0.6 },
    }), 1.4);
}

// this time there is something between the teeth
fn bites(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.09, &jaw, 0.0016), 0, 1 },
        .{ try matter.tear(gpa, take.seed, 0.07, 6, &.{
            .{ 287, 1, 0.03 }, .{ 690, 0.8, 0.016 }, .{ 1540, 0.4, 0.008 },
        }), 0.01, 0.7 },
    }), 1.5);
}

// a blade through a head with nobody in it: skull, then the halves
fn split(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, take.seed, 0.08, 6500, 1200, 0.2), 0, 0.7 },
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 268, 1, 0.06 }, .{ 716, 1, 0.035 }, .{ 1830, 0.6, 0.014 },
        }, 0.0008), 0, 1 },
        .{ try hop(gpa, .{ .seed = take.seed, .nth = 0 }), 0.07, 0.4 },
        .{ try hop(gpa, .{ .seed = take.seed + 1, .nth = 3 }), 0.12, 0.3 },
    }), 1.4);
}

// a blade on his hide: it does not go in, and one in there answers it
fn clinks(gpa: Gpa, take: Deed) !Samples {
    const answers = try bark(gpa, take.seed, 4, 0.13);
    matter.muffle(answers, &.{.{ 0, 620 }});
    signal.level(answers, 0.9);
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.1, &.{
            .{ 176, 1, 0.06 }, .{ 489, 0.9, 0.035 }, .{ 1320, 0.5, 0.012 },
        }, 0.0014), 0, 1 },
        .{ answers, 0.06, 0.55 },
    });
}

// seconds until all of him is still before a leap: then it is the time to roll
const crouches = 0.23;

// one bark from the biggest, very near the hide; the rest are still at once
fn coils(gpa: Gpa, take: Deed) !Samples {
    const word = try bark(gpa, take.seed, 2, 0.16);
    if (take.nth != ajar) matter.muffle(word, &.{.{ 0, 900 }});
    signal.level(word, 0.9);
    return matter.sum(gpa, &.{
        .{ word, 0, 0.95 }, .{ try door(gpa, take.seed + 1, 0.8), crouches - 0.05, 0.75 },
    });
}

// all of them the way he goes; the throats that are left are doors ajar
fn leaps(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    var parts: [7]Part = undefined;
    const places = [_]f32{ 0, 0.03, 0.012, 0.17, 0.21 };
    for (parts[0..5], places, [_]usize{ 2, 4, 0, 1, 2 }, 0..) |*part, from, which, k| {
        const one = try bark(gpa, seed + @as(u32, @intCast(k)) * 3, which, 0.2);
        part.* = .{ one, from, if (k < 3) 0.9 else 0.6 };
    }
    parts[5] = .{ try door(gpa, seed + 20, 1), 0, 0.8 };
    parts[6] = .{ try matter.rush(gpa, seed + 21, 0.1, &.{ .{ 0, 800 }, .{ 0.1, 400 } }, 0.8, &.{
        .{ 0, 1 }, .{ 0.1, 0 },
    }), 0, 0.5 };
    const all = try matter.sum(gpa, &parts);
    if (take.nth != ajar) matter.muffle(all, &.{ .{ 0, 2600 }, .{ 0.4, 1100 } });
    return signal.bent(all, 1.8);
}

// he stands and they do not yet: one after the other they are thrown against the wall
fn lands(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const yell = try bark(gpa, seed + 9, 3, 0.12);
    matter.muffle(yell, &.{.{ 0, 800 }});
    signal.level(yell, 0.9);
    const turf = try matter.pieces(gpa, seed, 0.12, &.{
        .{ 0, 170 }, .{ 0.12, 40 },
    }, 500, 1900, 0.006, &.{ .{ 0, 1 }, .{ 0.12, 0.1 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &.{
            .{ 91, 1, 0.1 }, .{ 192, 0.9, 0.06 }, .{ 508, 0.7, 0.03 }, .{ 1130, 0.3, 0.014 },
        }, 0.0025), 0, 1 },
        .{ turf, 0, 0.6 },
        .{ try door(gpa, seed + 1, 0.9), 0.066, 0.8 },
        .{ try door(gpa, seed + 2, 0.7), 0.117, 0.7 },
        .{ try door(gpa, seed + 3, 0.8), 0.208, 0.7 },
        .{ yell, 0.13, 0.55 },
    }), 1.5);
}

// skin grows over the way out while they still bark through it
fn buds(gpa: Gpa, take: Deed) !Samples {
    const behind = try barks(gpa, take.seed, 3, 0.36, &.{.{ 0, 1 }});
    matter.muffle(behind, &.{ .{ 0, 2600 }, .{ 0.2, 900 }, .{ 0.36, 460 } });
    return matter.sum(gpa, &.{
        .{ behind, 0, 0.7 },
        .{ try matter.grind(gpa, take.seed + 1, 0.24, &.{ .{ 0, 46 }, .{ 0.24, 130 } }, 0.8, &.{
            .{ 268, 1, 0.03 }, .{ 655, 0.7, 0.016 }, .{ 1380, 0.4, 0.008 },
        }, &.{ .{ 0, 0.3 }, .{ 0.2, 1 }, .{ 0.24, 0 } }), 0.04, 0.8 },
    });
}

// slammed on them in the middle of a bark: from here on it is dull, and it scratches
fn seared(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const n: f32 = @floatFromInt(take.gone);
    const heavy = [_]matter.Mode{
        .{ 214, 1, 0.13 + 0.03 * n }, .{ 367, 1, 0.09 },     .{ 742, 1, 0.05 },
        .{ 1510, 0.8, 0.026 },        .{ 2740, 0.4, 0.012 },
    };
    const cut = try barks(gpa, seed, 4, 0.42, &.{.{ 0, 1 }});
    matter.muffle(cut, &.{ .{ 0, 4200 }, .{ 0.02, 3600 }, .{ 0.035, 430 }, .{ 0.42, 340 } });
    const shakes = 0.12 + 0.05 * n;
    const frame = try matter.grind(gpa, seed + 6, shakes, &.{
        .{ 0, 150 }, .{ shakes, 95 },
    }, 0.7, &.{
        .{ 331, 1, 0.03 }, .{ 764, 0.8, 0.018 }, .{ 1420, 0.5, 0.01 },
    }, &.{ .{ 0, 1 }, .{ shakes, 0 } });
    const wind = 0.15 + 0.04 * n;
    const shut_out = try matter.rush(gpa, seed + 7, wind, &.{
        .{ 0, 900 }, .{ wind, 380 },
    }, 0.7, &.{
        .{ 0, 1 }, .{ wind, 0 },
    });
    const bar = try matter.struck(gpa, 0.12, &.{
        .{ 498, 1, 0.07 }, .{ 1240, 0.9, 0.04 }, .{ 2210, 0.6, 0.02 },
    }, 0.0008);
    const scratches = try matter.grind(gpa, seed + 3, 0.16, &.{
        .{ 0, 120 }, .{ 0.16, 90 },
    }, 0.8, &.{
        .{ 420, 1, 0.012 }, .{ 990, 0.6, 0.008 },
    }, &.{ .{ 0, 1 }, .{ 0.16, 0 } });
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.26, &heavy, 0.0009), 0.012, 1.5 + 0.2 * n },
        .{ try matter.blast(gpa, seed + 2, 0.12, 7500, 1300, 0.3), 0.012, 1.1 + 0.2 * n },
        .{ cut, 0, 0.45 },
        .{ frame, 0.016, 1.1 },
        .{ shut_out, 0.012, 0.9 },
        .{ bar, 0.105 + 0.012 * n, 0.9 },
        .{ scratches, 0.26, 0.3 },
    }), 2.6);
}

// no door left: they throw themselves at the walls, each time more of them, and it bends
fn swells(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const long = take.lasts;
    const all = try barks(gpa, seed, 5, long, &.{ .{ 0, 0.5 }, .{ long, 1 } });
    matter.muffle(all, &.{ .{ 0, 480 }, .{ long * 0.7, 700 }, .{ long, 1300 } });
    signal.level(all, 0.9);
    const places = [_]f32{ 0.05, 0.31, 0.38, 0.62, 0.79, 0.86 };
    var parts: [places.len + 2]Part = undefined;
    parts[0] = .{ all, 0, 0.7 };
    parts[1] = .{ try matter.tear(gpa, seed + 9, long * 0.3, 7, &.{
        .{ 251, 1, 0.05 }, .{ 640, 0.7, 0.025 },
    }), long * 0.56, 0.5 };
    for (places, parts[2..], 0..) |place, *part, k| {
        const hard = 0.5 + 0.09 * @as(f32, @floatFromInt(k));
        const thrown = try door(gpa, seed + @as(u32, @intCast(k)), hard);
        part.* = .{ thrown, (long - 0.05) * place, 0.9 };
    }
    return signal.bent(try matter.sum(gpa, &parts), 1.5);
}

// it breaks out of him, all of it at once, and runs, and is over the hill
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const wall = [_]matter.Mode{
        .{ 104, 1, 0.2 }, .{ 238, 1, 0.12 }, .{ 571, 0.8, 0.06 }, .{ 1330, 0.5, 0.03 },
    };
    const runs = try barks(gpa, seed + 3, 5, 1.55, &.{
        .{ 0, 1 }, .{ 0.3, 0.9 }, .{ 1, 0.3 }, .{ 1.55, 0.09 },
    });
    matter.muffle(runs, &.{ .{ 0, 6000 }, .{ 0.35, 4200 }, .{ 1.0, 1500 }, .{ 1.55, 700 } });
    var parts: [pack.len + 4]Part = undefined;
    parts[0] = .{ try matter.tear(gpa, seed, 0.07, 10, &wall), 0, 0.9 };
    parts[1] = .{ try matter.struck(gpa, 0.3, &wall, 0.002), 0.012, 1.2 };
    parts[2] = .{ try matter.blast(gpa, seed + 1, 0.4, 9500, 600, 0.35), 0.006, 1.2 };
    parts[3] = .{ runs, 0.03, 0.95 };
    for (parts[4..], 0..) |*part, which| {
        const one = try bark(gpa, seed + 30 + @as(u32, @intCast(which)), which, 0.24);
        part.* = .{ one, 0.012 + 0.021 * @as(f32, @floatFromInt(which)), 0.75 };
    }
    return signal.bent(try matter.sum(gpa, &parts), 2);
}

fn scorch(gpa: Gpa, take: Deed) !Samples {
    return door(gpa, take.seed, 0.6);
}
