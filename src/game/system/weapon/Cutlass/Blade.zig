//! where his cutlass is while his hand is off it: in the turf behind him, or turning over him

const std = @import("std");
const trig = @import("engine:trig.zig");

const Blade = @This();

pub const Where = enum { hand, stuck, loose };

where: Where = .hand,
/// the tick it went in, or was kicked out
since: u32 = 0,
/// his sword hand as he let go: the ground under it, field px as `feet_middle` is, px over it
at: [2]f32 = .{ 0, 0 },
up: f32 = 0,
/// as the marks gave it, on the screen: 0 right, 90 down
degrees: f32 = 99,
/// loose: strip frames in the air, and his raised hand from his feet, him not mirrored
frames: u16 = 0,
catch_hand: [2]f32 = .{ 9, -17 },
left: bool = false,
/// the edge looks the other way round
turned: bool = false,
/// the skull's gold is in it: from the burst of the coin until he has it back
golden: bool = false,

/// the ground its point is in, for the earth it throws
pub fn foot(blade: *const Blade) [2]f32 {
    const aim: f64 = std.math.degreesToRadians(blade.degrees);
    const slant: f32 = @floatCast(trig.cos(aim) / trig.sin(aim));
    return .{ blade.at[0] + blade.up * slant, blade.at[1] };
}

test "blade: upright it stands under its hilt, slant beside it, mirrored on the other side" {
    const t = std.testing;
    var blade: Blade = .{ .at = .{ 100, 50 }, .up = 20, .degrees = 90 };
    try t.expectApproxEqAbs(100, blade.foot()[0], 0.01);
    blade.degrees = 60;
    const beside = blade.foot()[0] - 100;
    try t.expect(beside > 11 and beside < 12);
    blade.degrees = 120;
    try t.expectApproxEqAbs(-beside, blade.foot()[0] - 100, 0.01);
}
