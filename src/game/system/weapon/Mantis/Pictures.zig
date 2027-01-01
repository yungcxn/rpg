//! what plays once where a blade or a hole struck: the bite on a foe, the torn turf under it

const alien_pack = @import("../../../art/form/alien/pack.zig");
const Holes = @import("Holes.zig");

const Pictures = @This();
const Fx = Holes.Fx;

pub const most = 28;
all: [most]Picture = @splat(.{}),
next: u8 = 0,

pub const Picture = struct {
    move: Fx.Move = .bite_flat,
    level: u2 = 1,
    /// px on the ground
    at: [2]f32 = .{ 0, 0 },
    flip: bool = false,
    /// it lies there, else it stands over the foe
    lies: bool = false,
    age: u16 = gone,

    const gone = @import("std").math.maxInt(u16);

    pub fn frame(self: *const Picture) ?*const alien_pack.Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, .right)) return null;
        const strip = Fx.strip(self.move, self.level, .right);
        const at = alien_pack.Tables.frame_at(strip, self.age);
        return &alien_pack.Tables.frames[strip.first + at];
    }
};

pub fn show(self: *Pictures, picture: Picture) void {
    self.all[self.next] = picture;
    self.all[self.next].age = 0;
    self.next = (self.next + 1) % most;
}

pub fn step(self: *Pictures) void {
    for (&self.all) |*picture| picture.age +|= 1;
}
