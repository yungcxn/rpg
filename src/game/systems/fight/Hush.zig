//! the hush after a bang or a howl: where it came from and how long ago

const std = @import("std");

const Hush = @This();

at: @Vector(2, f32) = .{ 0, 0 },
age: u16 = std.math.maxInt(u16),

pub fn step(h: *Hush) void {
    h.age +|= 1;
}

pub fn start(h: *Hush, at: @Vector(2, f32)) void {
    h.* = .{ .at = at, .age = 0 };
}
