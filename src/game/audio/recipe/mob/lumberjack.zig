//! the lumberjack's sounds as code, the chain: its links, the bar; a wound breaks teeth out of it

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Throat = @import("engine:audio/made/Throat.zig");
const Rng = @import("engine:Rng.zig");
const Deed = @import("Deed.zig");

const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const Curve = Throat.Curve;

// _1 whole to _4: how many rows of teeth are out of the chain
pub const lumberjack_notice = Deed.made(notice, 0.4, 0.344, .{ .seed = 301 });
pub const lumberjack_step = Deed.made(slaps, 0.1, 0.172, .{ .seed = 7 });
pub const lumberjack_step_b = Deed.made(slaps, 0.1, 0.172, .{ .seed = 88 });
pub const lumberjack_revs_1 = Deed.made(revs, 0.627, 0.859, .{ .seed = 5 });
pub const lumberjack_revs_2 = Deed.made(revs, 0.627, 0.859, .{ .seed = 50, .gone = 1 });
pub const lumberjack_revs_3 = Deed.made(revs, 0.627, 0.859, .{ .seed = 95, .gone = 2 });
pub const lumberjack_revs_4 = Deed.made(revs, 0.627, 0.859, .{ .seed = 140, .gone = 3 });
pub const lumberjack_runs_1 = Deed.made(runs, 1.067, 0.412, .{ .seed = 19 });
pub const lumberjack_runs_2 = Deed.made(runs, 1.067, 0.412, .{ .seed = 69, .gone = 1 });
pub const lumberjack_runs_3 = Deed.made(runs, 1.067, 0.412, .{ .seed = 119, .gone = 2 });
pub const lumberjack_runs_4 = Deed.made(runs, 1.067, 0.412, .{ .seed = 169, .gone = 3 });
pub const lumberjack_slaps = Deed.made(slaps, 0.1, 0.223, .{ .seed = 20 });
pub const lumberjack_slaps_b = Deed.made(slaps, 0.1, 0.223, .{ .seed = 21 });
pub const lumberjack_slaps_c = Deed.made(slaps, 0.1, 0.223, .{ .seed = 22 });
pub const lumberjack_bites = Deed.made(bites, 0.2, 0.429, .{ .seed = 24 });
pub const lumberjack_bites_torn = Deed.made(bites, 0.2, 0.429, .{ .seed = 137, .gone = 2 });
pub const lumberjack_crawls = Deed.made(crawls, 0.87, 0.258, .{ .seed = 33 });
pub const lumberjack_crawls_torn = Deed.made(crawls, 0.87, 0.258, .{ .seed = 146, .gone = 2 });
pub const lumberjack_leaps = Deed.made(leaps, 0.102, 0.344, .{ .seed = 24 });
pub const lumberjack_leaps_b = Deed.made(leaps, 0.102, 0.344, .{ .seed = 137, .gone = 1 });
pub const lumberjack_frees = Deed.made(frees, 0.154, 0.344, .{ .seed = 42 });
pub const lumberjack_frees_torn = Deed.made(frees, 0.154, 0.344, .{ .seed = 147, .gone = 2 });
pub const lumberjack_tree = Deed.made(tree, 0.36, 0.258, .{ .seed = 42 });
pub const lumberjack_teeth_1 = Deed.made(breaks, 0.33291, 0.412, .{ .seed = 301, .gone = 1 });
pub const lumberjack_teeth_2 = Deed.made(breaks, 0.43197, 0.429, .{ .seed = 302, .gone = 2 });
pub const lumberjack_teeth_3 = Deed.made(breaks, 0.53938, 0.326, .{ .seed = 303, .gone = 3 });
pub const lumberjack_brakes = Deed.made(brakes, 0.32, 0.275, .{ .seed = 101 });
pub const lumberjack_brakes_torn = Deed.made(brakes, 0.32, 0.275, .{ .seed = 215, .gone = 3 });
pub const lumberjack_crash = Deed.made(crash, 0.36, 0.429, .{ .seed = 511 });
pub const lumberjack_trips = Deed.made(trips, 0.11, 0.361, .{ .seed = 61 });
pub const lumberjack_falls = Deed.made(falls, 0.2, 0.447, .{ .seed = 62 });
pub const lumberjack_digs = Deed.made(digs, 1.5, 0.258, .{ .seed = 401 });
pub const lumberjack_digs_torn = Deed.made(digs, 1.5, 0.258, .{ .seed = 417, .gone = 3 });
pub const lumberjack_death = Deed.made(death, 0.34, 0.498, .{ .seed = 71, .gone = 3 });
pub const lumberjack_round = Deed.made(round, 0.39, 0.292, .{ .seed = 72, .gone = 3 });
pub const lumberjack_through = Deed.made(through, 0.264, 0.859, .{ .seed = 73, .gone = 3 });
pub const lumberjack_pours = Deed.made(pours, 0.68, 0.344, .{ .seed = 4099, .gone = 3 });
pub const lumberjack_down = Deed.made(down, 0.24, 0.429, .{ .seed = 1 });
pub const lumberjack_last = Deed.made(last, 0.12, 0.223, .{ .seed = 1 });

// seconds into a windup of his four words fall, the last 0.27 before he runs
const words = [_]f32{ 0, 0.155, 0.272, 0.357 };
const windup = 0.627;

const links = 60;
// where each wound broke teeth out: seven links wide, six still whole between two
const gaps = [_]usize{ 5, 18, 31 };
const gap_wide = 7;

fn is_gone(rows: usize, link: usize) bool {
    return for (gaps[0..rows]) |first| {
        if (link >= first and link < first + gap_wide) break true;
    } else false;
}

const Meets = enum { air, wood, iron };

const Turn = struct {
    seconds: f32,
    // rows of teeth broken out of it
    teeth: usize = 0,
    seed: usize,
    // links a second over the bar
    speed: Curve,
    vol: Curve = &.{.{ 0, 1 }},
    meets: Meets = .air,
    // how often it hangs and leaps on
    chokes: f32 = 0,
};

// link after link over the bar; each of the 60 has its own weight and is known again when it comes
// round; where teeth are gone only the slack slaps
fn turning(gpa: Gpa, what: Turn) !Samples {
    const out = try signal.silence(gpa, what.seconds);
    const push_bar = try signal.silence(gpa, what.seconds);
    const push_tooth = try signal.silence(gpa, what.seconds);
    var made: Rng = .init(77);
    var weight: [links]f32 = undefined;
    for (&weight) |*one| one.* = 0.45 + 0.55 * signal.chance(&made);
    var rng: Rng = .init(@as(u32, @truncate(what.seed)) *% 2203 +% 19);
    var now: f32 = 0;
    var count: usize = what.seed;
    while (now < what.seconds - 0.002) : (count += 1) {
        const link = count % links;
        const speed = Throat.at(what.speed, now);
        const gone = is_gone(what.teeth, link);
        const cutter = link % 2 == 0;
        const loud = Throat.at(what.vol, now) * weight[link] * (0.8 + 0.2 * signal.chance(&rng));
        const start = signal.samples_in(now);
        // a slow link lands soft and lies, a fast one is torn over the edge
        const grain: f32 = std.math.clamp(0.7 / speed, 0.0016, 0.006);
        const long = signal.samples_in(grain * 1.5);
        const whole: [2]f32 = if (cutter) .{ 1, 0.75 } else .{ 0.55, 1 };
        const cuts, const rides = if (gone) [2]f32{ 0, 0.1 } else whole;
        for (start..@min(start + long, out.len), 0..) |i, k| {
            const local = signal.seconds_at(k);
            const soft = @min(1, local / 0.0008) * signal.decay(local, grain);
            push_bar[i] += (0.55 + 0.45 * signal.white(&rng)) * loud * rides * soft;
            push_tooth[i] += signal.white(&rng) * loud * cuts * soft;
        }
        var wait = (0.88 + 0.24 * signal.chance(&rng)) / speed;
        if (signal.chance(&rng) < what.chokes) wait *= 2.5 + 3 * signal.chance(&rng);
        now += wait;
    }
    const bar = [_]matter.Mode{
        .{ 174, 0.8, 0.05 },   .{ 312, 1, 0.04 }, .{ 566, 0.9, 0.03 }, .{ 918, 0.6, 0.02 },
        .{ 1490, 0.4, 0.012 },
    };
    const bites_into: []const matter.Mode = switch (what.meets) {
        .air => &.{ .{ 1190, 1, 0.009 }, .{ 1830, 1, 0.007 }, .{ 2710, 0.9, 0.005 } },
        .wood => &.{
            .{ 236, 0.7, 0.024 }, .{ 471, 0.9, 0.018 }, .{ 890, 1, 0.012 }, .{ 1720, 0.9, 0.007 },
        },
        .iron => &.{
            .{ 387, 1, 0.06 }, .{ 1040, 1, 0.05 }, .{ 1870, 0.8, 0.03 }, .{ 2960, 0.6, 0.02 },
        },
    };
    for (bar) |mode| {
        var ring: signal.Mode = .{};
        for (out, push_bar) |*sample, push| sample.* += 0.075 * mode[1] * ring.next(
            push,
            mode[0],
            mode[2],
        );
    }
    for (bites_into) |mode| {
        var ring: signal.Mode = .{};
        for (out, push_tooth) |*sample, push| sample.* += 0.5 * mode[1] * ring.next(
            push,
            mode[0],
            mode[2],
        );
    }
    low_cut(out, 140);
    var most: f32 = 1e-6;
    for (out) |sample| most = @max(most, @abs(sample));
    for (out) |*sample| sample.* = std.math.tanh(1.7 * sample.* / most);
    signal.level(out, 0.9);
    signal.ends(out, 0.002, 0.008);
    return out;
}

// the sprocket takes the slack out in one go: links run, the last hits home
fn jerk(gpa: Gpa, rows: usize, seed: usize, long: f32, speed: f32) !Samples {
    const run = try turning(gpa, .{
        .seconds = long,
        .teeth = rows,
        .seed = seed,
        .speed = &.{ .{ 0, speed * 0.5 }, .{ long, speed } },
        .vol = &.{ .{ 0, 0.35 }, .{ long, 0.8 } },
    });
    const holds = try matter.struck(gpa, 0.09, &.{
        .{ 207, 0.9, 0.04 }, .{ 433, 1, 0.03 }, .{ 1010, 0.8, 0.018 }, .{ 2140, 0.45, 0.009 },
    }, 0.0008);
    return matter.sum(gpa, &.{ .{ run, 0, 0.5 }, .{ holds, long, 0.95 } });
}

// it stands and ticks; four jerks, each takes more links and comes sooner: the fourth is the word
// to roll, then the links run together
fn revs(gpa: Gpa, take: Deed) !Samples {
    const all = try signal.silence(gpa, windup);
    for (words, 0..) |word, k| {
        const share = @as(f32, @floatFromInt(k)) / (words.len - 1);
        const long: f32 = if (k == 0) 0 else 0.05;
        const one = if (k == 0)
            try matter.struck(gpa, 0.09, &.{
                .{ 207, 0.9, 0.04 }, .{ 433, 1, 0.03 }, .{ 1010, 0.8, 0.018 },
            }, 0.001)
        else
            try jerk(gpa, take.gone, take.seed + 5 * k, long, 110 + 60 * share);
        signal.add(all, voiced(one), word - long, 0.5 + 0.34 * share * share);
    }
    const from = words[words.len - 1] + 0.05;
    const rest = windup - from;
    const starts = try turning(gpa, .{
        .seconds = rest,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 60 }, .{ rest, 190 } },
        .vol = &.{ .{ 0, 0.4 }, .{ rest, 1 } },
    });
    signal.add(all, voiced(starts), from, 0.24);
    return all;
}

// three to four rounds a second: the gaps lie together, a long whole stretch after them
fn runs(gpa: Gpa, take: Deed) !Samples {
    const long = 1.067;
    return voiced(try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 170 }, .{ 0.15, 212 }, .{ long * 0.6, 196 }, .{ long, 205 } },
        .vol = &.{ .{ 0, 0.7 }, .{ 0.1, 1 }, .{ long, 0.85 } },
    }));
}

// no foot is heard as a foot: the slack slaps the bar at every stride
fn slaps(gpa: Gpa, take: Deed) !Samples {
    const bar = try matter.struck(gpa, 0.1, &.{
        .{ 151, 1, 0.06 }, .{ 289, 0.9, 0.04 }, .{ 566, 0.6, 0.025 },
    }, 0.003);
    const loose = try matter.pieces(gpa, take.seed, 0.07, &.{.{ 0, 70 }}, 620, 1700, 0.01, &.{
        .{ 0, 1 }, .{ 0.07, 0.3 },
    });
    return voiced(try matter.sum(gpa, &.{ .{ bar, 0, 0.8 }, .{ loose, 0.004, 0.25 } }));
}

// it bites deep in one go and chokes on it
fn bites(gpa: Gpa, take: Deed) !Samples {
    const eats = try turning(gpa, .{
        .seconds = 0.2,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .wood,
        .speed = &.{ .{ 0, 230 }, .{ 0.2, 60 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.2, 0.4 } },
    });
    const trunk = try matter.struck(gpa, 0.16, &.{
        .{ 144, 1, 0.08 }, .{ 329, 0.8, 0.045 }, .{ 710, 0.5, 0.02 },
    }, 0.0016);
    return voiced(try cast(gpa, &.{ .{ eats, 0, 0.9 }, .{ trunk, 0, 0.8 } }, 1.7));
}

// links crawl and hang in the trunk
fn crawls(gpa: Gpa, take: Deed) !Samples {
    const long = 0.87;
    return voiced(try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .wood,
        .speed = &.{ .{ 0, 40 }, .{ long, 24 } },
        .chokes = 0.22,
    }));
}

// he heaves, it leaps a tooth of the sprocket
fn leaps(gpa: Gpa, take: Deed) !Samples {
    return voiced(try jerk(gpa, take.gone, take.seed, 0.012, 160));
}

// once it runs again the trunk is nothing: the bite climbs out of the wood into the air
fn frees(gpa: Gpa, take: Deed) !Samples {
    const long = 0.154;
    return voiced(try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .wood,
        .speed = &.{ .{ 0, 50 }, .{ long, 215 } },
        .vol = &.{ .{ 0, 0.5 }, .{ long, 1 } },
        .chokes = 0.04,
    }));
}

// the crown comes down, the trunk under it: the one sound of his that is no chain
fn tree(gpa: Gpa, take: Deed) !Samples {
    const leaves = try matter.rush(gpa, take.seed, 0.34, &.{ .{ 0, 800 }, .{ 0.34, 260 } }, 0.7, &.{
        .{ 0, 0.4 }, .{ 0.02, 1 }, .{ 0.34, 0 },
    });
    const trunk = try matter.struck(gpa, 0.34, &.{
        .{ 83, 1, 0.24 }, .{ 151, 0.9, 0.16 }, .{ 317, 0.5, 0.08 }, .{ 690, 0.25, 0.03 },
    }, 0.005);
    return matter.sum(gpa, &.{ .{ trunk, 0, 0.85 }, .{ leaves, 0.02, 0.4 } });
}

// teeth out: 1 one, it rings off; 2 a row, the chain folds up on itself; 3 they fly and it whips
fn breaks(gpa: Gpa, take: Deed) !Samples {
    const hit = try matter.struck(gpa, 0.2, &.{
        .{ 134, 0.8, 0.09 },  .{ 312, 1, 0.09 },      .{ 566, 0.9, 0.07 }, .{ 918, 0.7, 0.05 },
        .{ 1490, 0.5, 0.03 }, .{ 2660, 0.35, 0.014 },
    }, 0.0009);
    const list = try gpa.alloc(matter.Part, 1 + 3 * take.gone);
    list[0] = .{ hit, 0, 1 };
    var rng: Rng = .init(take.seed);
    // a tooth snaps, and where it falls is heard after
    for (0..take.gone) |k| {
        const at = 0.045 * @as(f32, @floatFromInt(k));
        const off = 0.85 + 0.35 * signal.chance(&rng);
        const snap = try matter.struck(gpa, 0.07, &.{
            .{ 1180 * off, 1, 0.03 }, .{ 2590 * off, 0.8, 0.016 }, .{ 640 * off, 0.7, 0.03 },
        }, 0.0004);
        const flies = try matter.struck(gpa, 0.05, &.{
            .{ 1750 * off, 1, 0.016 }, .{ 820 * off, 0.8, 0.012 },
        }, 0.0007);
        list[1 + 3 * k] = .{ snap, at, 0.8 };
        list[2 + 3 * k] = .{ flies, 0.19 + 1.7 * at + 0.05 * signal.chance(&rng), 0.2 };
        list[3 + 3 * k] = .{ flies, 0.27 + 2.3 * at + 0.04 * signal.chance(&rng), 0.11 };
    }
    return voiced(try cast(gpa, list, 2));
}

// the brake band shuts on the drum; the chain comes to rest link by link
fn brakes(gpa: Gpa, take: Deed) !Samples {
    const long = 0.32;
    const band = try matter.rush(gpa, take.seed, 0.12, &.{ .{ 0, 1150 }, .{ 0.12, 480 } }, 2.2, &.{
        .{ 0, 1 }, .{ 0.05, 0.7 }, .{ 0.12, 0 },
    });
    rattled(band, take.seed, &.{ .{ 0, 120 }, .{ 0.12, 45 } }, 0.7);
    const rests = try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 170 }, .{ 0.1, 55 }, .{ long, 11 } },
        .vol = &.{ .{ 0, 1 }, .{ long, 0.55 } },
    });
    return voiced(try matter.sum(gpa, &.{ .{ rests, 0, 0.7 }, .{ band, 0, 0.35 } }));
}

// into what is no tree: the bar rings, the chain jams and runs out
fn crash(gpa: Gpa, take: Deed) !Samples {
    const bar = try matter.struck(gpa, 0.26, &.{
        .{ 112, 1, 0.14 }, .{ 312, 1, 0.1 }, .{ 566, 0.8, 0.08 }, .{ 918, 0.6, 0.05 },
    }, 0.0012);
    const jams = try turning(gpa, .{
        .seconds = 0.36,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 200 }, .{ 0.05, 40 }, .{ 0.36, 13 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.36, 0.4 } },
        .chokes = 0.1,
    });
    return voiced(try cast(gpa, &.{ .{ bar, 0, 1 }, .{ jams, 0, 0.5 } }, 1.8));
}

fn trips(gpa: Gpa, take: Deed) !Samples {
    return voiced(try jerk(gpa, take.gone, take.seed, 0.02, 200));
}

// the bar goes in the ground: earth in the teeth
fn falls(gpa: Gpa, take: Deed) !Samples {
    const bar = try matter.struck(gpa, 0.18, &.{
        .{ 119, 1, 0.1 }, .{ 312, 0.7, 0.07 }, .{ 566, 0.5, 0.05 },
    }, 0.003);
    const earth = try turning(gpa, .{
        .seconds = 0.2,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .wood,
        .speed = &.{ .{ 0, 200 }, .{ 0.2, 70 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.2, 0.3 } },
        .chokes = 0.1,
    });
    matter.muffle(earth, &.{ .{ 0, 1500 }, .{ 0.2, 500 } });
    return voiced(try cast(gpa, &.{ .{ bar, 0, 0.9 }, .{ earth, 0, 0.7 } }, 1.5));
}

// he lies there and it runs on in the ground: it digs, chokes, digs
fn digs(gpa: Gpa, take: Deed) !Samples {
    const long = 1.5;
    const earth = try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .wood,
        .speed = &.{ .{ 0, 70 }, .{ 0.4, 120 }, .{ 0.6, 45 }, .{ 1.1, 130 }, .{ long, 70 } },
        .vol = &.{ .{ 0, 0.8 }, .{ 0.4, 1 }, .{ 0.6, 0.6 }, .{ 1.1, 1 }, .{ long, 0.8 } },
        .chokes = 0.06,
    });
    matter.muffle(earth, &.{.{ 0, 1300 }});
    signal.level(earth, 0.9);
    return voiced(earth);
}

// it is torn out of his hand and races in the air
fn death(gpa: Gpa, take: Deed) !Samples {
    const torn = try matter.struck(gpa, 0.34, &.{
        .{ 112, 1, 0.2 },     .{ 312, 1, 0.16 }, .{ 566, 0.8, 0.12 }, .{ 918, 0.7, 0.08 },
        .{ 2140, 0.4, 0.03 },
    }, 0.001);
    const races = try turning(gpa, .{
        .seconds = 0.3,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 240 }, .{ 0.3, 170 } },
        .vol = &.{ .{ 0, 1 }, .{ 0.3, 0 } },
    });
    return voiced(try cast(gpa, &.{ .{ torn, 0, 1 }, .{ races, 0.02, 0.5 } }, 2));
}

// it lands and comes round on its own
fn round(gpa: Gpa, take: Deed) !Samples {
    const long = 0.39;
    return voiced(try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .speed = &.{ .{ 0, 70 }, .{ 0.12, 120 }, .{ long, 210 } },
        .vol = &.{ .{ 0, 0.6 }, .{ 0.05, 0.25 }, .{ long, 1 } },
    }));
}

// and eats through iron: the loudest it ever was
fn through(gpa: Gpa, take: Deed) !Samples {
    const long = 0.264;
    const eats = try turning(gpa, .{
        .seconds = long,
        .teeth = take.gone,
        .seed = take.seed,
        .meets = .iron,
        .speed = &.{ .{ 0, 230 }, .{ long * 0.6, 150 }, .{ long, 190 } },
        .chokes = 0.02,
    });
    const body = try matter.struck(gpa, long, &.{
        .{ 87, 1, 0.24 }, .{ 163, 1, 0.2 }, .{ 298, 0.8, 0.14 },
    }, 0.002);
    return voiced(try cast(gpa, &.{ .{ eats, 0, 1 }, .{ body, 0, 0.8 } }, 3.4));
}

// it leaves the bar: only link on link, thick, then a few, then the last
fn pours(gpa: Gpa, take: Deed) !Samples {
    return voiced(try heap(gpa, take.seed, 0.62));
}

fn heap(gpa: Gpa, seed: u32, seconds: f32) !Samples {
    const out = try signal.silence(gpa, seconds + 0.06);
    var rng: Rng = .init(seed);
    const thins: Curve = &.{ .{ 0, 65 }, .{ 0.25, 95 }, .{ seconds, 9 } };
    var now: f32 = 0;
    while (now < seconds) : (now += (0.5 + signal.chance(&rng)) / Throat.at(thins, now)) {
        const off = 0.8 + 0.55 * signal.chance(&rng);
        // the deeper the heap, the duller
        const link = try matter.struck(gpa, 0.05, &.{
            .{ 470 * off, 1, 0.025 }, .{ 1090 * off, 0.8, 0.02 }, .{ 2030 * off, 0.45, 0.012 },
        }, 0.0008);
        signal.add(out, link, now, 0.3 + 0.4 * signal.chance(&rng));
    }
    signal.level(out, 0.9);
    signal.ends(out, 0.001, 0.02);
    return out;
}

fn down(gpa: Gpa, _: Deed) !Samples {
    return voiced(try matter.struck(gpa, 0.24, &.{
        .{ 78, 1, 0.16 }, .{ 141, 0.8, 0.1 }, .{ 290, 0.5, 0.05 },
    }, 0.005));
}

fn last(gpa: Gpa, _: Deed) !Samples {
    return voiced(try matter.struck(gpa, 0.12, &.{
        .{ 610, 1, 0.05 }, .{ 1430, 0.7, 0.03 }, .{ 2480, 0.3, 0.014 },
    }, 0.0009));
}

// two jerks at the slack, then link by link it is still again
fn notice(gpa: Gpa, take: Deed) !Samples {
    const rests = try turning(gpa, .{
        .seconds = 0.26,
        .seed = take.seed,
        .speed = &.{ .{ 0, 60 }, .{ 0.26, 14 } },
        .vol = &.{ .{ 0, 0.7 }, .{ 0.26, 0.4 } },
    });
    return voiced(try matter.sum(gpa, &.{
        .{ try jerk(gpa, 0, take.seed, 0.04, 90), 0, 0.6 },
        .{ try jerk(gpa, 0, take.seed + 5, 0.03, 130), 0.1, 0.9 },
        .{ rests, 0.14, 0.45 },
    }));
}

// what catches and lets go, never twice alike; `depth` 1 shuts it whole
fn rattled(samples: Samples, seed: usize, hz: Curve, depth: f32) void {
    var rng: Rng = .init(@as(u32, @truncate(seed)) *% 7717 +% 3);
    var phase: f32 = 1;
    var long: f32 = 1;
    var most: f32 = 1;
    var gate: f32 = 1;
    for (samples, 0..) |*sample, i| {
        phase += Throat.at(hz, signal.seconds_at(i)) / signal.rate / long;
        if (phase >= 1) {
            phase -= 1;
            long = 0.55 + 0.9 * signal.chance(&rng);
            most = 0.45 + 0.55 * signal.chance(&rng);
        }
        const wanted = 1 - depth * (1 - most * @exp(-2.6 * phase));
        gate += (wanted - gate) * 0.025;
        sample.* *= gate;
    }
}

// a clip out of its parts, louder than their sum would be: the peaks give way, not the body
fn cast(gpa: Gpa, list: []const matter.Part, much: f32) !Samples {
    const all = try matter.sum(gpa, list);
    signal.level(all, 1);
    for (all) |*sample| sample.* = std.math.tanh(sample.* * much) / std.math.tanh(much);
    signal.level(all, 0.9);
    return all;
}

// less of what only a big speaker has, more of what tells teeth from bar
fn voiced(samples: Samples) Samples {
    var deep: signal.Filter = .{};
    var over: signal.Filter = .{};
    var most: f32 = 1e-6;
    var before: f32 = 1e-6;
    for (samples) |*sample| {
        before = @max(before, @abs(sample.*));
        const low = deep.next(sample.*, 150, 0.7).low;
        sample.* += 0.9 * over.next(sample.*, 1500, 0.7).high - 0.35 * low;
        most = @max(most, @abs(sample.*));
    }
    return signal.scaled(samples, @min(before, 0.95) / most);
}

fn low_cut(samples: Samples, hz: f32) void {
    var filter: signal.Filter = .{};
    for (samples) |*sample| sample.* = filter.next(sample.*, hz, 0.7).high;
}
