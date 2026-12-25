//! the butcher's sounds as code, the horn: he blows the ox skull's own two, each cut splits them

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Horn = @import("butcher/Horn.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 whole to _4: how many cuts are in him
pub const butcher_notice = Deed.made(notice, 0.34, 0.4, .{ .seed = 3 });
pub const butcher_whirl_1 = Deed.made(whirl, 0.399, 0.42, .{ .seed = 1 });
pub const butcher_whirl_2 = Deed.made(whirl, 0.399, 0.42, .{ .seed = 14, .gone = 1 });
pub const butcher_whirl_3 = Deed.made(whirl, 0.399, 0.42, .{ .seed = 27, .gone = 2 });
pub const butcher_whirl_4 = Deed.made(whirl, 0.399, 0.42, .{ .seed = 40, .gone = 3 });
pub const butcher_lowers_1 = Deed.made(lowers, 0.325, 0.5, .{ .seed = 98 });
pub const butcher_lowers_2 = Deed.made(lowers, 0.325, 0.5, .{ .seed = 111, .gone = 1 });
pub const butcher_lowers_3 = Deed.made(lowers, 0.325, 0.5, .{ .seed = 124, .gone = 2 });
pub const butcher_lowers_4 = Deed.made(lowers, 0.325, 0.5, .{ .seed = 137, .gone = 3 });
pub const butcher_throws = Deed.made(throws, 0.204, 0.5, .{ .seed = 195 });
pub const butcher_throws_torn = Deed.made(throws, 0.204, 0.5, .{ .seed = 221, .gone = 2 });
pub const butcher_bites = Deed.made(bites, 0.16, 0.46, .{ .seed = 292 });
pub const butcher_bites_torn = Deed.made(bites, 0.16, 0.46, .{ .seed = 318, .gone = 2 });
pub const butcher_pull_1 = Deed.made(pull, 0.15, 0.36, .{ .seed = 389 });
pub const butcher_pull_2 = Deed.made(pull, 0.17, 0.36, .{ .seed = 402, .nth = 1 });
pub const butcher_pull_3 = Deed.made(pull, 0.169, 0.36, .{ .seed = 415, .nth = 2 });
pub const butcher_pull_1_torn = Deed.made(pull, 0.15, 0.36, .{ .seed = 467, .gone = 2 });
pub const butcher_pull_2_torn = Deed.made(pull, 0.17, 0.36, .{ .seed = 480, .gone = 2, .nth = 1 });
pub const butcher_pull_3_torn = Deed.made(pull, 0.169, 0.36, .{ .seed = 493, .gone = 2, .nth = 2 });
pub const butcher_rears = Deed.made(rears, 0.135, 0.3, .{ .seed = 486 });
pub const butcher_rears_torn = Deed.made(rears, 0.135, 0.3, .{ .seed = 512, .gone = 2 });
pub const butcher_gapes_1 = Deed.made(gapes, 0.471, 0.44, .{ .seed = 583 });
pub const butcher_gapes_2 = Deed.made(gapes, 0.471, 0.44, .{ .seed = 596, .gone = 1 });
pub const butcher_gapes_3 = Deed.made(gapes, 0.471, 0.44, .{ .seed = 609, .gone = 2 });
pub const butcher_gapes_4 = Deed.made(gapes, 0.471, 0.44, .{ .seed = 622, .gone = 3 });
pub const butcher_gash_1 = Deed.made(gash, 0.264, 0.8, .{ .seed = 680, .gone = 1 });
pub const butcher_gash_2 = Deed.made(gash, 0.314, 0.8, .{ .seed = 693, .gone = 2 });
pub const butcher_gash_3 = Deed.made(gash, 0.364, 0.8, .{ .seed = 706, .gone = 3 });
pub const butcher_staggers_1 = Deed.made(staggers, 0.1, 0.24, .{ .seed = 777 });
pub const butcher_staggers_2 = Deed.made(staggers, 0.1, 0.24, .{ .seed = 790, .nth = 1 });
pub const butcher_staggers_3 = Deed.made(staggers, 0.1, 0.24, .{ .seed = 803, .nth = 2 });
pub const butcher_shuts_1 = Deed.made(shuts, 0.14, 0.3, .{ .seed = 874, .gone = 1 });
pub const butcher_shuts_2 = Deed.made(shuts, 0.14, 0.3, .{ .seed = 887, .gone = 2 });
pub const butcher_shuts_3 = Deed.made(shuts, 0.14, 0.3, .{ .seed = 900, .gone = 3 });
pub const butcher_gores_1 = Deed.made(gores, 0.43, 0.62, .{ .seed = 971 });
pub const butcher_gores_2 = Deed.made(gores, 0.43, 0.62, .{ .seed = 984, .gone = 1 });
pub const butcher_gores_3 = Deed.made(gores, 0.43, 0.62, .{ .seed = 997, .gone = 2 });
pub const butcher_gores_4 = Deed.made(gores, 0.43, 0.62, .{ .seed = 1010, .gone = 3 });
pub const butcher_rises = Deed.made(rises, 0.29, 0.24, .{ .seed = 1068 });
pub const butcher_rises_b = Deed.made(rises, 0.29, 0.24, .{ .seed = 1081 });
pub const butcher_step = Deed.made(staggers, 0.1, 0.13, .{ .seed = 1201, .nth = 1 });
pub const butcher_step_b = Deed.made(staggers, 0.1, 0.13, .{ .seed = 1214, .nth = 2 });
pub const butcher_misses = Deed.made(misses, 0.16, 0.4, .{ .seed = 1301 });
pub const butcher_death = Deed.made(cut_down, 0.15, 0.6, .{ .seed = 1165 });
pub const butcher_seam = Deed.made(seam, 0.367, 0.46, .{ .seed = 1262 });
pub const butcher_splits = Deed.made(splits, 0.268, 1, .{ .seed = 1359 });
pub const butcher_halves = Deed.made(halves_land, 0.59, 0.62, .{ .seed = 1456 });

// seconds a sign's beats fall on, the last 0.27 before the blow
const hook_beats = [_]f32{ 0, 0.14, 0.245, 0.324 };
const butt_beats = [_]f32{ 0, 0.135, 0.225 };
// his belly gapes 28 ticks if nobody cuts it
const gape_seconds = 0.467;

// the two are not alike: together they grate
const left = 88.0;
const right = 97.0;

// how far the horns are split, by the cuts in his belly
const open = [_]f32{ 0, 0.3, 0.52, 0.72 };
// and how much of a breath is still a note
const loose = [_]f32{ 0.08, 0.16, 0.28, 0.5 };

const Blast = struct {
    seed: u32,
    seconds: f32,
    hz: f32,
    vol: Curve,
    lips: Curve = &.{ .{ 0, 1 }, .{ 0.035, 1.12 } },
    blow: Curve = &.{.{ 0, 1 }},
    growl: f32 = 0.55,
    growl_hz: f32 = 43,
    wounds: usize,
};

fn blast(gpa: Gpa, what: Blast) !Samples {
    const horn: Horn = .{
        .seed = what.seed,
        .seconds = what.seconds,
        .hz = what.hz,
        .lips = what.lips,
        .blow = what.blow,
        .vol = what.vol,
        .air = &.{ .{ 0, 0.5 }, .{ 0.03, loose[what.wounds] } },
        .growl = &.{.{ 0, what.growl + 0.1 * @as(f32, @floatFromInt(what.wounds)) }},
        .growl_hz = what.growl_hz,
        .split = &.{.{ 0, open[what.wounds] }},
    };
    return horn.render(gpa);
}

fn both(gpa: Gpa, what: Blast) !Samples {
    var other = what;
    other.hz = right;
    other.seed += 50;
    return matter.sum(gpa, &.{
        .{ try blast(gpa, what), 0, 0.6 }, .{ try blast(gpa, other), 0.004, 0.55 },
    });
}

// air in a horn nobody sounds: the tube is heard, not the breath
fn draught(gpa: Gpa, seed: u32, seconds: f32, hz: f32, vol: Curve) !Samples {
    const out = try signal.silence(gpa, seconds);
    var rng: Rng = .init(seed *% 7717 +% 5);
    for ([_]f32{ 1, 3.02, 5.07, 7.1 }, [_]f32{ 0.5, 1, 0.8, 0.45 }) |times, loud| {
        var ring: signal.Mode = .{};
        for (out, 0..) |*sample, i| {
            const force = signal.white(&rng) * Throat.at(vol, signal.seconds_at(i));
            sample.* += loud * ring.next(force, hz * times, 0.05);
        }
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.004, 0.015);
    return out;
}

// the horn itself, knocked: dry, thin walled, hollow behind
fn knock(gpa: Gpa, big: f32) !Samples {
    return matter.struck(gpa, 0.16, &.{
        .{ 268 - 70 * big, 1, 0.07 },      .{ 655 - 140 * big, 0.9, 0.035 },
        .{ 1390 - 210 * big, 0.6, 0.018 }, .{ 2480, 0.35, 0.009 },
    }, 0.0009 + 0.0008 * big);
}

fn crack(gpa: Gpa, seed: u32, cracks: usize, seconds: f32) !Samples {
    return matter.tear(gpa, seed, seconds, cracks, &.{
        .{ 590, 1, 0.018 }, .{ 1330, 1, 0.012 }, .{ 2870, 0.7, 0.007 },
    });
}

// one stab a turn of the hook, each shorter and harder; the tongue stops it dead
fn whirl(gpa: Gpa, take: Deed) !Samples {
    const longs = [_]f32{ 0.1, 0.075, 0.055, 0.075 };
    var parts: [hook_beats.len]matter.Part = undefined;
    for (&parts, hook_beats, longs, 0..) |*part, at, long, k| {
        const stab = try blast(gpa, .{
            .seed = take.seed + @as(u32, @intCast(k)),
            .seconds = long,
            .hz = right,
            .vol = &.{ .{ 0, 0 }, .{ 0.006, 1 }, .{ long * 0.6, 0.7 }, .{ long, 0 } },
            .growl = 0.45,
            .growl_hz = 52,
            .wounds = take.gone,
        });
        part.* = .{ stab, at, ([_]f32{ 0.5, 0.6, 0.7, 0.95 })[k] };
    }
    return matter.sum(gpa, &parts);
}

// the other horn, low and shaken: he is on his way down
fn lowers(gpa: Gpa, take: Deed) !Samples {
    const longs = [_]f32{ 0.125, 0.085, 0.1 };
    var parts: [butt_beats.len]matter.Part = undefined;
    for (&parts, butt_beats, longs, 0..) |*part, at, long, k| {
        const grunt = try blast(gpa, .{
            .seed = take.seed + @as(u32, @intCast(k)),
            .seconds = long,
            .hz = left * 0.8,
            .lips = &.{ .{ 0, 1.02 }, .{ long, 0.94 } },
            .vol = &.{ .{ 0, 0 }, .{ 0.014, 1 }, .{ long * 0.5, 0.6 }, .{ long, 0 } },
            .growl = 0.75,
            .growl_hz = 44,
            .wounds = take.gone,
        });
        part.* = .{ grunt, at, ([_]f32{ 0.55, 0.7, 0.95 })[k] };
    }
    return matter.sum(gpa, &parts);
}

// he spits the note after the hook
fn throws(gpa: Gpa, take: Deed) !Samples {
    const long = 0.2;
    return both(gpa, .{
        .seed = take.seed,
        .seconds = long,
        .hz = left,
        .lips = &.{ .{ 0, 1.3 }, .{ 0.05, 1.12 }, .{ long, 1.05 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.005, 1 }, .{ 0.05, 0.6 }, .{ long * 0.8, 0.4 }, .{ long, 0 } },
        .wounds = take.gone,
    });
}

// it holds: a knock of horn, and the breath jammed behind it
fn bites(gpa: Gpa, take: Deed) !Samples {
    const jams = try blast(gpa, .{
        .seed = take.seed,
        .seconds = 0.07,
        .hz = left,
        .lips = &.{.{ 0, 0.86 }},
        .vol = &.{ .{ 0, 1 }, .{ 0.03, 0.6 }, .{ 0.07, 0 } },
        .growl = 0.8,
        .wounds = take.gone,
    });
    const flesh = try matter.struck(gpa, 0.12, &.{ .{ 118, 1, 0.08 }, .{ 203, 0.6, 0.05 } }, 0.004);
    return matter.sum(gpa, &.{
        .{ try knock(gpa, 0.6), 0, 0.8 }, .{ flesh, 0, 0.6 }, .{ jams, 0.006, 0.5 },
    });
}

// he leans on the note as he leans on the chain: it swells, and is let go with the jerk's end
fn pull(gpa: Gpa, take: Deed) !Samples {
    const nth = take.nth;
    const long: f32 = ([_]f32{ 0.15, 0.17, 0.165 })[nth];
    const what: Blast = .{
        .seed = take.seed,
        .seconds = long,
        .hz = left,
        .lips = switch (nth) {
            0 => &.{ .{ 0, 0.92 }, .{ 0.06, 1.06 } },
            1 => &.{ .{ 0, 1 }, .{ 0.05, 1.08 }, .{ 0.17, 0.97 } },
            else => &.{ .{ 0, 0.9 }, .{ 0.09, 1.14 } },
        },
        .vol = &.{ .{ 0, 0.15 }, .{ long * 0.45, 0.8 }, .{ long * 0.8, 1 }, .{ long, 0 } },
        .blow = &.{ .{ 0, 0.6 }, .{ long * 0.7, 1.1 } },
        .growl = 0.7 + 0.12 * @as(f32, @floatFromInt(nth)),
        .growl_hz = 36 + 5 * @as(f32, @floatFromInt(nth)),
        .wounds = take.gone,
    };
    return if (nth == 2) both(gpa, what) else blast(gpa, what);
}

// the breath goes back in through both horns
fn rears(gpa: Gpa, take: Deed) !Samples {
    return draught(gpa, take.seed, 0.135, 118 - 8 * @as(f32, @floatFromInt(take.gone)), &.{
        .{ 0, 0 }, .{ 0.1, 1 }, .{ 0.135, 0 },
    });
}

// the belly stands open and he calls out of it: the one long note he has, until it is cut
fn gapes(gpa: Gpa, take: Deed) !Samples {
    const long = gape_seconds;
    return both(gpa, .{
        .seed = take.seed,
        .seconds = long,
        .hz = left,
        .lips = &.{ .{ 0, 1.05 }, .{ 0.06, 1.25 }, .{ long, 1.3 } },
        .blow = &.{ .{ 0, 0.8 }, .{ 0.1, 1.3 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.012, 0.8 }, .{ long - 0.02, 1 }, .{ long, 0 } },
        .growl = 0.6,
        .growl_hz = 38,
        .wounds = take.gone,
    });
}

// the horn splits along its wall; what was a note comes out at the side
fn gash(gpa: Gpa, take: Deed) !Samples {
    const wounds = @as(f32, @floatFromInt(take.gone));
    const seed = take.seed;
    const goes = try crack(gpa, seed, 6 + 5 * take.gone, 0.03 + 0.03 * wounds);
    const blade = try matter.struck(gpa, 0.14, &.{
        .{ 127, 1, 0.08 }, .{ 236, 0.8, 0.05 }, .{ 540, 0.4, 0.02 },
    }, 0.0035);
    const long = 0.2 + 0.05 * wounds;
    const breaks = try both(gpa, .{
        .seed = seed + 2,
        .seconds = long,
        .hz = left,
        .lips = &.{ .{ 0, 1.35 }, .{ 0.03, 1.45 }, .{ 0.08, 0.95 }, .{ long, 0.8 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.06, 0.8 }, .{ 0.1, 0.45 }, .{ long, 0 } },
        .growl = 0.5,
        .wounds = take.gone,
    });
    return matter.sum(gpa, &.{
        .{ blade, 0, 0.45 }, .{ goes, 0, 0.9 }, .{ breaks, 0.01, 0.65 },
    });
}

// a foot back, a puff that is no note
fn staggers(gpa: Gpa, take: Deed) !Samples {
    const nth = @as(f32, @floatFromInt(take.nth));
    const puff = try draught(gpa, take.seed, 0.09, 104 - 9 * nth, &.{
        .{ 0, 0 }, .{ 0.012, 1 }, .{ 0.09, 0 },
    });
    const foot = try matter.struck(gpa, 0.1, &.{ .{ 96, 1, 0.06 }, .{ 171, 0.6, 0.04 } }, 0.006);
    return matter.sum(gpa, &.{ .{ puff, 0.01, 0.7 - 0.12 * nth }, .{ foot, 0, 0.55 } });
}

// a palm on the bell
fn shuts(gpa: Gpa, take: Deed) !Samples {
    const hz = 151 - 11 * @as(f32, @floatFromInt(take.gone));
    const palm = try matter.struck(gpa, 0.14, &.{
        .{ hz, 1, 0.09 },
        .{ hz * 3.02, 0.7, 0.04 },
    }, 0.004);
    const seals = try draught(gpa, take.seed, 0.06, hz, &.{ .{ 0, 1 }, .{ 0.06, 0 } });
    return matter.sum(gpa, &.{ .{ palm, 0, 0.8 }, .{ seals, 0, 0.4 } });
}

// both horns in, and all his breath through them
fn gores(gpa: Gpa, take: Deed) !Samples {
    const seed = take.seed;
    const blows = try both(gpa, .{
        .seed = seed,
        .seconds = 0.42,
        .hz = left,
        .lips = &.{ .{ 0, 1.1 }, .{ 0.05, 1.22 }, .{ 0.18, 1.05 }, .{ 0.42, 0.88 } },
        .blow = &.{ .{ 0, 1.6 }, .{ 0.15, 1.1 }, .{ 0.42, 0.5 } },
        .vol = &.{ .{ 0, 0.6 }, .{ 0.02, 1 }, .{ 0.12, 0.65 }, .{ 0.42, 0 } },
        .growl = 0.55,
        .growl_hz = 36,
        .wounds = take.gone,
    });
    const ground = try matter.struck(gpa, 0.24, &.{
        .{ 74, 1, 0.16 }, .{ 133, 0.9, 0.1 }, .{ 241, 0.5, 0.05 },
    }, 0.006);
    return matter.sum(gpa, &.{
        .{ try knock(gpa, 1), 0, 0.7 }, .{ try knock(gpa, 0.7), 0.017, 0.5 },
        .{ ground, 0, 0.5 },            .{ blows, 0.006, 0.75 },
    });
}

// horn drags out of the ground, a last air in it
fn rises(gpa: Gpa, take: Deed) !Samples {
    const thins: Curve = &.{ .{ 0, 190 }, .{ 0.16, 50 } };
    const drags = try matter.pieces(gpa, take.seed, 0.16, thins, 430, 1500, 0.014, &.{
        .{ 0, 0.4 }, .{ 0.06, 1 }, .{ 0.16, 0.1 },
    });
    const airs = try draught(gpa, take.seed + 1, 0.24, 112, &.{
        .{ 0, 0 }, .{ 0.09, 1 }, .{ 0.24, 0 },
    });
    return matter.sum(gpa, &.{ .{ drags, 0, 0.5 }, .{ airs, 0.05, 0.7 } });
}

// he means to blow; nothing holds the air any more
fn cut_down(gpa: Gpa, take: Deed) !Samples {
    const goes = try crack(gpa, take.seed, 7, 0.03);
    const blade = try matter.struck(gpa, 0.12, &.{ .{ 141, 1, 0.07 }, .{ 318, 0.7, 0.04 } }, 0.003);
    const tries = try blast(gpa, .{
        .seed = take.seed + 1,
        .seconds = 0.08,
        .hz = right,
        .lips = &.{ .{ 0, 1.3 }, .{ 0.08, 0.85 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.08, 0 } },
        .growl = 0.6,
        .wounds = 2,
    });
    return matter.sum(gpa, &.{ .{ blade, 0, 0.8 }, .{ goes, 0, 0.7 }, .{ tries, 0.004, 0.6 } });
}

// air and a cracked rasp; it catches twice, and the split runs up the horn beside it
fn seam(gpa: Gpa, take: Deed) !Samples {
    const long = 0.363;
    const rasps = try both(gpa, .{
        .seed = take.seed,
        .seconds = long,
        .hz = left,
        .lips = &.{
            .{ 0, 0.78 },
            .{ 0.13, 0.98 },
            .{ 0.18, 0.8 },
            .{ 0.27, 1.05 },
            .{ long, 1.2 },
        },
        .vol = &.{
            .{ 0, 0 }, .{ 0.05, 0.6 }, .{ 0.13, 0.9 }, .{ 0.17, 0.3 }, .{ 0.26, 0.9 }, .{ long, 1 },
        },
        .growl = 0.8,
        .growl_hz = 24,
        .wounds = 3,
    });
    const runs = try crack(gpa, take.seed + 4, 26, long - 0.13);
    return matter.sum(gpa, &.{ .{ rasps, 0, 0.8 }, .{ runs, 0, 0.55 } });
}

// both horns burst on the last of it
fn splits(gpa: Gpa, take: Deed) !Samples {
    const shells = try matter.struck(gpa, 0.26, &.{
        .{ 167, 1, 0.13 },     .{ 391, 1, 0.07 }, .{ 893, 0.9, 0.035 }, .{ 1870, 0.8, 0.018 },
        .{ 3400, 0.4, 0.008 },
    }, 0.0011);
    const thins: Curve = &.{ .{ 0, 420 }, .{ 0.26, 30 } };
    const splinters = try matter.pieces(gpa, take.seed, 0.26, thins, 620, 2600, 0.016, &.{
        .{ 0, 1 }, .{ 0.05, 0.6 }, .{ 0.26, 0 },
    });
    const last = try both(gpa, .{
        .seed = take.seed + 1,
        .seconds = 0.26,
        .hz = left,
        .lips = &.{ .{ 0, 1.4 }, .{ 0.07, 1.1 }, .{ 0.26, 0.75 } },
        .blow = &.{.{ 0, 1.6 }},
        .vol = &.{ .{ 0, 1 }, .{ 0.07, 0.8 }, .{ 0.26, 0 } },
        .growl = 0.7,
        .wounds = 2,
    });
    const all = try matter.sum(gpa, &.{
        .{ shells, 0, 0.95 }, .{ splinters, 0.003, 0.6 }, .{ last, 0.004, 0.75 },
    });
    signal.level(all, 1);
    for (all) |*sample| sample.* = 0.95 * std.math.tanh(1.6 * sample.*);
    return all;
}

// one horn, the other, and the wind that was in them goes out of a tube that is no horn any more
fn halves_land(gpa: Gpa, take: Deed) !Samples {
    const fall = try matter.struck(gpa, 0.24, &.{
        .{ 79, 1, 0.15 }, .{ 151, 0.8, 0.09 }, .{ 283, 0.4, 0.04 },
    }, 0.007);
    const airs = try draught(gpa, take.seed, 0.5, 93, &.{
        .{ 0, 0.2 }, .{ 0.07, 1 }, .{ 0.2, 0.35 }, .{ 0.5, 0 },
    });
    return matter.sum(gpa, &.{
        .{ fall, 0, 0.8 },                    .{ try knock(gpa, 0.9), 0.004, 0.7 },
        .{ try knock(gpa, 0.2), 0.076, 0.6 }, .{ try knock(gpa, 0.35), 0.17, 0.3 },
        .{ airs, 0.09, 0.4 },
    });
}

// one breath into the left horn, up into its note: who comes there
fn notice(gpa: Gpa, take: Deed) !Samples {
    const long = 0.34;
    return blast(gpa, .{
        .seed = take.seed,
        .seconds = long,
        .hz = left,
        .lips = &.{ .{ 0, 0.86 }, .{ 0.12, 1.1 }, .{ long, 1.02 } },
        .blow = &.{ .{ 0, 0.6 }, .{ 0.12, 1.1 } },
        .vol = &.{ .{ 0, 0 }, .{ 0.03, 0.5 }, .{ 0.14, 1 }, .{ long, 0 } },
        .growl = 0.7,
        .growl_hz = 34,
        .wounds = take.gone,
    });
}

// the hook springs off a wall: iron, dull, and what he had breathed in for it
fn misses(gpa: Gpa, take: Deed) !Samples {
    const iron = try matter.struck(gpa, 0.16, &.{
        .{ 412, 0.8, 0.07 }, .{ 1130, 1, 0.05 }, .{ 2310, 0.7, 0.025 }, .{ 3620, 0.3, 0.01 },
    }, 0.0007);
    const spits = try draught(gpa, take.seed, 0.1, 112, &.{ .{ 0, 0 }, .{ 0.02, 1 }, .{ 0.1, 0 } });
    return matter.sum(gpa, &.{ .{ iron, 0, 0.9 }, .{ spits, 0.02, 0.5 } });
}
