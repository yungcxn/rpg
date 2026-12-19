//! the ring of a nova or a howl: where it began and how old it is

const Ring = @This();

pub const ticks = 12;

/// fire: a fire nova's or the inferno's, drawn in the burn tint
pub const Kind = enum { nova, howl, fire };

// subpixels (engine/fixed.zig)
at: @Vector(2, i32) = .{ 0, 0 },
age: u8 = ticks,
kind: Kind = .nova,

pub fn step(self: *Ring) void {
    self.age +|= 1;
}

pub fn start(self: *Ring, at: @Vector(2, i32), kind: Kind) void {
    self.* = .{ .at = at, .age = 0, .kind = kind };
}
