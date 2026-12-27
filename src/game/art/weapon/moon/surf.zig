//! the breaker: a bank of mist across the way, its crest falls over head by head, then it lies down

const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const SheetStrip = @import("engine:sheet/Strip.zig");
const grain = @import("../../base/grain.zig");
const foam = @import("foam.zig");
const Water = @import("Water.zig");

pub const Seen = struct {
    /// the way it rolls
    dir: SheetStrip.Dir,
    level: u2,
    /// px to each side of its middle, px high
    half: f64,
    high: f64,
    /// 0 to 1 it rises, to 2 its crest falls over, to 3 it lies down
    phase: f64,
    beat: f64,
    seed: i32,
    /// the crescent rides on its crest
    ridden: bool = false,
};

const Tones = struct { back: [3]Color, face: Color, deep: Color, foot: Color };
const tones = [3]Tones{
    .{ .back = .{ .snow, .sky, .sky }, .face = .blue, .deep = .blue, .foot = .blue },
    .{ .back = .{ .sky, .sky, .blue }, .face = .blue, .deep = .navy, .foot = .navy },
    .{ .back = .{ .sky, .blue, .navy }, .face = .navy, .deep = .navy, .foot = .purple },
};

pub fn draw(water: *Water, seen: Seen) void {
    const bank: Bank = .of(seen);
    // the nearest first
    if (seen.ridden and seen.phase > 0.4 and seen.phase < 2.5) rider(water, &bank);
    crest(water, &bank);
    foot(water, &bank);
    var aside = seen.half;
    while (aside >= -seen.half) : (aside -= 0.5) {
        const cut = bank.cut(aside);
        face_of(water, &bank, cut, aside);
        back_of(water, &bank, cut, aside);
    }
    water.close_holes();
    if (seen.level > 0) stars(water, seen.seed);
}

/// the bank cut through at a place across its way: its crest, the slopes behind and before it
const Cut = struct { high: f64, crest: f64, back: f64, face: f64 };

const Bank = struct {
    seen: Seen,
    side: bool,
    up: f64,
    lies: f64,
    high: f64,

    fn of(seen: Seen) Bank {
        const up = quick.pow_wide(@min(1, seen.phase), 0.7);
        const lies = std.math.clamp(seen.phase - 2, 0, 1);
        const sinks = 1 - 0.3 * std.math.clamp((seen.phase - 1.3) / 0.7, 0, 1) - 0.62 * lies;
        return .{
            .seen = seen,
            .side = seen.dir == .right or seen.dir == .left,
            .up = up,
            .lies = lies,
            .high = seen.high * up * sinks,
        };
    }

    fn cut(bank: *const Bank, aside: f64) Cut {
        const seen = bank.seen;
        const out = aside / seen.half;
        const away = if (bank.side) out * out else quick.pow_wide(@abs(out), 3.5);
        const end = quick.pow_wide(@max(0, 1 - away), 0.75);
        const seed: f64 = @floatFromInt(seen.seed);
        const sways = trig.sin(aside * 0.16 + seed + seen.beat * 0.06);
        const bows: f64 = if (bank.side) 0.5 else 0.16;
        const swings: f64 = if (bank.side) 2.2 else 3;
        return .{
            .high = bank.high * end * (0.86 + 0.14 * trig.sin(out * 5 + 1 + seen.beat * 0.35)),
            .crest = swings * sways - seen.half * bows * out * out,
            .back = (5 + bank.high * 0.5) * (0.55 + 0.45 * end),
            .face = (2 + bank.high * 0.5) * end + 0.5,
        };
    }

    fn at(bank: *const Bank, ahead: f64, aside: f64, up: f64) Water.Point {
        return .of(bank.seen.dir, ahead, aside, up);
    }
};

fn back_of(water: *Water, bank: *const Bank, cut: Cut, aside: f64) void {
    const seen = bank.seen;
    const steps: usize = @intFromFloat(@ceil(cut.back * 4));
    var nth = steps;
    while (nth > 0) {
        nth -= 1;
        const gone = @as(f64, @floatFromInt(nth)) / 4;
        const share = gone / cut.back;
        const ahead = cut.crest - cut.back + gone;
        const point = bank.at(ahead, aside, cut.high * (share * share * (3 - 2 * share)));
        const spot = water.free(point.x, point.y, point.ground) orelse continue;
        const torn = share < 0.5 and
            grain.soft(aside * 0.9, ahead * 0.25 - seen.beat * 0.2, seen.seed + 6) >
                0.22 + share * 1.7;
        if (torn) continue;
        const light = if (seen.dir != .up) grain.soft(
            aside * 0.5 + 2 * trig.sin(ahead * 0.5),
            ahead * 1.2 - seen.beat * 0.3,
            seen.seed + 2,
        ) else (1.25 - 0.5 * share) * grain.soft(
            aside * 0.9 + trig.sin(ahead * 0.4),
            ahead * 0.35 - seen.beat * 0.4,
            seen.seed + 2,
        );
        const own = &tones[seen.level].back;
        const lit = light > 0.78 or share > 0.93;
        const tone: usize = if (lit) 0 else 1 + @as(usize, @intFromBool(light <= 0.52));
        water.put(spot, own[tone], share <= 0.55);
    }
}

fn face_of(water: *Water, bank: *const Bank, cut: Cut, aside: f64) void {
    const own = &tones[bank.seen.level];
    const steps: usize = @intFromFloat(@ceil(cut.face * 4));
    var nth = steps + 1;
    while (nth > 0) {
        nth -= 1;
        const gone = @as(f64, @floatFromInt(nth)) / 4;
        const share = gone / cut.face;
        const height = cut.high * slope(@max(0, 1 - share));
        const point = bank.at(cut.crest + gone, aside, height);
        const spot = water.free(point.x, point.y, point.ground + 0.2) orelse continue;
        const low = if (share < 0.85) own.deep else own.foot;
        water.put(spot, if (share < 0.35) own.face else low, false);
    }
}

// what is left of its height at a share of its face, out of a table: a power a px is half its time
fn slope(left: f64) f64 {
    const at = left * slope_steps;
    const under: usize = @intFromFloat(at);
    const next = @min(slope_steps, under + 1);
    return slopes[under] + (slopes[next] - slopes[under]) * (at - @floor(at));
}
const slope_steps = 128;
const slopes = blk: {
    @setEvalBranchQuota(100_000);
    var out: [slope_steps + 1]f64 = undefined;
    for (&out, 0..) |*height, nth| height.* = std.math.pow(f64, @as(f64, nth) / slope_steps, 1.3);
    break :blk out;
};

// foam where it slides over the grass
fn foot(water: *Water, bank: *const Bank) void {
    const seen = bank.seen;
    const least, const largest = heads_wide(seen.high);
    var row: foam.Row = undefined;
    foam.across(&row, seen.half, least * 0.72, largest * 0.72, seen.seed + 5);
    var nth = row.n;
    while (nth > 0) {
        nth -= 1;
        const head = row.heads[nth];
        const cut = bank.cut(head.at);
        const i: f64 = @floatFromInt(nth);
        const laps = trig.sin(seen.beat * 0.5 + i * 2);
        foam.lump(water, bank.at(cut.crest + cut.face + head.hangs + laps, head.at, 0), 1, .{
            .wide = head.wide * (0.5 + 0.5 * bank.up) * (1 - 0.4 * bank.lies),
            .flat = 0.75,
            .colors = &foam.white,
            .seed = @intCast(nth + 3),
            .beat = seen.beat,
        });
    }
}

fn heads_wide(high: f64) [2]f64 {
    return .{ 2.2 + high * 0.1, 3 + high * 0.16 };
}

// each head leans, tips, falls at its own time and tears a veil down with it
fn crest(water: *Water, bank: *const Bank) void {
    const seen = bank.seen;
    const least, const largest = heads_wide(seen.high);
    var row: foam.Row = undefined;
    foam.across(&row, seen.half, least, largest, seen.seed);
    var nth = row.n;
    while (nth > 0) {
        nth -= 1;
        const head = row.heads[nth];
        const cut = bank.cut(head.at);
        const own: i32 = @intCast(nth);
        const fallen = std.math.clamp((seen.phase - 1 - head.falls * 0.5) / 0.5, 0, 1);
        const over = fallen * fallen * fallen;
        const wide = head.wide * (0.45 + 0.55 * bank.up) * (1 - 0.3 * bank.lies);
        const leans = head.hangs * 1.4 + 1;
        foam.lump(water, bank.at(
            cut.crest + leans + (cut.face + 2) * over,
            head.at,
            cut.high * (1 - over * over),
        ), 1.5, .{
            .wide = wide * (1 + 0.2 * over),
            .flat = 1 - 0.3 * over,
            .colors = &foam.white,
            .seed = own + 11,
            .beat = seen.beat,
        });
        if (over > 0.1) for ([_]u8{ 3, 2, 1, 0 }) |step| {
            const j: f64 = @floatFromInt(step);
            const way = over * j / 4;
            const strays = grain.soft(j * 3, @floatFromInt(nth), 7) - 0.5;
            foam.lump(water, bank.at(
                cut.crest + leans * way + (cut.face + 2) * way,
                head.at + strays * 4,
                cut.high * (1 - way * way),
            ), 1, .{
                .wide = wide * (0.45 + 0.1 * j) * (1 - bank.lies * 0.5),
                .flat = 0.9,
                .colors = if (step > 0) &foam.veil else &foam.white,
                .seed = own + 20 + step,
                .beat = seen.beat,
            });
        };
    }
}

// the crescent, tilted, its back the way it rolls: over the crest and down with it
fn rider(water: *Water, bank: *const Bank) void {
    const seen = bank.seen;
    const cut = bank.cut(0);
    const fallen = std.math.clamp((seen.phase - 1.2) / 0.8, 0, 1);
    const over = fallen * fallen * fallen;
    const at = bank.at(cut.crest + 3 + (cut.face + 4) * over, 0, cut.high * (1 - 0.85 * over) + 2);
    const wide: f64 = @floatFromInt(Water.whole(seen.half * 0.62 * @min(1, bank.up + 0.1)));
    const middle = [2]f64{ @floatFromInt(Water.whole(at.x)), @floatFromInt(Water.whole(at.y)) };
    var shape: [rider_side][rider_side]Color = undefined;
    // its edge lies a px out, what is beside that is asked for too
    const reach = @as(i32, @intFromFloat(wide)) + 2;
    std.debug.assert(reach < rider_middle);
    var y = -reach;
    while (y <= reach) : (y += 1) {
        var x = -reach;
        while (x <= reach) : (x += 1) {
            shape[@intCast(y + rider_middle)][@intCast(x + rider_middle)] =
                crescent(seen.dir, wide, @floatFromInt(x), @floatFromInt(y));
        }
    }
    const from: usize = @intCast(rider_middle + 1 - reach);
    const until: usize = @intCast(rider_middle + reach);
    for (from..until) |row| for (from..until) |column| {
        const own = shape[row][column];
        const edge = own == .clear and (shape[row][column - 1] != .clear or
            shape[row][column + 1] != .clear or shape[row - 1][column] != .clear or
            shape[row + 1][column] != .clear);
        if (own == .clear and !edge) continue;
        const across = @as(f64, @floatFromInt(column)) - rider_middle;
        const down = @as(f64, @floatFromInt(row)) - rider_middle;
        const ground = at.ground + seen.half;
        const spot = water.free(middle[0] + across, middle[1] + down, ground) orelse continue;
        water.put(spot, if (edge) .ink else own, false);
    };
}

const rider_middle = 32;
const rider_side = 2 * rider_middle;
const tilt = [2]f64{ 0.94, 0.34 };

fn crescent(dir: SheetStrip.Dir, wide: f64, x: f64, y: f64) Color {
    const out, const aside = switch (dir) {
        .right => .{ x, y },
        .left => .{ -x, y },
        .down => .{ y / Water.share_seen, x },
        .up => .{ -y / Water.share_seen, x },
    };
    const along = out * tilt[0] - aside * tilt[1];
    const across = aside * tilt[0] + out * tilt[1];
    const far = trig.hypot(along, across);
    const hollow = trig.hypot(along + wide * 0.46, across) - wide * 0.95;
    if (far > wide or hollow <= 0) return .clear;
    if (far > wide - 2.6) return .snow;
    if (far > wide - 4.6) return .sky;
    return if (hollow > 2) .blue else .navy;
}

fn stars(water: *Water, seed: i32) void {
    for (&water.colors, 0..) |*line, row| if (!water.empty(row)) for (line, 0..) |*color, column| {
        if (color.* != @backingInt(Color.navy)) continue;
        const x = @as(i32, @intCast(column)) - Water.middle[0];
        const y = @as(i32, @intCast(row)) - Water.middle[1];
        if (grain.at(x, y, seed) > 0.965) color.* = @backingInt(Color.snow);
    };
}

test "it stands as high as it is said to, falls over ahead and lies down" {
    const t = std.testing;
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
        var tops: [3]usize = undefined;
        for ([3]f64{ 1, 2, 2.9 }, &tops) |phase, *top| {
            var water: Water = undefined;
            water.begin();
            draw(&water, .{
                .dir = dir,
                .level = 1,
                .half = 25,
                .high = 17,
                .phase = phase,
                .beat = 6,
                .seed = 3,
            });
            top.* = for (0..Water.rows) |row| {
                if (!water.empty(row)) break row;
            } else Water.rows;
        }
        try t.expect(tops[0] > 0 and tops[0] < tops[2]);
        if (dir != .down) try t.expect(tops[0] < tops[1]);
    }
}
