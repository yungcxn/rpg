//! the player in a pigeonhole post's tongs: lifted, shaken, thrown along its facing (entity/mob)

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_fixed = @import("engine:fixed.zig");

const Grip = @This();

by: u8,
tick: u8 = 0,
// subpixels: where the beat set off, and the throw's whole way from there
from: engine_fixed.Vec,
throw: engine_fixed.Vec,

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
    return EngineSheetStrip.step_at(Beat, &.{ .lift, .shake, .fly }, &lengths, self.tick);
}

// the tick a beat starts on and its length
fn span(of: Beat) [2]u8 {
    return switch (of) {
        .lift => .{ 0, hoist_ticks },
        .shake => .{ hoist_ticks, shake_ticks },
        .fly => .{ hoist_ticks + shake_ticks, fly_ticks },
    };
}

/// 0..1 through its beat
pub fn progress(self: Grip) f32 {
    const start, const length = span(self.beat());
    return @as(f32, @floatFromInt(self.tick - start)) / @as(f32, @floatFromInt(length));
}

/// as far from `from` to `to` as the beat has gone (a beat's length is comptime: no divide)
pub fn part(self: Grip, from: engine_fixed.Vec, to: engine_fixed.Vec) engine_fixed.Vec {
    return switch (self.beat()) {
        inline else => |of| {
            const start, const length = comptime span(of);
            const done: engine_fixed.Vec = @splat(self.tick - start);
            return from + @divTrunc((to - from) * done, @as(engine_fixed.Vec, @splat(length)));
        },
    };
}

/// the player's height over the ground: up to the tongs, a shudder, an arc down
pub fn height(self: Grip) f32 {
    const t = self.progress();
    return switch (self.beat()) {
        .lift => tong_z * t,
        .shake => tong_z + @as(f32, if (self.tick / 2 % 2 == 0) 1 else -1),
        .fly => tong_z * (1 - t) + @sin(t * std.math.pi) * fly_z,
    };
}
