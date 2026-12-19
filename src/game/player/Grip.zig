//! the player in a pigeonhole post's tongs: lifted, shaken, thrown along its facing (entity/mob)

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fixed = @import("engine:fixed.zig");

const Grip = @This();

by: u8,
tick: u8 = 0,
// subpixels: where the beat set off, and the throw's whole way from there
from: @Vector(2, i32),
throw: @Vector(2, i32),

pub const hoist_ticks = 8;
pub const shake_ticks = 18;
pub const fly_ticks = 16;
pub const total = hoist_ticks + shake_ticks + fly_ticks;
pub const throw_px = 64;
const tong_z = 12;
const fly_z = 14;
pub const harm = 20;
pub const land_cool = 30;

pub const Beat = enum { lift, shake, fly };

pub fn beat(self: Grip) Beat {
    const lengths = [_]u32{ hoist_ticks, shake_ticks, fly_ticks };
    return SheetStrip.step_at(Beat, &.{ .lift, .shake, .fly }, &lengths, self.tick);
}

// the tick a beat starts on and its length
fn span(of: Beat) [2]u8 {
    return switch (of) {
        .lift => .{ 0, hoist_ticks },
        .shake => .{ hoist_ticks, shake_ticks },
        .fly => .{ hoist_ticks + shake_ticks, fly_ticks },
    };
}

// FIXME wpx: a runtime split over elapsed ticks (the throw is 64 px in 16 ticks): a fixed
//   speed a tick with fixed.toward, or the rule's exception noted (as the ledge hop)
/// as far from `from` to `to` as the beat has gone (a beat's length is comptime: no divide)
pub fn part(self: Grip, from: @Vector(2, i32), to: @Vector(2, i32)) @Vector(2, i32) {
    return switch (self.beat()) {
        inline else => |of| {
            const start, const length = comptime span(of);
            const done: @Vector(2, i32) = @splat(self.tick - start);
            return from + @divTrunc((to - from) * done, @as(@Vector(2, i32), @splat(length)));
        },
    };
}

/// the player's height over the ground in subpixels: up to the tongs, a shudder, an arc down
pub fn height(self: Grip) i32 {
    return heights[self.tick];
}

const heights = blk: {
    var out: [total + 1]i32 = undefined;
    for (&out, 0..) |*at, tick| {
        const grip: Grip = .{ .by = 0, .tick = tick, .from = .{ 0, 0 }, .throw = .{ 0, 0 } };
        const start, const length = span(grip.beat());
        const t = @as(f64, @floatFromInt(tick - start)) / @as(f64, @floatFromInt(length));
        const shudder: f64 = if (tick / 2 % 2 == 0) 1 else -1;
        at.* = fixed.sub(switch (grip.beat()) {
            .lift => tong_z * t,
            .shake => tong_z + shudder,
            .fly => tong_z * (1 - t) + @sin(t * std.math.pi) * fly_z,
        });
    }
    break :blk out;
};
