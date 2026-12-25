//! a test's pen that sums up what it is given: another px or color, another sum

const std = @import("std");
const palette = @import("palette");

sum: *u64,

const PxSum = @This();

pub fn put(print: PxSum, x: f64, y: f64, color: palette.Color) void {
    const place = [3]i32{ @intFromFloat(x), @intFromFloat(y), @backingInt(color) };
    print.sum.* = std.hash.Wyhash.hash(print.sum.*, std.mem.asBytes(&place));
}
