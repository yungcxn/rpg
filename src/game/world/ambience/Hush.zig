//! the hush after a bang or a howl: where it came from and how long ago

const std = @import("std");

const Hush = @This();

// subpixels (engine/fixed.zig)
at: @Vector(2, i32) = .{ 0, 0 },
age: u16 = std.math.maxInt(u16),

pub fn step(self: *Hush) void {
    self.age +|= 1;
}

pub fn start(self: *Hush, at: @Vector(2, i32)) void {
    self.* = .{ .at = at, .age = 0 };
}
