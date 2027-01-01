//! waves that run through the turf as through water, round what breaks it from below

const Waves = @This();

pub const most = 8;
all: [most]Ring = @splat(.{}),
next: u8 = 0,

const lamplight = @import("../../../art/form/alien/lure/lamplight.zig");

pub const Ring = struct {
    wave: lamplight.Wave = .{ .from = 0, .to = 0, .high = 0, .seed = 0 },
    /// px on the ground
    at: [2]f32 = .{ 0, 0 },
    /// ticks it lasts; age under 0: it is still to come
    lasts: i16 = 0,
    age: i16 = 0,

    /// 0 to 1 of its way, null: it is not there
    pub fn gone(ring: *const Ring) ?f64 {
        if (ring.age < 0 or ring.age >= ring.lasts) return null;
        return @as(f64, @floatFromInt(ring.age)) / @as(f64, @floatFromInt(ring.lasts));
    }
};

/// px from its middle it begins and ends at, how high, how many ticks, after how many
pub const Run = struct { from: f64, to: f64, high: f64, ticks: i16, after: i16 = 0 };

pub fn run(self: *Waves, at: [2]f32, how: Run) void {
    self.all[self.next] = .{
        .wave = .{ .from = how.from, .to = how.to, .high = how.high, .seed = 7 +% self.next },
        .at = at,
        .lasts = how.ticks,
        .age = -how.after,
    };
    self.next = (self.next + 1) % most;
}

pub fn step(self: *Waves) void {
    for (&self.all) |*ring| if (ring.age < ring.lasts) {
        ring.age += 1;
    };
}
