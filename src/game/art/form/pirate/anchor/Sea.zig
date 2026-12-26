//! the water that stands in the anchor's track: a ditch full of it, or black under foam

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const eight = @import("eight.zig");
const Color = palette.Color;

const columns = 256;
const rows = 160;

// how far out of the nearest pool a px is, squared, 1 its rim; and that pool's stage
near: [rows][columns]f32,
stage: [rows][columns]u8,
spans: [rows][2]u16,
corner: [2]i32,

const Sea = @This();

/// strip frames a pool closes in, after its life: 24 | 40 by stage in the track
pub const closes = 12;
const empty = [2]u16{ columns, 0 };

pub const Pool = struct { at: [2]f64, wide: f64, stage: u2, age: u32, life: u32 };

/// room for 256 by 160 px from `corner`, then each pool, then `lay`
pub fn begin(sea: *Sea, corner: [2]f64) void {
    for (&sea.corner, corner) |*to, from| to.* = @intFromFloat(@floor(from));
    for (&sea.spans) |*span| span.* = empty;
}

pub fn pool(sea: *Sea, one: Pool) void {
    if (one.age >= one.life + closes) return;
    const age = cyborg_ink.float(one.age);
    const past = (age - cyborg_ink.float(one.life)) * (1.0 / @as(f64, closes));
    const wide = one.wide * @min(1, 0.5 + age * 0.17) * (1 - number.power(1.4, past));
    if (wide < 1.2) return;
    const reach: i32 = @intFromFloat(@ceil(wide) + 1);
    const high: i32 = @intFromFloat(@ceil(wide * 0.5) + 1);
    const per: @Vector(8, f32) = @splat(@floatCast(1 / (wide * wide)));
    const left = Weave.px_of(one.at[0]) - reach - sea.corner[0];
    const middle = Weave.px_of(one.at[1]) - sea.corner[1];
    var j = -high;
    while (j <= high) : (j += 1) {
        const line = middle + j;
        if (line < 0 or line >= rows) continue;
        const row: usize = @intCast(line);
        const down: @Vector(8, f32) = @splat(@floatFromInt(4 * j * j));
        var i: i32 = 0;
        while (i <= 2 * reach) : (i += 8) {
            const from = left + i;
            if (from < 0 or from + 8 > columns) continue;
            const column: usize = @intCast(from);
            const span = &sea.spans[row];
            if (span[0] > span[1]) for (&sea.near[row]) |*near| {
                near.* = 1.44;
            };
            span.* = .{ @intCast(@min(span[0], column)), @intCast(@max(span[1], column + 8)) };
            const across = @as(@Vector(8, f32), @splat(@floatFromInt(i - reach))) +
                @Vector(8, f32){ 0, 1, 2, 3, 4, 5, 6, 7 };
            const far = (across * across + down) * per;
            const nears = sea.near[row][column..][0..8];
            const stages = sea.stage[row][column..][0..8];
            const old: @Vector(8, f32) = nears.*;
            const nearer = far < old;
            nears.* = @select(f32, nearer, far, old);
            const own: @Vector(8, u8) = @splat(one.stage);
            stages.* = @select(u8, nearer, own, @as(@Vector(8, u8), stages.*));
        }
    }
}

/// lit by the hour but for its foam; `.orange`, `.rust`, `.wine` at its rim are the ground's,
/// `t`: any count
pub fn lay(sea: *const Sea, on: anytype, t: u32) void {
    const pen = cyborg_ink.in_light(on, &.{.snow});
    const now: @Vector(lanes, f64) = @splat(cyborg_ink.float(t));
    for (&sea.spans, 0..) |*span, row| {
        if (span[0] > span[1]) continue;
        const y = sea.corner[1] + @as(i32, @intCast(row));
        const water: Water = .init(y, now);
        var colors: [columns]u8 = @splat(0);
        var column: usize = span[0] / lanes * lanes;
        while (column < span[1]) : (column += lanes) {
            const x = eight.from(sea.corner[0] + @as(i32, @intCast(column)));
            const far = sea.near[row][column..][0..lanes].*;
            colors[column..][0..lanes].* = water.at(x, far, sea.stage[row][column..][0..lanes].*);
        }
        var from: usize = span[0] / Weave.word * Weave.word;
        while (from < span[1]) : (from += Weave.word) {
            const word = colors[from..][0..Weave.word];
            const drawn: @Vector(Weave.word, u8) = word.*;
            const wet = drawn != @as(@TypeOf(drawn), @splat(0));
            const x = sea.corner[0] + @as(i32, @intCast(from));
            Weave.put_row(pen, .{ x, y }, @bitCast(wet), word);
        }
    }
}

const lanes = eight.lanes;

// eight px of a row of either water, 0 where there is none
const Water = struct {
    y: i32,
    now: @Vector(lanes, f64),
    rim: eight.Row,
    ditch_glints: eight.Row,
    ditch_swells: eight.Row,
    foam: eight.Row,
    swells: eight.Row,
    glints: eight.Row,

    fn init(y: i32, now: @Vector(lanes, f64)) Water {
        const down = cyborg_ink.float(y);
        return .{
            .y = y,
            .now = now,
            .rim = .init(down * 1.6, 11),
            .ditch_glints = .init(down * 2.4, 4),
            .ditch_swells = .init(down * 2.4, 9),
            .foam = .init(down * 2, 4),
            .swells = .init(down * 1.8, 9),
            .glints = .init(down * 2.4, 3),
        };
    }

    fn at(
        water: *const Water,
        x: @Vector(lanes, i32),
        far: @Vector(lanes, f32),
        stage: @Vector(lanes, u8),
    ) @Vector(lanes, u8) {
        const near = far < @as(@Vector(lanes, f32), @splat(1.44));
        if (!@reduce(.Or, near)) return @splat(0);
        const black = stage != @as(@Vector(lanes, u8), @splat(2));
        // so far from its rim the rim's own noise changes nothing
        const inside = far < @as(@Vector(lanes, f32), @splat(0.44 * 0.44));
        const across: @Vector(lanes, f64) = @floatFromInt(x);
        // 0 its middle to 1 its rim
        var out: @Vector(lanes, f64) = @splat(0);
        if (@reduce(.Or, near & !inside)) {
            const rough = (water.rim.at(across) - all(0.5)) * all(0.5);
            out = @select(f64, inside, out, @sqrt(@as(@Vector(lanes, f64), far)) + rough);
        }
        const wet = near & (out <= all(1));
        var colors: @Vector(lanes, u8) = @splat(0);
        if (@reduce(.Or, wet & !black)) colors = water.ditch(x, across, out);
        if (@reduce(.Or, wet & black))
            colors = @select(u8, black, water.deep(across, out, wet & black), colors);
        return @select(u8, wet, colors, @as(@Vector(lanes, u8), @splat(0)));
    }

    fn ditch(
        water: *const Water,
        x: @Vector(lanes, i32),
        across: @Vector(lanes, f64),
        out: @Vector(lanes, f64),
    ) @Vector(lanes, u8) {
        const glints = water.ditch_glints.close_at(across * all(0.8) + water.now * all(0.3));
        const swells = water.ditch_swells.close_at(across * all(0.6) - water.now * all(0.25));
        var colors = either(swells > all(0.6), .blue, .navy);
        colors = @select(u8, glints > all(0.84), one(.sky), colors);
        colors = @select(u8, out > all(0.7), one(.wine), colors);
        const pairs = eight.noise(x >> @splat(1), water.y, 7);
        colors = @select(u8, out > all(0.86), either(pairs > all(0.7), .orange, .rust), colors);
        const gone = (out > all(0.8)) & (eight.noise(x, water.y, 6) > all(0.86));
        return @select(u8, gone, one(.clear), colors);
    }

    fn deep(
        water: *const Water,
        across: @Vector(lanes, f64),
        out: @Vector(lanes, f64),
        seen: @Vector(lanes, bool),
    ) @Vector(lanes, u8) {
        var colors = one(.blue);
        const open = out <= all(0.73);
        if (@reduce(.Or, open & seen)) {
            const glints = water.glints.close_at(across * all(0.5) + water.now * all(0.2));
            const swells = water.swells.close_at(across * all(0.6) - water.now * all(0.3));
            const still = either(glints > all(0.84), .blue, .ink);
            colors = @select(u8, open, @select(u8, swells > all(0.62), one(.navy), still), colors);
        }
        const rim = out > all(0.85);
        if (@reduce(.Or, rim & seen)) {
            const foam = water.foam.at(across * all(1.3) + water.now * all(0.4));
            colors = @select(u8, rim, either(foam > all(0.5), .snow, .sky), colors);
        }
        return colors;
    }

    fn all(value: f64) @Vector(lanes, f64) {
        return @splat(value);
    }

    fn one(color: Color) @Vector(lanes, u8) {
        return @splat(@backingInt(color));
    }

    fn either(is: @Vector(lanes, bool), color: Color, other: Color) @Vector(lanes, u8) {
        return @select(u8, is, one(color), one(other));
    }
};

test "sea: it keeps the px compared with the picked strips' own drawing, it closes" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    var sea: Sea = undefined;
    for ([_]u32{ 0, 20, 45, 52 }) |age| {
        const so_far = sum;
        sea.begin(.{ -100, -60 });
        for (0..12) |i| sea.pool(.{
            .at = .{ cyborg_ink.float(i) * 5 - 60, 3 },
            .wide = 9,
            .stage = if (i < 5) 2 else 3,
            .age = age,
            .life = 40,
        });
        sea.lay(pen, age);
        try t.expectEqual(age < 52, sum != so_far);
    }
    try t.expectEqual(@as(u64, 8787000505861308598), sum);
}
