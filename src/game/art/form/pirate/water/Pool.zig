//! black water in the turf: a hole with a torn edge, its near bank lit, a sheen that slides on it

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const grain = @import("../../../base/grain.zig");
const Color = palette.Color;

/// half as wide and as high as it lies, px; under 1 there is none
wide: f64,
high: f64,
/// another edge
seed: u8 = 3,

const Pool = @This();

/// a broken ripple that runs out from `at` px off its middle and ends at the bank
pub const Ripple = struct {
    age: u32,
    at: f64 = 0,
    reach: f64 = 16,

    pub const life = 11;
};

// px of it from its middle on to each side, the shade round it with them
const reach_x = 28;
const reach_y = 12;
const Shape = [2 * reach_y + 1]u64;

fn bit(x: i32) u64 {
    return @as(u64, 1) << @intCast(x + reach_x);
}

fn holds(shape: *const Shape, x: i32, y: i32) bool {
    if (@abs(x) > reach_x or @abs(y) > reach_y) return false;
    return shape[@intCast(y + reach_y)] & bit(x) != 0;
}

/// lit by the hour is the caller's pen's; `t`: a strip frame, any count
pub fn draw(pool: Pool, pen: anytype, at: [2]f64, t: u32, ripples: []const Ripple) void {
    if (pool.wide < 1) return;
    const shape = pool.lies();
    const now = float(t);
    for (0..shape.len) |row| {
        var rest = shape[row];
        const y = @as(i32, @intCast(row)) - reach_y;
        while (rest != 0) : (rest &= rest - 1) {
            const x = @as(i32, @ctz(rest)) - reach_x;
            pen.put(at[0] + float(x), at[1] + float(y), pool.color(&shape, x, y, now));
        }
    }
    pool.sheen(&shape, pen, at, t);
    for (ripples) |ripple| ripple_on(&shape, pen, at, t, ripple);
    damp(&shape, pen, at);
}

fn lies(pool: Pool) Shape {
    var shape: Shape = @splat(0);
    const over_x = 1 / pool.wide;
    const over_y = 1 / @max(1, pool.high);
    const salt = float(@as(u32, pool.seed) * 7 + 40);
    const most_x = @min(reach_x - 2, @as(i32, @intFromFloat(@ceil(pool.wide * 1.3))) + 1);
    const most_y = @min(reach_y - 1, @as(i32, @intFromFloat(@ceil(pool.high * 1.4))) + 1);
    var y = -most_y;
    while (y <= most_y) : (y += 1) {
        var x = -most_x;
        while (x <= most_x) : (x += 1) {
            const across = float(x) * over_x;
            const down = float(y) * over_y;
            const torn = grain.soft(float(x) + salt, float(y) * 2 + 40, pool.seed) - 0.5;
            if (@sqrt(across * across + down * down) + torn * 0.42 < 1)
                shape[@intCast(y + reach_y)] |= bit(x);
        }
    }
    // no needles at its ends
    var from: i32 = 0;
    while (is_deep(&shape, from - 1)) from -= 1;
    var to: i32 = 0;
    while (is_deep(&shape, to + 1)) to += 1;
    const keeps = (bit(to) | (bit(to) - 1)) & ~(bit(from) - 1);
    for (&shape) |*line| line.* &= keeps;
    return shape;
}

fn is_deep(shape: *const Shape, x: i32) bool {
    var rows: usize = 0;
    for (shape) |line| rows += @intFromBool(line & bit(x) != 0);
    return rows > 2;
}

fn color(pool: Pool, shape: *const Shape, x: i32, y: i32, now: f64) Color {
    if (!holds(shape, x, y - 1) or !holds(shape, x - 1, y)) return .ink;
    if (!holds(shape, x, y + 1) or !holds(shape, x + 1, y))
        return if (grain.soft(float(x + 3), float(y + 7), 4) > 0.42) .blue else .navy;
    if (float(y) <= -pool.high * 0.2) return .ink;
    return if (grain.soft(float(x) * 0.7 + now * 0.22, float(y) * 2.6, 8) > 0.6) .navy else .ink;
}

const glints = [3]struct { x: f64, y: f64, long: f64 }{
    .{ .x = -0.5, .y = 0.1, .long = 5 },
    .{ .x = 0.3, .y = 0.45, .long = 6 },
    .{ .x = 0.12, .y = -0.35, .long = 4 },
};

fn sheen(pool: Pool, shape: *const Shape, pen: anytype, at: [2]f64, t: u32) void {
    for (glints, 0..) |glint, i| {
        const sways = trig.sin(float(t) * 0.22 + float(i) * 2) * 2;
        const y = px_of(glint.y * pool.high);
        for (0..number.count_of(glint.long * @min(1, pool.wide / 14))) |j| {
            const x = px_of(glint.x * pool.wide + float(j) + sways);
            if (!holds(shape, x, y) or !holds(shape, x, y - 1) or !holds(shape, x, y + 1)) continue;
            const flares = j > 0 and j < 3 and (t / 5 + i) % 3 == 0;
            const shown: Color = if (flares) .sky else .blue;
            pen.put(at[0] + float(x), at[1] + float(y), shown);
        }
    }
}

fn ripple_on(shape: *const Shape, pen: anytype, at: [2]f64, t: u32, ripple: Ripple) void {
    if (ripple.age >= Ripple.life) return;
    const share = float(ripple.age) / Ripple.life;
    const left = 1 - share;
    const far = 3 + ripple.reach * (1 - left * left * left);
    const parts = 120;
    const born: i32 = @intCast(t -| ripple.age);
    for (0..parts) |i| {
        const turn = float(i) / parts * std.math.tau;
        const down = trig.sin(turn);
        const x = px_of(ripple.at + trig.cos(turn) * far);
        const y = px_of(down * far * 0.36);
        if (!holds(shape, x, y) or !holds(shape, x, y - 1)) continue;
        if (grain.at(@intCast(i / 9), born, 5) <= 0.3 + share * 0.4) continue;
        const old: Color = if (share < 0.75) .blue else .navy;
        const shown: Color = if (share < 0.35 and down > 0) .sky else old;
        pen.put(at[0] + float(x), at[1] + float(y), shown);
    }
}

// the turf round it is wet
fn damp(shape: *const Shape, pen: anytype, at: [2]f64) void {
    for (0..shape.len) |row| {
        var near = shape[row] << 2 | shape[row] >> 2;
        if (row > 0) near |= shape[row - 1] | shape[row - 1] << 1 | shape[row - 1] >> 1;
        if (row + 1 < shape.len) near |= shape[row + 1];
        near &= ~shape[row];
        const y = @as(i32, @intCast(row)) - reach_y;
        while (near != 0) : (near &= near - 1) {
            const x = @as(i32, @ctz(near)) - reach_x;
            if (grain.at(x, y, 9) < 0.75) pen.put(at[0] + float(x), at[1] + float(y), .green);
        }
    }
}

fn px_of(x: f64) i32 {
    return @intFromFloat(number.half_even(x));
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
