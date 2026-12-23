//! the cyborg's buster: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"buster"};
/// its bodies in the band, in this order (zig build px -- bodies buster)
pub const poses: []const arm_band.Pose = &.{};
