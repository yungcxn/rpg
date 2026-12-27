//! the black water round one who stands in it: its line on him, what runs off him, bubbles, a hand

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const grain = @import("../../../base/grain.zig");
const stamp = @import("../pistol/stamp.zig");
const Color = palette.Color;

/// a pen of px round a figure's feet that ends at the water's line on him
pub fn Standing(comptime Pen: type) type {
    return struct {
        pen: Pen,
        feet: [2]f64,
        /// px of him under water
        depth: f64,
        line: Line,

        pub fn put(standing: @This(), x: f64, y: f64, color: Color) void {
            const down = y + standing.depth;
            if (standing.depth > 0 and down > standing.line.sags(x)) return;
            standing.pen.put(standing.feet[0] + x, standing.feet[1] + down, color);
        }
    };
}

/// where the water meets him: his px there, from the first to the last
pub const Line = struct {
    from: f64 = 0,
    to: f64 = 0,

    pub fn sags(line: Line, x: f64) f64 {
        const middle = (line.from + line.to) / 2;
        const half = @max(1, (line.to - line.from + 1) / 2);
        const out = (x - middle) / half;
        return number.half_even(1.4 * @sqrt(@max(0, 1 - out * out)));
    }

    /// foam where it laps at him, a broken second line that runs off him
    pub fn draw(line: Line, pen: anytype, feet: [2]f64, t: u32) void {
        const middle = (line.from + line.to) / 2;
        const now = float(t);
        var x = line.from - 2;
        while (x <= line.to + 2) : (x += 1) {
            const y = line.sags(x);
            const foams = grain.soft(x * 1.3 + now * 0.35, 3, 2);
            if (x >= line.from - 1 and x <= line.to + 1 and foams > 0.3)
                pen.put(feet[0] + x, feet[1] + y + 1, if (foams > 0.47) .sky else .blue);
            if (grain.soft(x - now * 0.3, 9, 6) > 0.58) {
                const off: f64 = if (x > middle) 1 else -1;
                pen.put(feet[0] + x + off, feet[1] + y + 3, .blue);
            }
        }
    }
};

/// water that runs off him from a place on his body, till it only drips
pub const Stream = struct {
    at: [2]i8,
    /// the strip frame it breaks out
    from: u16,
    /// frames till it only drips
    runs: f64,
    broad: bool = false,
};

/// one at every place of `at`, out of step
pub fn pour(comptime at: []const [2]i8, from: u16, frames: f64, broad: bool) [at.len]Stream {
    comptime {
        var out: [at.len]Stream = undefined;
        for (&out, at, 0..) |*stream, place, i| stream.* = .{
            .at = place,
            .from = from + i % 3,
            .runs = frames * (0.7 + 0.3 * @as(f64, @floatFromInt((i * 5) % 4)) / 3.0),
            .broad = broad,
        };
        return out;
    }
}

/// he stands `depth` px in the water; `clock`: the water's own, it runs by it
pub const Now = struct { depth: i32, frame: u32, clock: u32 };

pub fn run_off(pen: anytype, feet: [2]f64, streams: []const Stream, now: Now) void {
    const t: i32 = @intCast(now.clock);
    for (streams) |stream| {
        if (now.frame < stream.from) continue;
        const age: i32 = @intCast(now.frame - stream.from);
        const share = float(age) / stream.runs;
        const top = @as(i32, stream.at[1]) + now.depth;
        if (share >= 1.6 or top >= -1) continue;
        const x: i32 = stream.at[0];
        var y = top;
        while (y <= 0) : (y += 1) {
            const run = @mod(y - t * 3 + x * 5, 11);
            if (y - top > (age + 1) * 5) break;
            if (share < 1 and float(run) > 11 - share * 9) continue;
            if (share >= 1 and run > 1) continue;
            const shown: Color = switch (run) {
                0, 1 => .snow,
                2...5 => .sky,
                else => .blue,
            };
            pen.put(feet[0] + float(x), feet[1] + float(y), shown);
            if (stream.broad and share < 0.5)
                pen.put(feet[0] + float(x + 1), feet[1] + float(y), if (run < 7) .blue else .navy);
        }
        if (share < 1 and @mod(t + x, 3) != 0) {
            const splash: Color = if (share < 0.5) .snow else .sky;
            pen.put(feet[0] + float(x - 1), feet[1], splash);
            const other = x + 1 + @as(i32, @intFromBool(stream.broad));
            pen.put(feet[0] + float(other), feet[1], splash);
        }
    }
}

/// a dome that swells out of the water, holds and tears into drops
pub const Bubble = struct {
    at: [2]f64,
    big: u2,
    holds: u8,

    pub fn life(bubble: Bubble) u32 {
        return @as(u32, bubble.holds) + 3;
    }
};

const domes = .{
    .{ 0, stamp.inked(&.{"yb"}) },
    .{ -1, stamp.inked(&.{ ".Wy", "ybb" }) },
    .{ -3, stamp.inked(&.{ ".WWyyy.", "yWyynbb", "yyynnnb", "yyynnnb" }) },
};

pub fn bubble_up(pen: anytype, bubble: Bubble, age: u32) void {
    const x, const y = bubble.at;
    if (age <= bubble.holds) {
        switch (@min(bubble.big, age)) {
            inline 0...2 => |size| {
                const left, const dome = domes[size];
                const top = -@as(f64, dome.len - 2);
                for (dome, 0..) |row, j| for (row, 0..) |px, i| {
                    if (px == .clear) continue;
                    // its rim is water, no ink
                    const shown: Color = if (px == .ink) .blue else px;
                    pen.put(x + left - 1 + float(i), y + top + float(j), shown);
                };
            },
            else => unreachable,
        }
        return;
    }
    const out = age - bubble.holds;
    if (out > 2) return;
    const far = 2 + float(out) * 2;
    for ([_]struct { f64, f64, Color }{
        .{ -far, -2, .snow },   .{ -far + 1, -3, .sky }, .{ far, -3, .snow },
        .{ far - 1, -4, .sky }, .{ 0, -3 - far, .snow }, .{ 0, -2 - far, .sky },
    }) |drop| pen.put(x + drop[0], y + drop[1], drop[2]);
}

pub const Hand = enum { spread, shut };
const hands = std.EnumArray(Hand, [14][9]Color).init(.{
    .spread = stamp.inked(&.{
        "..o....", "o.o.o..", "o.o.o.o", "ooooo.o", ".oooou.", ".ooou..",
        ".ooou..", "rrrww..", "urrww..", "uuuww..", "uuuww..", "uuuww..",
    }),
    .shut = stamp.inked(&.{
        ".......", ".......", ".oo.o..", "oooooo.", "ooouou.", ".ooou..",
        ".ooou..", "rrrww..", "urrww..", "uuuww..", "uuuww..", "uuuww..",
    }),
});

/// the last of him over the water, `gone` px of it already under
pub fn hand_up(pen: anytype, at: [2]f64, hand: Hand, gone: f64, t: u32) void {
    for (hands.getPtrConst(hand), 0..) |row, j| for (row, 0..) |px, i| {
        const y = float(j) - 12 + gone;
        if (px == .clear or y > 0) continue;
        pen.put(at[0] + float(i) - 4, at[1] + y, px);
    };
    var x: i32 = -3;
    while (x < 5) : (x += 1) {
        const lit = @mod(x + @as(i32, @intCast(t)), 3) != 0;
        pen.put(at[0] + float(x), at[1] + 1, if (lit) .sky else .snow);
    }
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
