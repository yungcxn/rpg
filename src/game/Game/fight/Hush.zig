//! the hush after a bang or a howl: where it came from and how long ago

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;

const Hush = @This();

at: Vec2 = .{ 0, 0 },
age: u16 = std.math.maxInt(u16),

pub fn step(h: *Hush) void {
    h.age +|= 1;
}

pub fn start(h: *Hush, at: Vec2) void {
    h.* = .{ .at = at, .age = 0 };
}
