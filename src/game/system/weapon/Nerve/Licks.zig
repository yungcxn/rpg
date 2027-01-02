//! the tongues of fire the burst runs along the nerve, each its frame as rows of one color

const Licks = @This();

all: [most]Tongue = @splat(.{}),
next: u8 = 0,

const Flame = @import("../../../art/form/alien/Flame.zig");

/// one past the last takes the oldest's place: a burst lights three, four frames apart
pub const most = 4;

pub const Tongue = struct {
    flame: Flame = .{},
    /// px on the ground its root stands on
    at: [2]f32 = .{ 0, 0 },
    /// where it ends
    far: [2]f32 = .{ 0, 0 },
    age: u8 = gone,

    const gone = 255;

    pub fn lit(self: *Tongue) void {
        self.age = 0;
        self.flame.draws(0);
    }

    pub fn live(self: *const Tongue) bool {
        return self.age <= self.flame.life;
    }
};

/// a new one to fill in, `lit` then
pub fn take(self: *Licks) *Tongue {
    defer self.next = (self.next + 1) % most;
    return &self.all[self.next];
}

/// all out
pub fn clear(self: *Licks) void {
    for (&self.all) |*tongue| tongue.age = Tongue.gone;
    self.next = 0;
}

/// a frame
pub fn step(self: *Licks) void {
    for (&self.all) |*tongue| {
        if (!tongue.live()) continue;
        tongue.age += 1;
        if (tongue.live()) tongue.flame.draws(tongue.age);
    }
}
