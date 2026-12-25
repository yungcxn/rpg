//! the tests' pen: it sums up what it is given, another px or color, another sum

const std = @import("std");
const palette = @import("palette");

sum: u64 = 0,
n: usize = 0,
low: [2]f64 = @splat(std.math.inf(f64)),
high: [2]f64 = @splat(-std.math.inf(f64)),

const BarrelSum = @This();

pub fn put(print: *BarrelSum, x: f64, y: f64, color: palette.Color) void {
    const place = [3]i32{ @intFromFloat(x), @intFromFloat(y), @backingInt(color) };
    print.sum = std.hash.Wyhash.hash(print.sum, std.mem.asBytes(&place));
    print.n += 1;
    print.low = .{ @min(print.low[0], x), @min(print.low[1], y) };
    print.high = .{ @max(print.high[0], x), @max(print.high[1], y) };
}
