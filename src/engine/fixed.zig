//! fixed point: sim positions and steps in subpixels, 1/256 of an art px, as i32 vectors

const std = @import("std");

const fraction_bits = 8;
/// one art px in subpixels
pub const one: i32 = 1 << fraction_bits;

/// a position or a step in subpixels
pub const Vec = @Vector(2, i32);

/// a comptime amount of px in subpixels, rounded to the nearest
pub fn sub(comptime px_amount: comptime_float) i32 {
    return @intFromFloat(@round(px_amount * @as(comptime_float, one)));
}

/// the whole art px a position lies in, floored: subpixel -1 is px -1
pub fn px(at: Vec) Vec {
    return at >> @splat(fraction_bits);
}

/// whole art px as a position at the px's start
pub fn from_px(at: Vec) Vec {
    return at << @splat(fraction_bits);
}

// shortcut: float views while mobs, shots, fight specs and the view stay float; fp-sweep cuts them
pub fn to_float(at: Vec) @Vector(2, f32) {
    return @as(@Vector(2, f32), @floatFromInt(at)) / @as(@Vector(2, f32), @splat(one));
}

pub fn from_float(amount: f32) i32 {
    return @intFromFloat(@round(amount * one));
}

pub fn from_floats(at: @Vector(2, f32)) Vec {
    return @intFromFloat(@round(at * @as(@Vector(2, f32), @splat(one))));
}

test "px floors both ways and from_px is its inverse on a px's start" {
    try std.testing.expectEqual(Vec{ 0, -1 }, px(.{ one - 1, -1 }));
    try std.testing.expectEqual(Vec{ 3, -2 }, px(.{ 3 * one, -2 * one }));
    try std.testing.expectEqual(Vec{ -3, -4 }, px(.{ -3 * one + 5, -3 * one - 1 }));
    try std.testing.expectEqual(Vec{ 5 * one, -7 * one }, from_px(.{ 5, -7 }));
    try std.testing.expectEqual(384, sub(1.5));
    try std.testing.expectEqual(-26, sub(-0.1));
}
