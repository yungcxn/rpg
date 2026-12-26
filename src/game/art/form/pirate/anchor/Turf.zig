//! what is torn into the ground, till the grass eats it from the rim; wet it glints

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Turn = @import("forged/Turn.zig");
const Color = palette.Color;

pub const columns = 256;
pub const rows = 160;
const word = 64;

// a rank a px, 0: whole grass
px: [rows][columns]u8,
corner: [2]i32,
size: [2]usize,

const Turf = @This();

// the deeper covers the rest
const ranks = [_]Color{ .clear, .lime, .green, .rust, .wine, .navy, .ink };
const rank_of = rank_of: {
    var out: [16]u8 = @splat(0);
    for (ranks, 0..) |color, rank| out[@backingInt(color)] = rank;
    break :rank_of out;
};

/// how old a scar is and how long it lives, strip frames: 40 the light's trail; all of it is gone
/// after 1.1 of that
pub const Time = struct { age: u32, life: f64 = 40 };
pub const outlives = 1.1;

/// its floor, its rim, the grass thrown over
const Tones = struct { deep: Color = .navy, rim: Color = .wine, lip: Color = .rust };

/// room for all scars between two places, then each is torn in, oldest first, then `lay`
pub fn begin(turf: *Turf, from: [2]f64, to: [2]f64) void {
    const most = [2]f64{ columns, rows };
    for (&turf.corner, &turf.size, from, to, most) |*corner, *size, low, high, all| {
        corner.* = @intFromFloat(@floor(low));
        size.* = @intFromFloat(std.math.clamp(@ceil(high) - @floor(low) + 1, 1, all));
    }
    // down the columns: along the rows it would become one long call
    for (0..columns / word) |i| {
        for (turf.px[0..turf.size[1]]) |*row| row[word * i ..][0..word].* = @splat(0);
    }
}

fn put(turf: *Turf, x: i32, y: i32, color: Color, time: Time) void {
    const column = x - turf.corner[0];
    const row = y - turf.corner[1];
    if (column < 0 or row < 0 or column >= turf.size[0] or row >= turf.size[1]) return;
    const px = &turf.px[@intCast(row)][@intCast(column)];
    const rank = rank_of[@backingInt(color)];
    if (rank <= px.*) return;
    const share: f64 = if (color == .navy or color == .ink) 1 else 0.85;
    const lives = 0.55 + 0.55 * number.noise(@divFloor(x, 2), y, 4);
    if (cyborg_ink.float(time.age) < time.life * share * lives) px.* = rank;
}

/// a round hole, `wide` px to each side
pub fn hole(turf: *Turf, at: [2]f64, wide: f64, tones: Tones, time: Time) void {
    const x: i32 = @intFromFloat(number.half_even(at[0]));
    const y: i32 = @intFromFloat(number.half_even(at[1]));
    const across: i32 = @intFromFloat(number.half_even(wide) + 2);
    const down: i32 = @intFromFloat(number.half_even(wide * 0.6) + 1);
    // no noise is over 1
    const widest = (wide + 1.41) * (wide + 1.41);
    var deepest: u8 = 0;
    for ([_]Color{ tones.deep, tones.rim, tones.lip }) |tone|
        deepest = @max(deepest, rank_of[@backingInt(tone)]);
    var b = -down;
    while (b <= down) : (b += 1) {
        var rough: soft.Row = .init(at[1] + cyborg_ink.float(b), 3);
        const under = cyborg_ink.float(b) * (1.0 / 0.6);
        const line = y + b - turf.corner[1];
        if (line < 0 or line >= turf.size[1]) continue;
        var a = -across;
        while (a <= across) : (a += 1) {
            const right = cyborg_ink.float(a);
            const column = x + a - turf.corner[0];
            if (column < 0 or column >= turf.size[0]) continue;
            // cracks run over each other: most of it is torn as deep already
            const far = right * right + under * under;
            if (far >= 1.3 * 1.3 * widest or
                turf.px[@intCast(line)][@intCast(column)] >= deepest) continue;
            const reach = wide + rough.at(at[0] + right) * 1.4;
            const per = reach * reach;
            if (far < 0.95 * 0.95 * per) {
                const color = if (far < 0.55 * 0.55 * per) tones.deep else tones.rim;
                turf.put(x + a, y + b, color, time);
                continue;
            }
            if (far >= 1.3 * 1.3 * per or b >= 1) continue;
            if (number.noise(x + a, y + b, 0) < 0.7) turf.put(x + a, y + b, tones.lip, time);
        }
    }
}

/// a piece of a furrow. `run`: px of it before this one, so it bites and lets go, never one width
pub const Rip = struct { from: [2]f64, to: [2]f64, wide: f64, run: u32, tones: Tones = .{} };

/// how much `run` grows by it
pub fn steps(one: Rip) u32 {
    const far = trig.hypot(one.to[0] - one.from[0], one.to[1] - one.from[1]);
    return @intCast(@max(1, number.count_of(far)));
}

/// sods are thrown over on both its lips
pub fn rip(turf: *Turf, one: Rip, time: Time, seed: u32) void {
    const count = steps(one);
    const per = 1 / cyborg_ink.float(count);
    // it is broad across its way: up and down the field that is to the sides, seen in full
    const down = @abs(one.to[1] - one.from[1]);
    const upright = down > @abs(one.to[0] - one.from[0]);
    const across: usize = if (upright) 0 else 1;
    const broad = one.wide * @as(f64, if (upright) 1 / @as(f64, Turn.flat) else 1);
    var rolls: number.Rolls = .init(seed);
    var sways: soft.Row = .init(4, 12);
    var holds: soft.Row = .init(9, 17);
    var widths: soft.Row = .init(0, 31);
    for (0..count) |i| {
        const r = one.run + @as(u32, @intCast(i)) + 1;
        const run = cyborg_ink.float(r);
        const share = cyborg_ink.float(i) * per;
        const bite = holds.at(run * 0.28);
        if (bite < 0.41) continue;
        var place: [2]f64 = .{
            number.mix(one.from[0], one.to[0], share),
            number.mix(one.from[1], one.to[1], share),
        };
        place[across] += (sways.at(run * 0.5) - 0.5) * 3.4;
        const middle: [2]i32 = .{ Weave.px_of(place[0]), Weave.px_of(place[1]) };
        const wide = broad * (0.3 + 1.5 * widths.at(run * 0.7)) * @min(1, (bite - 0.41) * 7);
        const half: i32 = @intFromFloat(number.half_even(wide) + 1);
        var j = -half;
        while (j <= half) : (j += 1) {
            const off = @abs(cyborg_ink.float(j) + 0.3);
            var px = middle;
            px[across] += j;
            if (off > wide or number.noise(px[0], px[1], 5) >= 0.84) continue;
            const tone = if (off <= wide * 0.55) one.tones.deep else one.tones.rim;
            turf.put(px[0], px[1], tone, time);
        }
        if (r % 6 != 0) continue;
        const side: f64 = if (number.noise(@intCast(r), 1, 7) > 0.5) 1 else -1;
        const long = rolls.whole(2, 4);
        var sod = middle;
        sod[1 - across] += rolls.whole(-2, 2);
        sod[across] = Weave.px_of(place[across] + side * (wide + 2));
        turf.over(sod, long, time);
    }
}

// a sod, its grass down, its earth up
fn over(turf: *Turf, at: [2]i32, long: i32, time: Time) void {
    const reach = cyborg_ink.float(long) - 0.6;
    var v: i32 = -1;
    while (v <= 1) : (v += 1) {
        var u = -long;
        while (u <= long) : (u += 1) {
            const far = cyborg_ink.float(@abs(u)) + cyborg_ink.float(@abs(v)) * 1.6;
            const x = at[0] + u;
            const y = at[1] + v;
            if (far >= reach + number.noise(x, y, 9) * 1.4) continue;
            turf.put(x, y, if (v == 1 or @abs(u) == long) .green else .rust, time);
        }
    }
}

pub const Crater = struct {
    level: u2,
    size: f64,
    cracks: u8 = 6,
    /// black under a level that has none of its own
    water: bool = false,
    /// how many sods stand round it, about half of them seen: hole.zig
    slabs: u8 = 5,
};

/// the mark of a blow: 1 dry cracks, 2 a wet hole, 3 a black one
pub fn crater(turf: *Turf, at: [2]f64, how: Crater, time: Time, seed: u32) void {
    var rolls: number.Rolls = .init(seed);
    const dry = how.level < 3;
    const tones: Tones = .{
        .deep = ([3]Color{ .wine, .navy, .ink })[how.level - 1],
        .rim = if (dry) .green else .navy,
        .lip = if (dry) .lime else .green,
    };
    const part = std.math.tau / cyborg_ink.float(how.cracks);
    for (0..how.cracks) |i| {
        var aim = (cyborg_ink.float(i) + 0.3 + rolls.between(-0.2, 0.2)) * part;
        const long = rolls.between(13, 21) * how.size;
        const per_long = 1 / long;
        var r = 5 * how.size;
        while (r < long) {
            r += 1.3;
            aim += rolls.between(-0.22, 0.22);
            const wide = @as(f64, if (dry) 1.1 else 1.7) * (1 - r * per_long) + 0.3;
            const place = [2]f64{ at[0] + trig.cos(aim) * r, at[1] + trig.sin(aim) * r * 0.5 };
            turf.hole(place, wide, tones, time);
        }
    }
    const deep: Color = if (how.water or !dry) .ink else .navy;
    turf.hole(at, ([3]f64{ 4.6, 6, 9 })[how.level - 1] * how.size, .{ .deep = deep }, time);
}

/// lit by the hour. `wet`: 0 dry, 1 a glint, 2 water stands in it; `t`: strip frames, any count
/// `.lime`, `.green`, `.rust`, `.wine` are the ground's
pub fn lay(turf: *const Turf, on: anytype, wet: u2, t: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const light: f64 = if (wet == 2) 0.95 else 0.9;
    const pool: f64 = if (wet == 2) 0.78 else 0.55;
    for (turf.px[0..turf.size[1]], 0..) |*line, row| {
        const y = turf.corner[1] + @as(i32, @intCast(row));
        for (0..columns / word) |i| {
            const torn: @Vector(word, u8) = line[word * i ..][0..word].*;
            const shown: u64 = @bitCast(torn != @as(@Vector(word, u8), @splat(0)));
            if (shown == 0) continue;
            const x = turf.corner[0] + @as(i32, @intCast(word * i));
            var colors = colors_of(torn);
            var floor = if (wet > 0) @as(u64, @bitCast(torn >= navy_and_ink)) else 0;
            while (floor != 0) : (floor &= floor - 1) {
                const column = @ctz(floor);
                const own = x + column;
                const runs: i32 = @intCast(t / 9);
                const slow: i32 = @intCast(t / 12);
                if (number.noise(@divFloor(own + runs, 3), y, 8) > light)
                    colors[column] = @backingInt(Color.sky)
                else if (number.noise(@divFloor(own - slow, 4), y, 9) > pool)
                    colors[column] = @backingInt(Color.blue);
            }
            Weave.put_row(pen, .{ x, y }, shown, &colors);
        }
    }
}

const navy_and_ink: @Vector(word, u8) = @splat(rank_of[@backingInt(Color.navy)]);

fn colors_of(torn: @Vector(word, u8)) [word]u8 {
    var out: @Vector(word, u8) = @splat(0);
    for (ranks[1..], 1..) |color, rank| {
        const own = torn == @as(@Vector(word, u8), @splat(@intCast(rank)));
        out = @select(u8, own, @as(@Vector(word, u8), @splat(@backingInt(color))), out);
    }
    return out;
}

test "turf: a furrow up the field is as broad as one along it, never a line" {
    const t = std.testing;
    const Box = struct {
        low: *[2]f64,
        high: *[2]f64,
        pub fn put(box: @This(), x: f64, y: f64, _: Color) void {
            for (box.low, box.high, [2]f64{ x, y }) |*low, *high, own| {
                low.* = @min(low.*, own);
                high.* = @max(high.*, own);
            }
        }
    };
    var turf: Turf = undefined;
    for ([_][2]f64{ .{ 0, 60 }, .{ 60, 0 } }, [_]usize{ 0, 1 }) |to, across| {
        turf.begin(.{ -40, -40 }, .{ 100, 100 });
        turf.rip(.{ .from = .{ 0, 0 }, .to = to, .wide = 3, .run = 0 }, .{ .age = 0 }, 4);
        var low: [2]f64 = @splat(99);
        var high: [2]f64 = @splat(-99);
        turf.lay(Box{ .low = &low, .high = &high }, 0, 0);
        try t.expect(high[across] - low[across] > 10);
    }
}

test "turf: it keeps the px compared with the picked strips' own drawing, the grass takes it back" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    var turf: Turf = undefined;
    for (1..4) |level| for ([_]u32{ 0, 20, 34, 44 }) |age| {
        const so_far = sum;
        turf.begin(.{ 0, 20 }, .{ 120, 100 });
        const torn: Rip = .{ .from = .{ 5, 60 }, .to = .{ 90, 66 }, .wide = 3, .run = 0 };
        turf.rip(torn, .{ .age = age }, 4);
        turf.crater(.{ 60, 60 }, .{ .level = @intCast(level), .size = 1 }, .{ .age = age }, 5);
        turf.lay(pen, @intCast(level - 1), age);
        try t.expectEqual(age < 44, sum != so_far);
    };
    try t.expectEqual(@as(u64, 6604723478669841878), sum);
}
