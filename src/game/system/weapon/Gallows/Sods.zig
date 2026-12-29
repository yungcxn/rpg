//! the grass torn open where the dead one drags its foes home: the ways they went, closing again

ways: [most]Way = @splat(.{}),
next: u8 = 0,

const Sods = @This();
pub const most = 72;
/// ticks a px of it stays at most
pub const stays = 132;

/// px as seen
pub const Way = struct {
    from: [2]f32 = .{ 0, 0 },
    to: [2]f32 = .{ 0, 0 },
    age: u8 = gone,
    const gone = 255;

    pub fn live(self: *const Way) bool {
        return self.age < stays;
    }
};

pub fn step(self: *Sods) void {
    for (&self.ways) |*way| way.age +|= 1;
}

pub fn tears(self: *Sods, from: [2]f32, to: [2]f32) void {
    self.ways[self.next] = .{ .from = from, .to = to, .age = 0 };
    self.next = (self.next + 1) % most;
}
