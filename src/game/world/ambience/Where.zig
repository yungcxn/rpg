//! where and when the land is heard from: the tick, hour, place, weather and what scared it

const std = @import("std");
const air = @import("../air.zig");
const world_ground = @import("../ground.zig");

pub const long_ago = std.math.maxInt(u8);

tick: u32,
hour: f32,
water: ?@Vector(2, f32) = null,
buzz: ?@Vector(2, f32) = null,
near: world_ground.Near = @splat(world_ground.far),
forest_pan: i8 = 0,
weather: @import("../weather.zig").State = .{},
at: [2]f32,
still: bool = true,
crowns: air.Crowns = .{},
scared: bool = false,
howled: u8 = long_ago,
