//! the player in a pigeonhole post's tongs: lifted to them, shaken, thrown along its facing
// (the mob's grab attack: its decoy in entities/mobs)

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

const Grip = @This();

by: u8,
tick: u8 = 0,
from: @Vector(2, f32),
dir: @Vector(2, f32),

pub const hoist_ticks = 8;
pub const shake_ticks = 18;
pub const fly_ticks = 16;
pub const total = hoist_ticks + shake_ticks + fly_ticks;
pub const throw_px = 64;
pub const tong_z = 12;
pub const fly_z = 14;
pub const harm = 20;
pub const land_cool = 30;
pub const most_step = 4;

comptime {
    const tile_px = engine_shaders_layout.tile_px;
    std.debug.assert(throw_px / fly_ticks <= most_step and most_step < tile_px / 2);
}

pub const Beat = enum { lift, shake, fly };

pub fn beat(self: Grip) Beat {
    const lengths = [_]u32{ hoist_ticks, shake_ticks, fly_ticks };
    return EngineSheetStrip.step_at(Beat, &.{ .lift, .shake, .fly }, &lengths, self.tick);
}

/// how far through its beat, 0..1
pub fn through(self: Grip) f32 {
    const t: f32 = @floatFromInt(self.tick);
    return switch (self.beat()) {
        .lift => t / hoist_ticks,
        .shake => (t - hoist_ticks) / shake_ticks,
        .fly => (t - hoist_ticks - shake_ticks) / fly_ticks,
    };
}

/// the player's height over the ground: up to the tongs, a shudder, an arc down
pub fn height(self: Grip) f32 {
    const t = self.through();
    return switch (self.beat()) {
        .lift => tong_z * t,
        .shake => tong_z + @as(f32, if (self.tick / 2 % 2 == 0) 1 else -1),
        .fly => tong_z * (1 - t) + @sin(t * std.math.pi) * fly_z,
    };
}
