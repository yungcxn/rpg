//! the ring of a nova or a howl: where it began and how old it is

const Ring = @This();

pub const ticks = 12;

at: [2]f32 = .{ 0, 0 },
age: u8 = ticks,
is_howl: bool = false,
// a fire nova's or the inferno's: drawn in the burn tint
fire: bool = false,

pub fn step(r: *Ring) void {
    r.age +|= 1;
}

pub fn start(r: *Ring, at: [2]f32, is_howl: bool) void {
    r.* = .{ .at = at, .age = 0, .is_howl = is_howl };
}

pub fn start_fire(r: *Ring, at: [2]f32) void {
    r.* = .{ .at = at, .age = 0, .fire = true };
}
