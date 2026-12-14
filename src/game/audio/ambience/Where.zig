//! where and when the land is heard from: the tick, hour, place, weather and what scared it

const std = @import("std");
const world_air = @import("../../world/air.zig");
const world_weather = @import("../../world/weather.zig");
const world_ground = @import("../../world/ground.zig");

pub const long_ago = std.math.maxInt(u8);

tick: u32,
hour: f32,
water: ?@Vector(2, f32) = null,
buzz: ?@Vector(2, f32) = null,
near: world_ground.Near = @splat(world_ground.far),
forest_pan: i8 = 0,
weather: world_weather.State = .{},
at: [2]f32,
still: bool = true,
crowns: world_air.Crowns = .{},
scared: bool = false,
howled: u8 = long_ago,
