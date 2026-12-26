//! eight px of a row at once: the noise of number.zig and gun/piece/soft.zig, bit for bit

const std = @import("std");
const number = @import("../../../base/number.zig");
const soft = @import("../gun/piece/soft.zig");

pub const lanes = 8;

/// x and the seven after it
pub fn from(x: i32) @Vector(lanes, i32) {
    return all(i32, x) + std.simd.iota(i32, lanes);
}

fn all(comptime T: type, value: T) @Vector(lanes, T) {
    return @splat(value);
}

/// `number.noise` along line `y`
pub fn noise(x: @Vector(lanes, i32), y: i32, seed: u32) @Vector(lanes, f64) {
    return noises(x, @splat(y), seed);
}

inline fn noises(x: @Vector(lanes, i32), y: @Vector(lanes, i32), seed: u32) @Vector(lanes, f64) {
    const across: @Vector(lanes, u32) = @bitCast(x);
    const down: @Vector(lanes, u32) = @bitCast(y);
    const line = down *% all(u32, 668265263) +% all(u32, seed *% 1442695041);
    var v = across *% all(u32, 374761393) +% line;
    v = (v ^ (v >> @splat(13))) *% all(u32, 1274126177);
    const rolled: @Vector(lanes, i32) = @bitCast((v ^ (v >> @splat(16))) & all(u32, 1023));
    const whole: @Vector(lanes, f64) = @floatFromInt(rolled);
    return whole * all(f64, most_of_it) + whole * all(f64, rest_of_it);
}

// a 1023rd in two parts: ten bits times the first is exact, so the sum is the division's own value
const most_of_it = 0x1.00401004p-10;
const rest_of_it = 1.0 / 1023.0 - @as(comptime_float, most_of_it);

/// `soft.Row`
pub const Row = struct {
    line: i32,
    under: @Vector(lanes, f64),
    seed: u32,

    pub fn init(y: f64, seed: u32) Row {
        const row: soft.Row = .init(y, seed);
        return .{ .line = row.line, .under = @splat(row.under), .seed = seed };
    }

    pub fn at(row: *const Row, x: @Vector(lanes, f64)) @Vector(lanes, f64) {
        const across = x * all(f64, 1.0 / 3.0);
        const whole = @floor(across);
        const cell: @Vector(lanes, i32) = @intFromFloat(whole);
        const left = row.corner(cell);
        const right = row.corner(cell + all(i32, 1));
        return left + (right - left) * (across - whole);
    }

    /// `at` for places not over 6/7 apart: in three cells at most, so all corners are one roll
    pub fn close_at(row: *const Row, x: @Vector(lanes, f64)) @Vector(lanes, f64) {
        const across = x * all(f64, 1.0 / 3.0);
        const whole = @floor(across);
        const cell: @Vector(lanes, i32) = @intFromFloat(whole);
        const first = cell[0];
        const cells = all(i32, first) + @Vector(lanes, i32){ 0, 1, 2, 3, 0, 1, 2, 3 };
        const lines = all(i32, row.line) + @Vector(lanes, i32){ 0, 0, 0, 0, 1, 1, 1, 1 };
        const rolled: [lanes]f64 = noises(cells, lines, row.seed);
        const over: @Vector(4, f64) = rolled[0..4].*;
        const lower: @Vector(4, f64) = rolled[4..8].*;
        const under: @Vector(4, f64) = @splat(row.under[0]);
        const corners: [4]f64 = over + (lower - over) * under;
        const second = cell == all(i32, first + 1);
        const third = cell == all(i32, first + 2);
        const left = pick(corners[0..3], second, third);
        const right = pick(corners[1..4], second, third);
        return left + (right - left) * (across - whole);
    }

    fn pick(
        of: *const [3]f64,
        second: @Vector(lanes, bool),
        third: @Vector(lanes, bool),
    ) @Vector(lanes, f64) {
        const one = @select(f64, second, all(f64, of[1]), all(f64, of[0]));
        return @select(f64, third, all(f64, of[2]), one);
    }

    fn corner(row: *const Row, cell: @Vector(lanes, i32)) @Vector(lanes, f64) {
        const over = noise(cell, row.line, row.seed);
        return over + (noise(cell, row.line + 1, row.seed) - over) * row.under;
    }
};

test "eight: each px has the value it has alone" {
    const t = std.testing;
    var seen: [1024]bool = @splat(false);
    for (0..40) |i| {
        const y: i32 = @as(i32, @intCast(i)) - 20;
        const down = @as(f64, @floatFromInt(y)) * 1.7;
        const row: Row = .init(down, 4);
        for (0..60) |k| {
            const x = from(@as(i32, @intCast(k)) * lanes - 200);
            const places: [lanes]i32 = x;
            const wholes: @Vector(lanes, f64) = @floatFromInt(x);
            const across: [lanes]f64 = wholes * all(f64, 0.37);
            const rolled: [lanes]f64 = noise(x, y, 9);
            const smooth: [lanes]f64 = row.at(across);
            const near: [lanes]f64 = wholes * all(f64, 0.857);
            const close: [lanes]f64 = row.close_at(near);
            for (0..lanes) |n| {
                try t.expectEqual(number.noise(places[n], y, 9), rolled[n]);
                try t.expectEqual(soft.at(across[n], down, 4), smooth[n]);
                try t.expectEqual(soft.at(near[n], down, 4), close[n]);
                seen[@intFromFloat(@round(rolled[n] * 1023))] = true;
            }
        }
    }
    try t.expect(std.mem.allEqual(bool, &seen, true));
}
