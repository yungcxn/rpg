//! a px of the gun: its color, and whether it burns by itself

const palette = @import("palette");

color: palette.Color,
glows: bool = false,

const Px = @This();

pub fn lit(color: palette.Color) Px {
    return .{ .color = color };
}

pub fn hot(color: palette.Color) Px {
    return .{ .color = color, .glows = true };
}

/// which of three colors: 0 under `first`, 1 under `second`, else 2
pub fn lane(at: f64, first: f64, second: f64) usize {
    return @as(usize, @intFromBool(at >= first)) + @intFromBool(at >= second);
}

/// what of `u` along and of `v` across it a gun fills
pub const Room = struct { behind: f64, ahead: f64, over: f64, under: f64 };
