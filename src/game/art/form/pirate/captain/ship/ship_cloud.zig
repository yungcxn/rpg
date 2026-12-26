//! the balls of cloud she sails in, of the low bank and of the high one, and their px

const std = @import("std");
const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const eight = @import("../../anchor/eight.zig");
const soft = @import("../../gun/piece/soft.zig");
const canvas = @import("../canvas.zig");
const ship_hull = @import("ship_hull.zig");
const Color = palette.Color;

/// how high the high bank stands
pub const tall = 42;
/// px between two balls of the low one
pub const apart = 5.2;

pub const Low = struct { index: f64, down: f64, size: f64, seed: u8, phase: f64 };
pub const High = struct { x: f64, y: f64, radius: f64, seed: u8, phase: f64 };

/// each level's, from the far ones to the near ones
pub const low = [3][]const Low{ low_of(1), low_of(2), low_of(3) };
pub const high = [3][]const High{ high_of(1), high_of(2), high_of(3) };

fn low_count(level: u2) usize {
    return number.count_of(@as(f64, @floatFromInt(ship_hull.lengths[level - 1] + 60)) / apart);
}

pub const most_low = low_count(3);
pub const most_high = high[2].len;

fn low_of(comptime level: u2) []const Low {
    @setEvalBranchQuota(100_000);
    var rolls: number.Rolls = .init(@as(u32, level) * 7);
    var out: [low_count(level)]Low = undefined;
    for (&out, 0..) |*own, i| own.* = .{
        .index = @floatFromInt(i),
        .down = rolls.between(-1, 1),
        .size = rolls.between(0.8, 1.2),
        .seed = rolls.below(40),
        .phase = rolls.unit() * 6,
    };
    std.mem.sort(Low, &out, {}, struct {
        fn before(_: void, a: Low, b: Low) bool {
            return a.down < b.down;
        }
    }.before);
    const done = out;
    return &done;
}

fn high_of(comptime level: u2) []const High {
    @setEvalBranchQuota(400_000);
    var rolls: number.Rolls = .init(@as(u32, level) * 7 + 100);
    var out: [100]High = undefined;
    var count: usize = 0;
    var row: i32 = 0;
    while (row * 9 - tall < 6) : (row += 1) {
        var x: i32 = @mod(row, 2) * 8 - 26;
        while (x < ship_hull.lengths[level - 1] + 36) : (x += 15) {
            out[count] = .{
                .x = @as(f64, @floatFromInt(x)) + rolls.between(-4, 4),
                .y = @as(f64, @floatFromInt(row * 9 - tall)) + rolls.between(-3, 3),
                .radius = if (rolls.unit() < 0.55)
                    rolls.between(9, 11.5)
                else
                    rolls.between(12, 16),
                .seed = rolls.below(40),
                .phase = rolls.unit() * 6,
            };
            count += 1;
        }
    }
    std.mem.sort(High, out[0..count], {}, struct {
        fn before(_: void, a: High, b: High) bool {
            return a.y + a.radius * 0.5 < b.y + b.radius * 0.5;
        }
    }.before);
    const done = out[0..count].*;
    return &done;
}

pub const Ball = struct {
    at: [2]f64,
    radius: f64,
    seed: u32,
    /// how much of its light is gone
    dark: f64 = 0,
    /// 0 whole to 10 gone
    torn: f64 = 0,
    /// how high its under side is against its upper one
    under: f64 = 0.7,
};

/// px of a ball worked out before, `most` its largest radius: of a ball that only drifts none is
/// worked out twice; all zero it holds none
pub fn Kept(comptime most: i32) type {
    const reach = most + 2;
    const side = reach * 2 + 1;
    const Word = std.math.IntFittingRange(0, (1 << side) - 1);
    return struct {
        look: Look,
        // by its rows: the px there are, and two bits of which tone; not there but `low`: none
        drawn: [side]Word,
        low: [side]Word,
        high: [side]Word,

        const Self = @This();

        /// lit from the upper left, flat underneath, its rim uneven, eaten as it dies: only where
        /// nothing is yet, so the near ones come first
        pub fn draw(kept: *Self, sheet: anytype, ball: Ball) void {
            if (ball.radius < 2.5) return;
            const look: Look = .of(ball);
            std.debug.assert(look.radius <= most);
            if (!std.meta.eql(kept.look, look)) {
                kept.look = look;
                canvas.clear(Word, &kept.drawn);
                canvas.clear(Word, &kept.low);
            }
            const x0 = @as(i32, @intFromFloat(number.half_even(ball.at[0]))) - reach;
            const y0 = @as(i32, @intFromFloat(number.half_even(ball.at[1]))) - reach;
            const rows: usize = @intFromFloat(look.radius + 2);
            for (reach - rows..reach + rows + 1) |row| {
                const y = y0 + @as(i32, @intCast(row));
                const empty: Word = @truncate(sheet.empty(x0, y));
                const missing = empty & ~(kept.drawn[row] | kept.low[row]);
                if (missing != 0) kept.work_out(row, missing);
                const shown = empty & kept.drawn[row];
                if (shown != 0) sheet.put_row(x0, y, shown, &kept.tones_of(row));
            }
        }

        fn tones_of(kept: *const Self, row: usize) [64]u8 {
            const is_low: @Vector(64, bool) = @bitCast(@as(u64, kept.low[row]));
            const is_high: @Vector(64, bool) = @bitCast(@as(u64, kept.high[row]));
            const light = @select(u8, is_low, tones[1], tones[0]);
            const dark = @select(u8, is_low, tones[3], tones[2]);
            return @select(u8, is_high, dark, light);
        }

        fn work_out(kept: *Self, row: usize, missing: Word) void {
            const look = &kept.look;
            const y = @as(f64, @floatFromInt(row)) - reach;
            var line: Look.Row = .init(look, y);
            const room = widest * widest - line.v * line.v;
            const wide: f64 = if (room > 0) @sqrt(room) * look.radius else -1;
            // the px so far to both sides of the middle one
            const beside: i32 = @intFromFloat(reach - @floor(@min(look.radius + 2, wide)));
            const whole = ~@as(Word, 0);
            const both = whole << @intCast(beside) & whole >> @intCast(beside);
            const within = if (wide < 0) 0 else both;
            kept.low[row] |= ~within;
            // eight at once cost as much as four alone
            var bits: u64 = missing & within;
            while (bits != 0) {
                const first: u6 = @intCast(@ctz(bits) / eight.lanes * eight.lanes);
                const asked = bits & @as(u64, 0xff) << first;
                bits &= ~asked;
                if (@popCount(asked) >= eight.lanes / 2) {
                    const x: @Vector(eight.lanes, f64) =
                        @floatFromInt(eight.from(@as(i32, first) - reach));
                    kept.know(row, first, line.tones_at(look, eight.lanes, x), within);
                    continue;
                }
                var left = asked;
                while (left != 0) : (left &= left - 1) {
                    const x: @Vector(1, f64) = .{@as(f64, @floatFromInt(@ctz(left))) - reach};
                    kept.know(row, @intCast(@ctz(left)), line.tones_at(look, 1, x), within);
                }
            }
        }

        fn know(kept: *Self, row: usize, first: u6, tones_there: anytype, within: Word) void {
            const lanes = @bitSizeOf(@TypeOf(tones_there.there));
            const here = @as(u64, (1 << lanes) - 1) << first & within;
            const there = @as(u64, tones_there.there) << first & here;
            const lows = @as(u64, tones_there.low) << first;
            const highs = @as(u64, tones_there.high) << first;
            kept.drawn[row] |= @truncate(there);
            kept.low[row] = kept.low[row] & ~@as(Word, @truncate(here)) |
                @as(Word, @truncate((here & ~there) | (lows & there)));
            kept.high[row] = kept.high[row] & ~@as(Word, @truncate(here)) |
                @as(Word, @truncate(highs & there));
        }
    };
}

// all that says which px a ball has, but its place
const Look = struct {
    radius: f64,
    torn: f64,
    seed: f64,
    shade: f64,
    under: f64,

    fn of(ball: Ball) Look {
        return .{
            .radius = number.half_even(ball.radius),
            .torn = std.math.clamp(number.half_even(ball.torn), 0, 10) * 0.1,
            .seed = @floatFromInt(ball.seed),
            .shade = ball.dark * 0.13 + 0.15,
            .under = ball.under,
        };
    }

    const Row = struct {
        per_px: f64,
        v: f64,
        rim: soft.Row,
        holes: soft.Row,
        grain: soft.Row,

        fn init(look: *const Look, y: f64) Row {
            const seed: u32 = @intFromFloat(look.seed);
            const per_px = 1 / look.radius;
            return .{
                .per_px = per_px,
                .v = y * if (y < 0) per_px else 1 / (look.radius * look.under),
                .rim = .init(y * 0.8, seed),
                .holes = .init(y * 1.6, seed + 3),
                .grain = .init(y * 1.2 + look.seed * 5, 9),
            };
        }

        // which of so many px there are, and the two bits of each one's tone
        fn tones_at(
            row: *Row,
            look: *const Look,
            comptime lanes: comptime_int,
            x: @Vector(lanes, f64),
        ) Tones(lanes) {
            const Bits = @Int(.unsigned, lanes);
            const none: Tones(lanes) = .{ .there = 0, .low = 0, .high = 0 };
            const one: @Vector(lanes, f64) = @splat(1);
            const v: @Vector(lanes, f64) = @splat(row.v);
            const u = x * each(lanes, row.per_px);
            const square = u * u + v * v;
            const rim = noise_at(&row.rim, lanes, x, 0.8, look.seed * 7);
            const uneven = one + (rim - each(lanes, 0.5)) * each(lanes, 0.42);
            const far = @sqrt(square) / uneven;
            var there: Bits = @bitCast(far <= one);
            if (there != 0 and look.torn > 0) {
                const eaten = each(lanes, look.torn) *
                    (each(lanes, 0.45) + far * each(lanes, 0.8));
                const holes = noise_at(&row.holes, lanes, x, 0.7, look.seed);
                there &= @bitCast(holes >= eaten);
            }
            if (there == 0) return none;
            const grain = noise_at(&row.grain, lanes, x, 1.2, 0);
            const light = @sqrt(one - far * far) * each(lanes, 0.42) -
                u * each(lanes, 0.5) - v * each(lanes, 0.72) +
                grain * each(lanes, 0.3) - each(lanes, look.shade);
            const bright: Bits = @bitCast(light > each(lanes, 0.5));
            const fair: Bits = @bitCast(light > each(lanes, 0.08));
            const dull: Bits = @bitCast(light > each(lanes, -0.52));
            return .{ .there = there, .low = fair & ~bright | ~dull, .high = ~fair };
        }
    };
};

fn each(comptime lanes: comptime_int, value: f64) @Vector(lanes, f64) {
    return @splat(value);
}

fn Tones(comptime lanes: comptime_int) type {
    const Bits = @Int(.unsigned, lanes);
    return struct { there: Bits, low: Bits, high: Bits };
}

// a row's noise at x * step + from: alone it keeps the corners it had
inline fn noise_at(
    row: *soft.Row,
    comptime lanes: comptime_int,
    x: @Vector(lanes, f64),
    comptime step: f64,
    from: f64,
) @Vector(lanes, f64) {
    const places = x * each(lanes, step) +
        each(lanes, from);
    if (lanes == 1) return .{row.at(places[0])};
    const all: eight.Row = .{ .line = row.line, .under = @splat(row.under), .seed = row.seed };
    return if (step <= 6.0 / 7.0) all.close_at(places) else all.at(places);
}

// its rim's furthest, as a share of its radius
const widest = 1.21;

const tones = blk: {
    var out: [4]@Vector(64, u8) = undefined;
    for (&out, [4]Color{ .snow, .sky, .blue, .navy }) |*tone, color|
        tone.* = @splat(@backingInt(color));
    break :blk out;
};

test "cloud: a ball's px are the same alone and eight at once, and none is asked for twice" {
    const t = std.testing;
    const Canvas = @import("../canvas.zig").Of(64, 64);
    for ([_]f64{ 5, 9, 13 }) |radius| for ([_]f64{ 0, 4 }) |torn| {
        const ball: Ball = .{ .at = .{ 0, 0 }, .radius = radius, .seed = 7, .torn = torn };
        var whole: Canvas = undefined;
        var kept = std.mem.zeroes(Kept(13));
        whole.begin_round(.{ 0, 0 });
        kept.draw(&whole, ball);
        for (kept.drawn, kept.low, 0..) |drawn, dark, row| {
            const down = @abs(@as(f64, @floatFromInt(row)) - 15);
            if (down <= radius + 2) try t.expectEqual(~@as(@TypeOf(drawn), 0), drawn | dark);
        }
        // three columns of four are taken: what is left is asked for one by one
        var seen: usize = 0;
        for (0..4) |free| {
            var holed: Canvas = undefined;
            var alone = std.mem.zeroes(Kept(13));
            holed.begin_round(.{ 0, 0 });
            for (0..64) |y| for (0..64) |x| if (x % 4 != free) holed.put(
                @as(i32, @intCast(x)) - 32,
                @as(i32, @intCast(y)) - 32,
                .ink,
            );
            alone.draw(&holed, ball);
            for (0..64) |y| for (0..16) |x| {
                const at = [2]i32{
                    @as(i32, @intCast(x * 4 + free)) - 32, @as(i32, @intCast(y)) - 32,
                };
                try t.expectEqual(whole.get(at[0], at[1]), holed.get(at[0], at[1]));
                seen += @intFromBool(whole.get(at[0], at[1]) != null);
            };
        }
        try t.expect(seen > 20);
    };
}
