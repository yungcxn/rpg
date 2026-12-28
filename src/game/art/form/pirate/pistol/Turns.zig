//! a small picture in its four quarter turns, made at comptime, laid on a pen a row at a time

const std = @import("std");
const palette = @import("palette");
const Weave = @import("../flag/Cloth/Weave.zig");
const Color = palette.Color;

const Turns = @This();

/// as it is, and a quarter on; the other two are these read backward
ways: [2]Way,

pub const none: Turns = .{ .ways = @splat(.{}) };
const word = Weave.word;

const Way = struct {
    // its upper left px from its middle
    from: [2]i8 = @splat(0),
    size: [2]u8 = @splat(0),
    // its rows one after the other, a word to read past the last
    px: [*]const u8 = &@as([word]u8, @splat(0)),
    // stretches of one color in its rows
    runs: u16 = 0,
};

/// `cells`: rows of colors, the px `middle` of them is what it turns about
pub fn of(comptime cells: anytype, comptime middle: [2]i32) Turns {
    @setEvalBranchQuota(4_000_000);
    const least = std.math.minInt(i32);
    var from = [2]i32{ -least - 1, -least - 1 };
    var to = [2]i32{ least, least };
    for (cells, 0..) |*row, y| for (row, 0..) |color, x| {
        if (color == .clear) continue;
        from = .{ @min(from[0], x), @min(from[1], y) };
        to = .{ @max(to[0], x), @max(to[1], y) };
    };
    if (from[0] > to[0]) return .none;
    const w: usize = @intCast(to[0] - from[0] + 1);
    const h: usize = @intCast(to[1] - from[1] + 1);
    std.debug.assert(w <= word and h <= word);
    var px: [w * h + word]u8 = @splat(0);
    var turned = px;
    var runs = [2]u16{ 0, 0 };
    for (0..h) |y| for (0..w) |x| {
        const row = from[1] + y;
        const column = from[0] + x;
        const color = cells[row][column];
        if (color == .clear) continue;
        px[y * w + x] = @backingInt(color);
        // a quarter on, a column read from its foot up is a row
        turned[x * h + h - 1 - y] = @backingInt(color);
        if (x == 0 or cells[row][column - 1] != color) runs[0] += 1;
        if (y == h - 1 or cells[row + 1][column] != color) runs[1] += 1;
    };
    const kept = [2]@TypeOf(px){ px, turned };
    const at = [2]i32{ from[0] - middle[0], from[1] - middle[1] };
    return .{ .ways = .{
        .{ .from = .{ at[0], at[1] }, .size = .{ w, h }, .px = &kept[0], .runs = runs[0] },
        .{
            .from = .{ middle[1] - to[1], at[0] },
            .size = .{ h, w },
            .px = &kept[1],
            .runs = runs[1],
        },
    } };
}

/// how many sprites it is at most, however it is turned
pub fn sprites(turns: *const Turns) u32 {
    return @max(turns.ways[0].runs, turns.ways[1].runs);
}

/// how far under its middle its lowest px is, turned `quarter` times
pub fn low(turns: *const Turns, quarter: u2) i32 {
    const way = &turns.ways[quarter & 1];
    if (quarter & 2 != 0) return -@as(i32, way.from[1]);
    return @as(i32, way.from[1]) + way.size[1] - 1;
}

/// its middle on world px `at`
pub fn lay(turns: *const Turns, pen: anytype, at: [2]i32, quarter: u2) void {
    const way = &turns.ways[quarter & 1];
    const backward = quarter & 2 != 0;
    const wide: usize = way.size[0];
    for (0..way.size[1]) |y| {
        const row: @Vector(word, u8) = way.px[y * wide ..][0..word].*;
        const clear: u64 = @bitCast(row == @as(@Vector(word, u8), @splat(0)));
        const shown = ~clear & ~@as(u64, 0) >> @intCast(word - wide);
        const across = @as(i32, way.from[0]);
        const down = @as(i32, way.from[1]) + @as(i32, @intCast(y));
        if (backward) {
            const last = at[0] - across - (word - 1);
            const turned: [word]u8 = std.simd.reverseOrder(row);
            Weave.put_row(pen, .{ last, at[1] - down }, @bitReverse(shown), &turned);
        } else {
            const own: [word]u8 = row;
            Weave.put_row(pen, .{ at[0] + across, at[1] + down }, shown, &own);
        }
    }
}

test "turns: every quarter lays the px turned one by one, its lowest is the lowest" {
    const t = std.testing;
    const stamp = @import("stamp.zig");
    const cells = comptime stamp.inked(&.{ "Ws...", ".sso.", "....r" });
    const middle = [2]i32{ 2, 1 };
    const turns = comptime of(&cells, middle);
    const Seen = struct {
        px: *[32][32]Color,
        pub fn put(seen: @This(), x: f64, y: f64, color: Color) void {
            seen.px[@intFromFloat(y)][@intFromFloat(x)] = color;
        }
    };
    for (0..4) |n| {
        const quarter: u2 = @intCast(n);
        var got: [32][32]Color = @splat(@splat(.clear));
        var want = got;
        turns.lay(Seen{ .px = &got }, .{ 16, 12 }, quarter);
        var lowest: i32 = -99;
        for (&cells, 0..) |*row, j| for (row, 0..) |color, i| {
            if (color == .clear) continue;
            var at = [2]i32{ @as(i32, @intCast(i)) - middle[0], @as(i32, @intCast(j)) - middle[1] };
            for (0..quarter) |_| {
                const from = at;
                at = .{ -from[1], from[0] };
            }
            lowest = @max(lowest, at[1]);
            want[@intCast(at[1] + 12)][@intCast(at[0] + 16)] = color;
        };
        try t.expectEqual(want, got);
        try t.expectEqual(lowest, turns.low(quarter));
    }
}
