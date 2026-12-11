//! the ring of a nova or a howl: where it began and how old it is

const Ring = @This();

pub const ticks = 12;

/// fire: a fire nova's or the inferno's, drawn in the burn tint
pub const Kind = enum { nova, howl, fire };

at: @Vector(2, f32) = .{ 0, 0 },
age: u8 = ticks,
kind: Kind = .nova,

pub fn step(r: *Ring) void {
    r.age +|= 1;
}

pub fn start(r: *Ring, at: @Vector(2, f32), kind: Kind) void {
    r.* = .{ .at = at, .age = 0, .kind = kind };
}
