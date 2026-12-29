//! what the zombie's arm leaves behind: five fingers thrown open, its palm in the turf, its ruts

const std = @import("std");
const form_pack = @import("form_pack");
const SheetStrip = @import("engine:sheet/Strip.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");

const Dig = @This();
const Tables = zombie_pack.Tables;
pub const Fx = Tables.Of(.armfx);
pub const most = 24;

all: [most]Mark = @splat(.{}),
next: u8 = 0,

pub const Mark = struct {
    move: Fx.Move = .crater,
    level: u2 = 1,
    facing: form_pack.Facing = .right,
    flip: bool = false,
    at: [2]i16 = .{ 0, 0 },
    /// px over the ground
    up: i8 = 0,
    age: u16 = gone,

    const gone = std.math.maxInt(u16);

    /// null: it is healed
    pub fn at_frame(self: *const Mark) ?*const Tables.Frame {
        if (self.age >= Fx.ticks(self.move, self.level, self.facing)) return null;
        const strip = Fx.strip(self.move, self.level, self.facing);
        return &Tables.frames[strip.first + Tables.frame_at(strip, self.age)];
    }

    /// it lies in the grass, else it stands over it a moment
    pub fn lies(self: *const Mark) bool {
        return switch (self.move) {
            .crater, .palm, .palmbig, .rut1, .rut2 => true,
            .clap, .smash, .hurled => false,
        };
    }
};

pub fn step(self: *Dig) void {
    for (&self.all) |*mark| mark.age +|= 1;
}

pub const Put = struct { level: u2, dir: SheetStrip.Dir = .right, up: f32 = 0 };

pub fn put(self: *Dig, move: Fx.Move, at: [2]f32, how: Put) void {
    self.all[self.next] = .{
        .move = move,
        .level = how.level,
        .facing = switch (how.dir) {
            .down => .down,
            .up => .up,
            .right, .left => .right,
        },
        .flip = how.dir == .left,
        .at = .{ @intFromFloat(@round(at[0])), @intFromFloat(@round(at[1])) },
        .up = @intFromFloat(@round(@min(how.up, 120))),
        .age = 0,
    };
    self.next = (self.next + 1) % most;
}

/// one of its two ruts, every so many ticks as it goes on
pub fn ruts(self: *Dig, ticks: u32, at: [2]f32, way: [2]f64, level: u2) void {
    const every = 8;
    if (ticks % every != 0) return;
    const first = ticks % (2 * every) == 0;
    self.put(if (first) .rut1 else .rut2, at, .{ .level = level, .dir = toward(way) });
}

/// the side of the four a way on the screen goes to
pub fn toward(way: [2]f64) SheetStrip.Dir {
    if (@abs(way[0]) > @abs(way[1]) * 0.8) return if (way[0] > 0) .right else .left;
    return if (way[1] > 0) .down else .up;
}
