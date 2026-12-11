//! sheet cells of the banger: walk, hiss, bang, shove, its turns and topple

const crab = @import("crab.zig");

pub const w = crab.w;
pub const feet_up = 4;
pub const walk = crab.strips(.{ .{ 0, 74 }, .{ 16, 74 }, .{ 32, 74 } }, 4);
pub const hiss = crab.strips(.{ .{ 48, 74 }, .{ 56, 74 }, .{ 64, 74 } }, 2);
pub const bang = crab.strips(.{ .{ 48, 29 }, .{ 56, 29 }, .{ 64, 29 } }, 2);
pub const shove = crab.strips(.{ .{ 72, 29 }, .{ 80, 29 }, .{ 88, 29 } }, 2);
pub const hurt = crab.strips(.{ .{ 72, 74 }, .{ 96, 29 }, .{ 100, 29 } }, 1);
pub const turn_down_right = crab.one(5, 33, 3);
pub const turn_right_up = crab.one(17, 33, 3);
pub const topple = crab.one(29, 33, 2);
pub const death = crab.one(37, 33, 3);
pub const Hiss = enum(u8) { braced, snow };
pub const Bang = enum(u8) { bang, vent };
pub const Shove = enum(u8) { cock, kick };
