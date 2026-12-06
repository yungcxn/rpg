//! the overlay frame geometry shared by the blade and rake commands

const std = @import("std");

pub const overlay_x = 16;
pub const overlay_y = 8;
pub const overlay_feet = 40;
pub const overlay_px = 48;

pub fn turn(from_deg: f32, to_deg: f32) f32 {
    return @mod(to_deg - from_deg + 540, 360) - 180;
}

pub fn unit(deg: f32) [2]f32 {
    const rad = deg * std.math.pi / 180;
    return .{ @cos(rad), @sin(rad) };
}

test "turn takes the short way" {
    try std.testing.expectEqual(@as(f32, 20), turn(170, -170));
    try std.testing.expectEqual(@as(f32, -90), turn(0, -90));
}
