//! the imps' sounds as code, the whisper: only who holds the fire speaks, all say the word

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Part = matter.Part;

// _1 to _3, nth: which of the pack speaks, each has his own head
pub const imp_notice = Deed.made(notice, 0.5, 0.34, .{ .seed = 601 });
pub const imp_hop_1 = Deed.made(hop, 0.034, 0.13, .{ .seed = 120, .nth = 1 });
pub const imp_hop_2 = Deed.made(hop, 0.034, 0.13, .{ .seed = 36, .nth = 2 });
pub const imp_hop_3 = Deed.made(hop, 0.034, 0.13, .{ .seed = 52, .nth = 3 });
pub const imp_lights_1 = Deed.made(lights, 0.53928, 0.30, .{ .seed = 10 });
pub const imp_lights_2 = Deed.made(lights, 0.59425, 0.30, .{ .seed = 223, .nth = 1 });
pub const imp_lights_3 = Deed.made(lights, 0.52281, 0.30, .{ .seed = 230, .nth = 2 });
// what he tells the fire, over and over while it is with him: a, b while it goes on to a mate, then
// the last before it is thrown
pub const imp_talk_1_a = Deed.made(talks, 0.47, 0.42, .{ .seed = 84 });
pub const imp_talk_1_b = Deed.made(talks, 0.47, 0.42, .{ .seed = 243 });
pub const imp_talk_1_last = Deed.made(talks, 0.41703, 0.42, .{ .seed = 253 });
pub const imp_talk_2_a = Deed.made(talks, 0.34891, 0.42, .{ .seed = 29, .nth = 1 });
pub const imp_talk_2_b = Deed.made(talks, 0.38406, 0.42, .{ .seed = 180, .nth = 1 });
pub const imp_talk_2_last = Deed.made(talks, 0.46028, 0.42, .{ .seed = 191, .nth = 1 });
pub const imp_talk_3_a = Deed.made(talks, 0.47, 0.42, .{ .seed = 52, .nth = 2 });
pub const imp_talk_3_b = Deed.made(talks, 0.47, 0.42, .{ .seed = 207, .nth = 2 });
pub const imp_talk_3_last = Deed.made(talks, 0.45725, 0.42, .{ .seed = 218, .nth = 2 });
pub const imp_calls_1 = Deed.made(calls, 0.17, 0.40, .{ .seed = 33 });
pub const imp_calls_2 = Deed.made(calls, 0.17, 0.40, .{ .seed = 34, .nth = 1 });
pub const imp_calls_3 = Deed.made(calls, 0.17, 0.40, .{ .seed = 66, .nth = 2 });
pub const imp_tossed_1 = Deed.made(tossed, 0.2, 0.31, .{ .seed = 41 });
pub const imp_tossed_2 = Deed.made(tossed, 0.2, 0.31, .{ .seed = 39, .nth = 1 });
pub const imp_tossed_3 = Deed.made(tossed, 0.2, 0.31, .{ .seed = 72, .nth = 2 });
// by how many of them can still say it
pub const imp_winds_1 = Deed.made(winds, 0.197, 0.24, .{ .seed = 253, .nth = 1 });
pub const imp_winds_2 = Deed.made(winds, 0.204, 0.24, .{ .seed = 160, .nth = 2 });
pub const imp_winds_3 = Deed.made(winds, 0.211, 0.24, .{ .seed = 98, .nth = 3 });
pub const imp_winds_3_b = Deed.made(winds, 0.211, 0.24, .{ .seed = 108, .nth = 3 });
pub const imp_throws_1 = Deed.made(throws, 0.28, 0.38, .{ .seed = 112 });
pub const imp_throws_2 = Deed.made(throws, 0.28, 0.38, .{ .seed = 137, .nth = 1 });
pub const imp_throws_3 = Deed.made(throws, 0.28, 0.38, .{ .seed = 143, .nth = 2 });
pub const imp_sent = Deed.made(sent, 0.2, 0.64, .{ .seed = 145 });
pub const imp_sent_b = Deed.made(sent, 0.2, 0.64, .{ .seed = 611 });
pub const imp_bats = Deed.made(bats, 0.2, 0.40, .{ .seed = 621, .nth = 1 });
pub const imp_coal = Deed.made(coal, 0.23, 0.27, .{ .seed = 122 });
pub const imp_coal_b = Deed.made(coal, 0.23, 0.27, .{ .seed = 157 });
pub const imp_taunts_1 = Deed.made(taunts, 0.404, 0.37, .{ .seed = 631 });
pub const imp_taunts_2 = Deed.made(taunts, 0.404, 0.37, .{ .seed = 641, .nth = 1 });
pub const imp_taunts_3 = Deed.made(taunts, 0.404, 0.37, .{ .seed = 651, .nth = 2 });
pub const imp_slips = Deed.made(slips, 0.09, 0.24, .{ .seed = 661 });
pub const imp_burst_1 = Deed.made(burst, 0.75, 0.64, .{ .seed = 157 });
pub const imp_burst_2 = Deed.made(burst, 0.75, 0.64, .{ .seed = 184, .nth = 1 });
pub const imp_burst_3 = Deed.made(burst, 0.75, 0.64, .{ .seed = 210, .nth = 2 });
pub const imp_sits = Deed.made(sits, 0.155, 0.23, .{ .seed = 671 });
pub const imp_death = Deed.made(death, 1.5, 0.67, .{ .seed = 262 });

// the rooms of a mouth: three of them a vowel
const vowels = [_][3]f32{
    .{ 760, 1290, 2700 }, .{ 410, 2050, 2750 }, .{ 480, 880, 2550 },
    .{ 300, 2300, 3050 }, .{ 600, 1050, 2650 }, .{ 540, 1700, 2600 },
};
const Start = enum { s, t, k, sh, h };
// how small the heads are
const heads = [_]f32{ 1.08, 1.32, 1.18 };

// how a syllable starts: seconds before the mouth opens, the hz of it, how hard
const Front = struct { lead: f32, hz: f32, hard: f32 };
const fronts = std.EnumArray(Start, Front).init(.{
    .s = .{ .lead = 0.045, .hz = 5600, .hard = 0.55 },
    .sh = .{ .lead = 0.045, .hz = 2900, .hard = 0.55 },
    .t = .{ .lead = 0.014, .hz = 4300, .hard = 1.5 },
    .k = .{ .lead = 0.014, .hz = 1900, .hard = 1.5 },
    .h = .{ .lead = 0.004, .hz = 1200, .hard = 0.3 },
});

const Syllable = struct { usize, f32, Start, usize, usize };

// one syllable without a voice, `of` who, seconds, its start, the vowel, the one it runs into
fn syllable(gpa: Gpa, seed: u32, of: Syllable) !Samples {
    const who, const long, const start, const from, const to = of;
    const out = try signal.silence(gpa, long);
    const size = heads[who];
    const front = fronts.get(start);
    const lead = front.lead;
    var rng: Rng = .init(seed *% 30011 +% 71);
    var rooms: [3]signal.Filter = @splat(.{});
    var teeth: signal.Filter = .{};
    var chest: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const share = now / long;
        const air = signal.white(&rng);
        const vowel = Throat.at(&.{
            .{ lead * 0.6, 0 }, .{ lead + 0.02, 1 }, .{ long * 0.6, 0.75 }, .{ long, 0 },
        }, now);
        var mouth: f32 = 0;
        for (&rooms, vowels[from], vowels[to], [_]f32{ 1, 0.85, 0.35 }) |*room, a, b, loud| {
            mouth += room.next(air, (a + (b - a) * share) * size, 6).band * loud;
        }
        const low = chest.next(air, 260 * size, 1.5).band * 0.22;
        const hiss = teeth.next(air, front.hz, 1.6).band * Throat.at(&.{
            .{ 0, 0.3 }, .{ lead * 0.4, 1 }, .{ lead, 0.8 }, .{ lead + 0.016, 0 },
        }, now);
        sample.* = (mouth * 2.2 + low) * vowel + hiss * front.hard;
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.012);
    return out;
}

const most_syllables = 24;

// fast, uneven, words of one to three beats with a gap where he listens
fn talk(gpa: Gpa, seed: u32, who: usize, long: f32, eager: f32) !Samples {
    var parts: [most_syllables]Part = undefined;
    var n: usize = 0;
    var rng: Rng = .init(seed *% 6151 +% 5);
    var from: f32 = 0;
    var word: usize = 2;
    while (from < long - 0.05 and n < parts.len) {
        const lasts = @min(0.075 + 0.06 * signal.chance(&rng), long - from);
        const start: Start = @fromBackingInt(@intCast(rng.next() % 5));
        const a = rng.next() % vowels.len;
        const b = rng.next() % vowels.len;
        const one = try syllable(gpa, seed + @as(u32, @intCast(n)) * 11, .{
            who, lasts, start, a, b,
        });
        parts[n] = .{ one, from, (0.55 + 0.4 * signal.chance(&rng)) * eager };
        n += 1;
        word -= 1;
        from += lasts * 0.96;
        if (word == 0) {
            word = 1 + rng.next() % 3;
            from += 0.035 + 0.08 * signal.chance(&rng) / eager;
        }
    }
    return matter.sum(gpa, parts[0..n]);
}

// under his breath while his hands make it
fn lights(gpa: Gpa, take: Deed) !Samples {
    return talk(gpa, take.seed, take.nth, 0.62, 0.45);
}

fn talks(gpa: Gpa, take: Deed) !Samples {
    return talk(gpa, take.seed, take.nth, 0.47, 1);
}

// one has seen you and says so; the other two ask
fn notice(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    return matter.sum(gpa, &.{
        .{ try syllable(gpa, seed, .{ 0, 0.16, .sh, 3, 1 }), 0, 0.9 },
        .{ try syllable(gpa, seed + 1, .{ 1, 0.11, .h, 0, 2 }), 0.21, 0.55 },
        .{ try syllable(gpa, seed + 2, .{ 2, 0.15, .t, 4, 0 }), 0.35, 0.8 },
    });
}

// he calls the one who shall have it: one long beat over the clearing
fn calls(gpa: Gpa, take: Deed) !Samples {
    const from = take.seed % 3;
    return syllable(gpa, take.seed, .{
        take.nth, 0.17, .h, from, (take.seed + 2) % vowels.len,
    });
}

// his word stays on the fire and leaves with it
fn tossed(gpa: Gpa, take: Deed) !Samples {
    const long = 0.2;
    const word = try syllable(gpa, take.seed, .{ take.nth, long, .s, 3, 1 });
    for (word, 0..) |*sample, i| {
        sample.* *= Throat.at(&.{ .{ 0, 1 }, .{ long, 0.1 } }, signal.seconds_at(i));
    }
    return word;
}

// air round a flame
fn flicks(gpa: Gpa, seed: u32, long: f32) !Samples {
    return matter.rush(gpa, seed, long, &.{
        .{ 0, 700 }, .{ long * 0.5, 1400 }, .{ long, 900 },
    }, 0.8, &.{ .{ 0, 0.3 }, .{ long * 0.3, 1 }, .{ long, 0 } });
}

// seconds the word lasts: what is left to the throw is the time to roll
const told = 0.197;

// the word: everyone who can still stand, on one beat; then no breath in the whole clearing
fn winds(gpa: Gpa, take: Deed) !Samples {
    const first = told * 0.42;
    var parts: [heads.len * 2]Part = undefined;
    for (0..take.nth) |who| {
        const seed = take.seed + @as(u32, @intCast(who)) * 5;
        const late = 0.007 * @as(f32, @floatFromInt(who));
        const one = try syllable(gpa, seed, .{ who, first, .t, 0, 2 });
        const two = try syllable(gpa, seed + 1, .{ who, told - first, .k, 4, 0 });
        parts[who * 2] = .{ one, late, 0.75 };
        parts[who * 2 + 1] = .{ two, first + late, 1 };
    }
    return signal.bent(try matter.sum(gpa, parts[0 .. take.nth * 2]), 1.5);
}

// spat at you
fn throws(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try syllable(gpa, take.seed, .{ take.nth, 0.24, .sh, 0, 4 }), 0, 1 },
        .{ try flicks(gpa, take.seed + 1, 0.28), 0, 0.8 },
        .{ try matter.struck(gpa, 0.07, &.{
            .{ 171, 1, 0.045 }, .{ 389, 0.6, 0.026 },
        }, 0.005), 0, 0.5 },
    }), 1.7);
}

fn sent(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.13, &.{
            .{ 980, 1, 0.07 }, .{ 2360, 0.8, 0.045 }, .{ 3900, 0.4, 0.025 },
        }, 0.0004), 0, 0.8 },
        .{ try flicks(gpa, take.seed, 0.2), 0, 0.9 },
    });
}

// back again off his palms, with a word of one beat
fn bats(gpa: Gpa, take: Deed) !Samples {
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.06, &.{
            .{ 318, 1, 0.035 }, .{ 770, 0.7, 0.016 },
        }, 0.002), 0, 0.8 },
        .{ try syllable(gpa, take.seed, .{ take.nth, 0.12, .k, 3, 0 }), 0, 1 },
        .{ try flicks(gpa, take.seed + 1, 0.2), 0, 0.6 },
    }), 1.4);
}

fn coal(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.07, &.{
            .{ 166, 1, 0.045 }, .{ 377, 0.5, 0.025 },
        }, 0.006), 0, 0.7 },
        .{ try flicks(gpa, take.seed, 0.22), 0.01, 0.8 },
    });
}

// he laughs at you without a voice: breath by breath, each one shorter
fn taunts(gpa: Gpa, take: Deed) !Samples {
    var parts: [4]Part = undefined;
    for (&parts, [_]f32{ 0, 0.13, 0.235, 0.325 }, 0..) |*part, from, k| {
        const long = 0.115 - 0.012 * @as(f32, @floatFromInt(k));
        const one = try syllable(gpa, take.seed + @as(u32, @intCast(k)), .{
            take.nth, long, .h, if (k % 2 == 0) 0 else 5, 5,
        });
        part.* = .{ one, from, 1 - 0.12 * @as(f32, @floatFromInt(k)) };
    }
    return matter.sum(gpa, &parts);
}

// a blade over a hide with no fire in it
fn slips(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.08, &.{
            .{ 402, 1, 0.03 }, .{ 1130, 0.8, 0.02 }, .{ 2470, 0.4, 0.01 },
        }, 0.0009), 0, 0.9 },
        .{ try matter.rush(gpa, take.seed, 0.09, &.{ .{ 0, 2100 }, .{ 0.09, 900 } }, 1, &.{
            .{ 0, 1 }, .{ 0.09, 0 },
        }), 0, 0.5 },
    });
}

// a hoof no bigger than a thumb
fn hop(gpa: Gpa, take: Deed) !Samples {
    const off = 0.92 + 0.09 * @as(f32, @floatFromInt(take.nth));
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.03, &.{
            .{ 690 * off, 1, 0.014 }, .{ 1540 * off, 0.6, 0.008 },
        }, 0.0016), 0, 0.9 },
        .{ try matter.rush(gpa, take.seed, 0.03, &.{.{ 0, 900 }}, 1, &.{
            .{ 0, 1 }, .{ 0.03, 0 },
        }), 0.004, 0.5 },
    });
}

// the word goes off in his mouth: all its beats at once, then he can not find his breath
fn burst(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const who = take.nth;
    return signal.bent(try matter.sum(gpa, &.{
        .{ try matter.blast(gpa, seed, 0.26, 7600, 800, 0.3), 0, 1.3 },
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 139, 1, 0.08 }, .{ 307, 0.8, 0.045 }, .{ 713, 0.4, 0.022 },
        }, 0.003), 0, 0.8 },
        .{ try syllable(gpa, seed + 1, .{ who, 0.22, .k, 0, 3 }), 0.004, 1 },
        .{ try syllable(gpa, seed + 2, .{ who, 0.12, .h, 5, 0 }), 0.31, 0.5 },
        .{ try syllable(gpa, seed + 3, .{ who, 0.09, .h, 5, 2 }), 0.49, 0.34 },
        .{ try syllable(gpa, seed + 4, .{ who, 0.13, .h, 5, 4 }), 0.62, 0.3 },
    }), 1.8);
}

// down on his seat
fn sits(gpa: Gpa, take: Deed) !Samples {
    return matter.sum(gpa, &.{
        .{ try matter.struck(gpa, 0.12, &.{
            .{ 158, 1, 0.07 }, .{ 341, 0.7, 0.035 },
        }, 0.005), 0, 0.9 },
        .{ try matter.rush(gpa, take.seed, 0.15, &.{ .{ 0, 800 }, .{ 0.15, 300 } }, 0.7, &.{
            .{ 0, 1 }, .{ 0.15, 0 },
        }), 0.005, 0.5 },
    });
}

// seconds after their end what is left of them falls to ash
// (system/fight/mob/imp.zig End.ash)
const ash_after = 1.0;

// three mouths and the blaze; the word is said once more by nobody, slowly, and is ash
fn death(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    var parts: [heads.len + 6]Part = undefined;
    for (parts[0..heads.len], 0..) |*part, who| {
        const n: f32 = @floatFromInt(who);
        const mouth = try syllable(gpa, seed + @as(u32, @intCast(who)) * 3, .{
            who, 0.62 - 0.09 * n, .h, 0, 2,
        });
        part.* = .{ mouth, 0.01 + 0.03 * n, 0.95 };
    }
    const ash = try matter.rush(gpa, seed + 13, 0.4, &.{ .{ 0, 1100 }, .{ 0.4, 380 } }, 0.7, &.{
        .{ 0, 0 }, .{ 0.05, 1 }, .{ 0.4, 0 },
    });
    parts[heads.len..].* = .{
        .{ try matter.blast(gpa, seed + 10, 0.6, 9500, 620, 0.5), 0, 1.5 },
        .{ try matter.struck(gpa, 0.2, &.{
            .{ 101, 1, 0.15 }, .{ 219, 0.9, 0.08 }, .{ 487, 0.5, 0.04 },
        }, 0.004), 0, 1 },
        .{ try syllable(gpa, seed + 11, .{ 0, 0.26, .t, 0, 2 }), ash_after - 0.24, 0.24 },
        .{ try syllable(gpa, seed + 12, .{ 0, 0.34, .k, 4, 0 }), ash_after + 0.04, 0.2 },
        .{ ash, ash_after + 0.1, 0.16 },
        .{ try flicks(gpa, seed + 14, 0.5), 0.1, 0.5 },
    };
    return signal.bent(try matter.sum(gpa, &parts), 2);
}
