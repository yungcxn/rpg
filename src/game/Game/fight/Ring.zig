//! the ring of a nova or a howl: where it began and how old it is
const Vec2 = @import("engine").vec.Vec2;

const Ring = @This();

pub const ticks = 12;

// FIXME: is_howl and fire are two exclusive bools for one choice: kind: enum { nova, howl,
// fire }, start(at, kind) replaces start and start_fire
at: Vec2 = .{ 0, 0 },
age: u8 = ticks,
is_howl: bool = false,
// a fire nova's or the inferno's: drawn in the burn tint
fire: bool = false,

pub fn step(r: *Ring) void {
    r.age +|= 1;
}

pub fn start(r: *Ring, at: Vec2, is_howl: bool) void {
    r.* = .{ .at = at, .age = 0, .is_howl = is_howl };
}

pub fn start_fire(r: *Ring, at: Vec2) void {
    r.* = .{ .at = at, .age = 0, .fire = true };
}
