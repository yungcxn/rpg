//! the cyborg's change into him and back: its poses' cells, him without the arm and it alone

const arm_band = @import("arm_band.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"change"};
/// in the band in this order (zig build px -- bodies change)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "bare_ch_call", .frames = &.{ 2, 3, 4, 5, 6 } },
    .{ .name = "arm_ch_call", .frames = &.{ 2, 3, 4, 5, 6 } },
    .{ .name = "bare_ch_send", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "arm_ch_send", .frames = &.{ 0, 1 } },
};
