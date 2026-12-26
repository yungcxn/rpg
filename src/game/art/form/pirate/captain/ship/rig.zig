//! her masts, shrouds and square cloth: empty it hangs and flaps, full it stands out to the bow

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const soft = @import("../../gun/piece/soft.zig");
const Color = palette.Color;

/// how the wind stands in it: `fill` 0 to 1 full, `luff` 0 to 1 how a shot shakes it
const Wind = struct { t: f64, fill: f64, luff: f64 };

const Mast = struct { at: i32, wide: f64 };
const masts = [3][]const Mast{
    &.{.{ .at = 36, .wide = 19 }},
    &.{ .{ .at = 30, .wide = 20 }, .{ .at = 68, .wide = 17 } },
    &.{ .{ .at = 26, .wide = 16 }, .{ .at = 63, .wide = 23 }, .{ .at = 99, .wide = 18 } },
};
const mast_top = -73;
const deck = -14;

const Sail = struct { yard: i32, share: f64, high: f64 };
const sails = [3]Sail{
    .{ .yard = -34, .share = 1, .high = 16 },
    .{ .yard = -51, .share = 0.84, .high = 16 },
    .{ .yard = -65, .share = 0.6, .high = 12 },
};

/// its lit edge, its folds, its body
const Cloth = struct { edge: Color, fold: Color, body: Color };
const cloths = [3]Cloth{
    .{ .edge = .sky, .fold = .navy, .body = .blue },
    .{ .edge = .blue, .fold = .ink, .body = .navy },
    .{ .edge = .orange, .fold = .wine, .body = .red },
};

pub fn draw(canvas: anytype, level: u2, wind: Wind) void {
    for (masts[level - 1], 0..) |mast, j| {
        var y: i32 = mast_top;
        while (y < deck) : (y += 1) {
            canvas.put(mast.at, y, .rust);
            canvas.put(mast.at + 1, y, .ink);
        }
        shrouds(canvas, mast, wind.t * 0.09 + cyborg_ink.float(j) * 2);
        for (sails, &cuts[level - 1][j]) |sail, *cut|
            spread(canvas, cut, mast, sail, wind, cyborg_ink.float(j));
        flag(canvas, level, .{
            .at = .{ mast.at + 1, mast_top },
            .long = 15,
            .high = 5,
            .seed = @intCast(j),
            .way = 1,
        }, wind.t);
    }
}

fn shrouds(canvas: anytype, mast: Mast, beat: f64) void {
    const swing = trig.sin(beat) * 1.3;
    var a: i32 = 0;
    while (a < 17) : (a += 1) {
        const y = -36 + @divFloor(a * 5, 4);
        const s = whole(swing * trig.sin(cyborg_ink.float(a) * (std.math.pi / 17.0)));
        canvas.put_under(mast.at - a + s, y, .ink);
        canvas.put_under(mast.at + a + s, y, .ink);
    }
}

const most_across = 48;
const most_down = 20;

// a sail's cloth, its columns side by side, its yard over it: all of it no wind moves
const Cut = struct {
    // its first column from the mast, and how many
    from: i32,
    count: usize,
    flat: [most_across]f64,
    // the way it hangs loose on each column
    way: [2][most_across]f64,
    // px the wind takes off its length as it fills it, and those its torn hem lacks
    drawn_up: [most_across]f64,
    hem: [most_across]f64,
    torn: [most_across]f64,
    // the columns with no hole, row by row
    whole_cloth: [most_down]u64,
    // slack, and full with the light on it
    colors: [2][most_down][64]u8,

    fn of(comptime level: u2, comptime mast: Mast, comptime sail: Sail) Cut {
        const tones = cloths[level - 1];
        const wide = mast.wide * sail.share;
        const half = whole(wide);
        var out: Cut = undefined;
        out.from = 1 - half;
        out.count = @intCast(2 * half - 1);
        var hem: soft.Row = .init(cyborg_ink.float(sail.yard), 3);
        const grain: u32 = @bitCast(mast.at + sail.yard);
        out.whole_cloth = @splat(0);
        out.colors = @splat(@splat(@splat(0)));
        for (0..most_across) |column| {
            const a = out.from + @as(i32, @intCast(column));
            const across = cyborg_ink.float(a);
            const off = across / wide;
            const is_torn = number.noise(@divFloor(a, 3), sail.yard, @intCast(mast.at)) < 0.17;
            out.flat[column] = 1 - off * off * 0.5;
            out.way[0][column] = trig.cos(across * 0.12);
            out.way[1][column] = trig.sin(across * 0.12);
            out.drawn_up[column] = 2.5 * (1 - off * off);
            out.hem[column] = 3.5 * hem.at(across * 1.3 + cyborg_ink.float(mast.at));
            out.torn[column] = if (is_torn) 5 else 0;
            if (column >= out.count) continue;
            for (1..most_down) |row| {
                const b: i32 = @intCast(row);
                const eaten = number.noise(@divFloor(a + 40, 2), @divFloor(b, 3), grain) < 0.06;
                if (!eaten) out.whole_cloth[row] |= @as(u64, 1) << @intCast(column);
                const ridge = across - cyborg_ink.float(b) * 0.5 + wide * 0.5;
                const edge = b < 2 or across < 3 - wide;
                const fold = @mod(a + @divFloor(b, 4), 6) == 0;
                const dull = if (fold) tones.fold else tones.body;
                const shines = !fold and level == 3 and ridge > 0 and ridge < 4;
                out.colors[0][row][column] = @backingInt(if (edge) tones.edge else dull);
                out.colors[1][row][column] = @backingInt(if (edge or shines) tones.edge else dull);
            }
        }
        return out;
    }
};

const cuts = blk: {
    @setEvalBranchQuota(1_000_000);
    var out: [3][3][sails.len]Cut = undefined;
    for (masts, &out, 1..) |all, *of_level, level| {
        for (all, of_level[0..all.len]) |mast, *of_mast| {
            for (sails, of_mast) |sail, *cut| cut.* = .of(level, mast, sail);
        }
    }
    break :blk out;
};

fn spread(canvas: anytype, cut: *const Cut, mast: Mast, sail: Sail, wind: Wind, j: f64) void {
    const half = whole(mast.wide * sail.share);
    var a = -half;
    while (a <= half) : (a += 1) canvas.put(mast.at + a, sail.yard, .rust);
    // the columns that reach down to each row
    var reach: [most_down]u64 = @splat(0);
    const waves = 1.1 - wind.fill * 0.7 + wind.luff;
    for (0..cut.count) |column| {
        const across = cyborg_ink.float(cut.from + @as(i32, @intCast(column)));
        const flaps = trig.sin(wind.t * 0.23 + across * 0.35 + j);
        const long = sail.high - cut.drawn_up[column] * wind.fill - cut.hem[column] -
            cut.torn[column] + flaps * waves;
        const end: usize = @intCast(std.math.clamp(whole(long), 1, most_down));
        reach[end - 1] |= @as(u64, 1) << @intCast(column);
    }
    var row: usize = most_down - 1;
    while (row > 0) : (row -= 1) reach[row - 1] |= reach[row];

    const flat: @Vector(most_across, f64) = cut.flat;
    const way = [2]@Vector(most_across, f64){ cut.way[0], cut.way[1] };
    const colors = &cut.colors[@intFromBool(wind.fill > 0.6)];
    const per_high = 1 / sail.high;
    for (1..most_down) |b| {
        const there = reach[b] & cut.whole_cloth[b];
        if (there == 0) continue;
        // the sine that runs through it, a row and a column taken apart
        const turn = cyborg_ink.float(b) * 0.3 - wind.t * 0.28;
        const down = cyborg_ink.float(b) * per_high;
        const loose = (1.7 - wind.fill + wind.luff * 1.5) * down;
        const full = wind.fill * 5 * trig.sin(@min(1, down * 1.1) * std.math.pi * 0.62);
        const across: @Vector(most_across, f64) = @splat(trig.sin(turn) * loose);
        const along: @Vector(most_across, f64) = @splat(trig.cos(turn) * loose);
        const filled: @Vector(most_across, f64) = @splat(full);
        const stands = filled * flat + across * way[0] + along * way[1];
        const whole_only: @Vector(most_across, f64) = @splat(0x1.8p52);
        const out: @Vector(most_across, i8) = @intFromFloat((stands + whole_only) - whole_only);
        // where two columns fall on one px the one nearer to the bow is seen
        var px: i32 = @reduce(.Max, out);
        const last = @reduce(.Min, out);
        const y = sail.yard + @as(i32, @intCast(b));
        while (px >= last) : (px -= 1) {
            const same = out == @as(@Vector(most_across, i8), @splat(@intCast(px)));
            const bits = there & @as(@Int(.unsigned, most_across), @bitCast(same));
            if (bits != 0) canvas.put_row(mast.at + cut.from + px, y, bits, &colors[b]);
        }
    }
}

pub const Flag = struct { at: [2]i32, long: i32, high: f64, seed: u32, way: i32 };

/// it runs out in the wind, its end torn
pub fn flag(canvas: anytype, level: u2, own: Flag, t: f64) void {
    const tones = cloths[level - 1];
    const per_long = 1 / cyborg_ink.float(own.long);
    var i: i32 = 0;
    while (i < own.long) : (i += 1) {
        const turn = cyborg_ink.float(i) * 0.55 - t * 0.3 + cyborg_ink.float(own.seed);
        const far = cyborg_ink.float(i) * per_long;
        const off = trig.sin(turn) * far * 2.4;
        const fold = trig.cos(turn) < -0.3;
        const high = own.high * (1 - 0.35 * far);
        var b: i32 = 0;
        while (cyborg_ink.float(b) < high) : (b += 1) {
            if (i > own.long - 5 and number.noise(i, b, 7 + own.seed) < 0.4) continue;
            const dull = if (fold) tones.fold else tones.body;
            canvas.put(
                own.at[0] + own.way * i,
                own.at[1] + whole(off + cyborg_ink.float(b)),
                if (b == 0) tones.edge else dull,
            );
        }
    }
}

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}
