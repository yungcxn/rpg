//! what the gallows leave in the grass: where a thrown one came down, where the nails went in

all: [most]Print = @splat(.{}),
next: u8 = 0,

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");

const Prints = @This();
const Tables = zombie_pack.Tables;
pub const Fx = Tables.Of(.gallowsfx);
pub const most = 32;

pub const Print = struct {
    move: Fx.Move = .marka,
    level: u2 = 1,
    at: [2]i16 = .{ 0, 0 },
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: the grass has closed over it
    pub fn at_frame(self: *const Print) ?*const Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, .right)) return null;
        const strip = Fx.strip(self.move, self.level, .right);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }
};

pub fn step(self: *Prints) void {
    for (&self.all) |*print| print.age +|= 1;
}

/// `at`: px as seen
pub fn put(self: *Prints, move: Fx.Move, level: u2, at: [2]f64) void {
    self.all[self.next] = .{
        .move = move,
        .level = level,
        .at = .{ @intFromFloat(@round(at[0])), @intFromFloat(@round(at[1])) },
        .age = 0,
    };
    self.next = (self.next + 1) % most;
}

/// four short furrows the way `way` a hand went, on the ground as it is
pub fn nails(self: *Prints, level: u2, at: [2]f64, way: [2]f64) void {
    const ways = [_]Fx.Move{
        .nails0, .nails1, .nails2, .nails3, .nails4, .nails5, .nails6, .nails7,
    };
    const eighths = trig.atan2(way[1], way[0]) / (std.math.pi / 4.0);
    self.put(ways[@intFromFloat(number.past(number.half_even(eighths), ways.len))], level, at);
}
