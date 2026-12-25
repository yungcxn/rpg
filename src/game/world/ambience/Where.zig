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
/// a tick ago
was: ?[2]f32 = null,
still: bool = true,
/// his first tick on the way after a stand
sets_off: bool = false,
/// his foot came down this tick
stepped: bool = false,
/// ticks since it last did
rested: u32 = std.math.maxInt(u32),
/// how high the sea stands, in steps of layout.Floor
sea: f32 = 0,
iron: @import("iron.zig").Near = .{},
crowns: air.Crowns = .{},
scared: bool = false,
howled: u8 = long_ago,
