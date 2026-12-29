//! what a hand of nails leaves on whom it struck: four torn cuts, a moment long

const std = @import("std");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");

const Nails = @This();
const Tables = zombie_pack.Tables;
const Case = Tables.Of(.case);
const most = 8;

all: [most]Mark = @splat(.{}),
next: u8 = 0,

pub const Mark = struct {
    level: u2 = 1,
    at: [2]i16 = .{ 0, 0 },
    /// px over the ground
    up: u8 = 0,
    /// the blow went to the left
    left: bool = false,
    age: u8 = std.math.maxInt(u8),

    /// null: it is gone
    pub fn at_frame(self: *const Mark) ?*const Tables.Frame {
        if (self.age >= Case.ticks(.mark, self.level, .right)) return null;
        const strip = Case.strip(.mark, self.level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }
};

pub fn step(self: *Nails) void {
    for (&self.all) |*mark| mark.age +|= 1;
}

pub fn put(self: *Nails, at: [2]f64, up: f64, left: bool, level: u2) void {
    self.all[self.next] = .{
        .level = level,
        .at = .{ @intFromFloat(@round(at[0])), @intFromFloat(@round(at[1])) },
        .up = @intFromFloat(@round(@min(up, 120))),
        .left = left,
        .age = 0,
    };
    self.next = (self.next + 1) % most;
}

test "nails: a mark plays out and is gone" {
    const t = std.testing;
    for (1..zombie_pack.levels + 1) |level| {
        var nails: Nails = .{};
        nails.put(.{ 100, 80 }, 9, false, @intCast(level));
        var ticks: usize = 0;
        while (nails.all[0].at_frame() != null) : (ticks += 1) nails.step();
        try t.expect(ticks > 6 and ticks < 40);
        try t.expectEqual(null, nails.all[1].at_frame());
    }
}
