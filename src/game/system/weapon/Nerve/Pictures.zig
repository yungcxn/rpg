//! what plays once where the nerve strikes, tears or burns, and what it leaves on the ground

const std = @import("std");
const alien_pack = @import("../../../art/form/alien/pack.zig");

const Pictures = @This();
pub const Fx = alien_pack.Tables.Of(.nervefx);

pub const most = 40;
/// grass a cord combs as it drags: many, short and all alike
pub const most_combed = 64;

all: [most]Picture = @splat(.{}),
next: u8 = 0,
combed: [most_combed]Picture = @splat(.{}),
next_combed: u8 = 0,

pub const Picture = struct {
    move: Fx.Move = .jerk_a,
    level: u2 = 1,
    /// px on the ground, and how high over it
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    flip: bool = false,
    /// it lies there, else it stands over the foe
    lies: bool = false,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    pub fn frame(self: *const Picture) ?*const alien_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, .right)) return null;
        const strip = Fx.strip(self.move, self.level, .right);
        const at = alien_pack.Tables.frame_at(strip, self.age);
        return &alien_pack.Tables.frames[strip.first + at];
    }
};

/// one past the last takes the oldest's place
pub fn show(self: *Pictures, picture: Picture) void {
    self.all[self.next] = picture;
    self.all[self.next].age = 0;
    self.next = (self.next + 1) % most;
}

pub fn combs(self: *Pictures, level: u2, at: [2]f32) void {
    self.combed[self.next_combed] = .{ .move = .comb, .level = level, .at = at, .age = 0 };
    self.next_combed = (self.next_combed + 1) % most_combed;
}

pub fn step(self: *Pictures) void {
    for (&self.all) |*picture| picture.age +|= 1;
    for (&self.combed) |*picture| picture.age +|= 1;
}
