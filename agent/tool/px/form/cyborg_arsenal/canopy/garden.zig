//! the garden: hung on the cloth he sows its ribs, the cane in the earth makes each a flower

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const parts = @import("parts.zig");
const scenery = @import("scenery.zig");

const Beat = scenery.Beat;
const Fx = scenery.Fx;
const float = kit.float;
const ground = kit.ground;
// a rib is pushed out of the hem, hangs there for a frame, falls
const hangs_for = 4;
const falls_for = 9;
const home_for = 10;
const apart = 9;

// one seed every `apart` frames of the glide, then the cane: the nearest opens first
const Bed = struct {
    seeds: usize,
    foes: []const ?usize,
    size: f64 = 0.7,
    fan: f64 = 180,
    shuts: bool = false,
    // the heavy's tap: all at once
    together: bool = false,
    sow: []const u8 = "sow",
    bloom: []const u8 = "bloom",

    fn sown(bed: Bed, k: usize) scenery.When {
        return .{ bed.sow, @intCast(k * apart + 1) };
    }

    fn opened(bed: Bed, k: usize) scenery.When {
        const order: usize = if (bed.together) 0 else bed.seeds - 1 - k;
        return .{ bed.bloom, @intCast(2 + 3 * order) };
    }

    fn home(bed: Bed, k: usize) scenery.When {
        const stood: i16 = if (bed.shuts) 19 else 12;
        return .{ bed.bloom, bed.opened(k)[1] + stood };
    }
};

fn sows(comptime tag: []const u8, comptime seeds: usize, comptime go: f64) [seeds + 1]Beat {
    var out: [seeds + 1]Beat = undefined;
    for (&out, 0..) |*beat, k| beat.* = .{
        .move = parts.mixed,
        .f = 7 + k % 2,
        .hold = if (k == seeds) 6 else apart,
        .go = if (k == seeds) 0 else go,
        .out = null,
        .lift = 19,
        .aim = if (k % 2 == 0) -80 else -92,
        .open = 1,
        .tag = if (k == 0) tag else "",
    };
    return out;
}

fn gone_of(comptime beds: []const Bed) fn (scenery.Play, usize) f64 {
    return struct {
        fn gone(play: scenery.Play, t: usize) f64 {
            var out: f64 = 0;
            for (beds) |bed| for (0..bed.seeds) |k| {
                if (play.age(t, bed.sown(k)) == null) continue;
                if ((play.age(t, bed.home(k)) orelse 0) >= home_for) continue;
                out += 1 / float(@max(3, bed.seeds));
            };
            return out;
        }
    }.gone;
}

fn grown(play: scenery.Play, c: Canvas, t: usize, bed: Bed) void {
    const level = play.set.level;
    for (0..bed.seeds) |k| {
        const born = play.when(bed.sown(k));
        const now = kit.since(t, born) orelse continue;
        const from = cane.rib_end(play.states[@min(t, born + hangs_for - 1)].look, 1);
        const lies = @min(t, play.when(bed.opened(k)));
        const foe = bed.foes[k];
        const x = if (foe) |index| play.foe(index, lies).x else from[0];
        const deep: f64 = if (foe == null) -1 else 9;
        const out = cane.rib_long * @min(1, float(now + 1) / (hangs_for - 1));
        const falls = now >= hangs_for;
        const u = if (falls) @min(1, float(now + 1 - hangs_for) / (falls_for - hangs_for)) else 0;
        const top = from[1] + out;
        var at = [2]f64{ from[0] + (x - from[0]) * u, top + (ground - deep - top) * u * u };
        var aim: f64 = 90;
        if (play.age(t, bed.home(k))) |back| {
            if (back >= home_for) continue;
            const part = float(back + 1) / home_for;
            const look = play.states[t].look;
            at = kit.mix(at, kit.polar(look.at, look.aim, 12), part * part);
            at[1] -= 22 * @sin(part * std.math.pi);
            aim += 360 * part;
        } else if (now >= falls_for) aim += 8 * @sin(float(now) * 2) * @max(0, 1 - float(now) / 17);
        if (falls and now < falls_for) {
            const far = @min(12, (at[1] - top) * 0.7);
            const head = at[1] - cane.rib_long;
            kit.bar(play.layer, .{ at[0], head - far }, .{ at[0], head }, 0.6, 3, &.{
                .peach, cane.accents[level][1],
            });
            kit.lay(c, play.layer, .purple, ground + 1);
        } else if (now >= falls_for and now < falls_for + 9) {
            kit.clods(c, .{ x, ground }, now - falls_for, k, .{
                .n = 3,
                .up = 1.8,
                .out = 1.2,
                .grass = true,
            });
        }
        // one that only opens is gone before the third after it stands
        if (play.age(t, bed.opened(k))) |age| cane.flower(c, play.layer, x, if (bed.shuts)
            age
        else
            age + (age -| 4) / 2, .{
            .leaves = 5,
            .size = bed.size,
            .shuts = bed.shuts,
            .fan = bed.fan,
            .lined = false,
            .motes = 1,
            .level = level,
        });
        cane.rib(play.layer, at, aim, @sin(float(t) * 0.5 + float(k)), level, out);
        kit.lay(c, play.layer, .ink, ground + 1);
    }
}

fn played(
    cast: kit.Cast,
    out: []Canvas,
    comptime beds: []const Bed,
    comptime set: scenery.Set,
) !void {
    var full = set;
    full.move = "um_cane";
    full.gone = gone_of(beds);
    full.under = struct {
        fn under(play: scenery.Play, c: Canvas, t: usize) !void {
            for (beds) |bed| grown(play, c, t, bed);
        }
    }.under;
    try scenery.play_set(cast, out, full);
}

fn root(comptime tag: []const u8) [2]Fx {
    return .{
        .{ .at = .{ tag, 0 }, .on = .{ .feet = 4 }, .what = .{ .dust = 16 } },
        .{ .at = .{ tag, 0 }, .on = .{ .feet = 4 }, .what = .{
            .clods = .{ .n = 6, .up = 2.8, .out = 2.4, .grass = true },
        } },
    };
}

fn planted(comptime tag: []const u8, comptime kneels: u8) [7]Beat {
    var out = parts.earthed(tag, null, 0, 0) ++ parts.stands_up(0);
    out[0].go = 0;
    out[3].hold = kneels;
    return out;
}

// the rib that stuck in him
fn stuck(comptime tag: []const u8, comptime k: usize) scenery.Blow {
    return .{ .at = .{ tag, k * apart + 1 + falls_for }, .push = 0, .hurt = 14 };
}

// then its flower throws him
fn up_from(comptime tag: []const u8, comptime late: i16, comptime push: f64) scenery.Blow {
    return .{ .at = .{ tag, late }, .push = push, .up = 2.8, .held = false };
}

// the same, high over the flowers
fn high_from(comptime late: i16, comptime push: f64) scenery.Blow {
    return .{ .at = .{ "bloom", late }, .push = push, .up = 4, .held = false };
}

pub fn light_1(cast: kit.Cast, out: []Canvas) !void {
    try played(cast, out, &.{.{ .seeds = 2, .fan = 120, .foes = &.{ 0, null } }}, .{
        .move = "",
        .start = 52,
        .beats = &([_]Beat{ scenery.idle(12), parts.start[1] } ++ parts.hop(14) ++
            sows("sow", 2, -16) ++ planted("bloom", 16)),
        .foes = &.{.{
            .x = 108,
            .walks = &.{.{ .at = .{ "low", -18 }, .hold = 18, .go = -26 }},
            .jabs = &.{.{ .at = .{ "up", 5 }, .blocked = false }},
            .blows = &.{ stuck("sow", 0), up_from("bloom", 6, 22) },
        }},
        .fx = &(parts.taken_off("up") ++ root("bloom") ++
            parts.hit(.{ "bloom", 6 }, 0, 9, false)),
    });
}

pub fn light_2(cast: kit.Cast, out: []Canvas) !void {
    const foes = [_]?usize{ 0, null, 1, null };
    try played(cast, out, &.{.{ .seeds = 4, .size = 0.8, .fan = 120, .foes = &foes }}, .{
        .move = "",
        .start = 84,
        .level = 2,
        .beats = &(parts.start ++ parts.hop(24) ++ sows("sow", 4, -17) ++ planted("bloom", 14)),
        .foes = &.{
            .{
                .x = 153,
                .walks = &.{.{ .at = .{ "up", 0 }, .hold = 16, .go = -24 }},
                .blows = &.{ stuck("sow", 0), high_from(12, 20) },
            },
            .{
                .x = 116,
                .jabs = &.{.{ .at = .{ "up", 5 }, .blocked = false }},
                .walks = &.{.{ .at = .{ "up", 7 }, .hold = 26, .go = -30 }},
                .blows = &.{ stuck("sow", 2), high_from(5, 26) },
            },
        },
        .fx = &(parts.taken_off("up") ++ root("bloom") ++
            parts.hit(.{ "bloom", 5 }, 1, 9, false) ++ parts.hit(.{ "bloom", 12 }, 0, 9, false)),
    });
}

pub fn light_3(cast: kit.Cast, out: []Canvas) !void {
    const foes = [_]?usize{ 0, null, null, 1, null };
    try played(cast, out, &.{.{ .seeds = 5, .size = 0.85, .fan = 120, .foes = &foes }}, .{
        .move = "",
        .start = 92,
        .level = 3,
        .beats = &([_]Beat{scenery.idle(5)} ++ parts.hop(26) ++ sows("sow", 5, -17) ++
            planted("bloom", 14)),
        .foes = &.{
            .{
                .x = 159,
                .walks = &.{.{ .at = .{ "up", 0 }, .hold = 16, .go = -24 }},
                .blows = &.{ stuck("sow", 0), high_from(15, 18) },
            },
            .{
                .x = 124,
                .jabs = &.{.{ .at = .{ "up", 5 }, .blocked = false }},
                .walks = &.{.{ .at = .{ "up", 7 }, .hold = 36, .go = -46 }},
                .blows = &.{ stuck("sow", 3), high_from(5, 30) },
            },
        },
        .fx = &(parts.taken_off("up") ++ root("bloom") ++
            parts.hit(.{ "bloom", 5 }, 1, 9, false) ++ parts.hit(.{ "bloom", 15 }, 0, 9, false)),
    });
}

// out of the knee straight up again, the cane pulled along
const up_again = [2]Beat{
    .{ .move = parts.wind, .f = 10, .hold = 4, .lift = 6, .aim = -10, .swings = true },
    .{ .move = parts.wind, .f = 2, .hold = 6, .lift = 21, .aim = -84, .open = 1 },
};

pub fn heavy_1(cast: kit.Cast, out: []Canvas) !void {
    const tap: Bed = .{
        .seeds = 1,
        .size = 0.8,
        .fan = 120,
        .together = true,
        .foes = &.{0},
        .sow = "tap",
        .bloom = "burst",
    };
    const bed: Bed = .{ .seeds = 2, .size = 0.9, .shuts = true, .foes = &.{ null, null } };
    try played(cast, out, &.{ tap, bed }, .{
        .move = "",
        .start = 72,
        .beats = &([_]Beat{scenery.idle(2)} ++ parts.hop(8) ++ sows("tap", 1, -10) ++
            planted("burst", 5)[0..4].* ++ up_again ++ sows("sow", 2, -18) ++
            planted("bloom", 18)),
        .foes = &.{.{
            .x = 98,
            .jabs = &.{.{ .at = .{ "up", 3 }, .blocked = false }},
            .walks = &.{.{ .at = .{ "sow", 14 }, .hold = 24, .go = -38 }},
            .blows = &.{
                stuck("tap", 0),
                .{ .at = .{ "burst", 3 }, .push = 24, .up = 2.8, .held = false, .lies = 4 },
                .{ .at = .{ "bloom", 7 }, .push = 0, .hurt = 11 },
                up_from("bloom", 19, 26),
            },
        }},
        .fx = &(parts.taken_off("up") ++ root("burst") ++ root("bloom") ++
            parts.hit(.{ "burst", 3 }, 0, 9, false) ++ parts.hit(.{ "bloom", 7 }, 0, 7, false) ++
            parts.hit(.{ "bloom", 19 }, 0, 10, false)),
    });
}

pub fn heavy_2(cast: kit.Cast, out: []Canvas) !void {
    const bed: Bed = .{ .seeds = 3, .shuts = true, .foes = &.{ null, null, null } };
    try played(cast, out, &.{bed}, .{
        .move = "",
        .start = 104,
        .level = 2,
        .beats = &(parts.start ++ parts.hop(0) ++ sows("sow", 3, -17) ++ planted("bloom", 24)),
        .foes = &.{.{
            .x = 142,
            .heavy = true,
            .blasts = &.{.{ "sow", 13 }},
            .misses = true,
            .walks = &.{.{ .at = .{ "sow", 6 }, .hold = 38, .go = -38 }},
            .blows = &.{
                .{ .at = .{ "bloom", 5 }, .push = 0, .hurt = 6 },
                .{ .at = .{ "bloom", 8 }, .push = 0, .hurt = 12 },
                .{ .at = .{ "bloom", 20 }, .push = 12, .hurt = 24 },
            },
        }},
        .fx = &(parts.taken_off("up") ++ root("bloom") ++
            parts.hit(.{ "bloom", 5 }, 0, 7, false) ++ parts.hit(.{ "bloom", 20 }, 0, 11, false)),
    });
}

pub fn heavy_3(cast: kit.Cast, out: []Canvas) !void {
    const foes = [_]?usize{ 0, null, null, null };
    const bed: Bed = .{ .seeds = 4, .size = 0.85, .shuts = true, .foes = &foes };
    try played(cast, out, &.{bed}, .{
        .move = "",
        .start = 90,
        .level = 3,
        .beats = &([_]Beat{scenery.idle(5)} ++ parts.hop(26) ++ sows("sow", 4, -17) ++
            planted("bloom", 26)),
        .foes = &.{
            .{
                .x = 156,
                .walks = &.{.{ .at = .{ "up", 0 }, .hold = 16, .go = -26 }},
                .blows = &.{
                    stuck("sow", 0),
                    .{ .at = .{ "bloom", 13 }, .push = 0, .hurt = 14 },
                    high_from(26, 22),
                },
            },
            .{
                .x = 122,
                .jabs = &.{.{ .at = .{ "up", 5 }, .blocked = false }},
                .walks = &.{.{ .at = .{ "up", 7 }, .hold = 38, .go = -40 }},
                .blows = &.{
                    .{ .at = .{ "bloom", 4 }, .push = 0, .hurt = 15 },
                    high_from(19, 16),
                },
            },
        },
        .fx = &(parts.taken_off("up") ++ root("bloom") ++
            parts.hit(.{ "bloom", 4 }, 1, 7, false) ++
            parts.hit(.{ "bloom", 13 }, 0, 7, false) ++
            parts.hit(.{ "bloom", 19 }, 1, 9, false) ++ parts.hit(.{ "bloom", 26 }, 0, 10, false)),
    });
}
