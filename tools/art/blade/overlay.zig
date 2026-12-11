//! the overlay frame geometry shared by the blade and rake commands

const std = @import("std");
const blade_room = @import("blade_room");

pub const overlay_x = 16;
pub const overlay_y = 8;
pub const overlay_feet = 40;
pub const overlay_px = 48;

// FIXME: Room and cell_room copy blade_room's four fields one by one for blade.zig to pass around:
// use blade_room's values (or one struct it exports) directly
pub const Room = struct { left: usize = 0, right: usize = 0, up: usize = 0, down: usize = 0 };

// the game's blade cell around the overlay frame (src/game/art/base/blade_room.zig)
pub const cell_room: Room = .{
    .left = blade_room.left,
    .right = blade_room.right,
    .up = blade_room.up,
    .down = blade_room.down,
};

comptime {
    if (blade_room.frame_px != overlay_px) @compileError("the blade cell frames this overlay");
    // draw rounds halves to even: only an even shift draws a spec the same px over
    if (blade_room.left % 2 != 0 or blade_room.up % 2 != 0) @compileError("an odd room shift");
}

// FIXME: turn and unit are angle math, not overlay geometry: they join the shared vector and
// angle helpers (engine vecmath.zig thread) the px tools and the game both reach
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
