//! the cyborg's staff: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"staff"};
/// its bodies in the band, in this order (zig build px -- bodies staff)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "sf_rest", .frames = &.{ 0, 1 } },
    .{ .name = "sf_stab", .frames = &.{ 0, 1, 2, 3, 4 } },
    .{ .name = "sf_whirl", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "sf_vault", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
    .{ .name = "sf_hop", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
};

/// a frame of a strip is two ticks
pub const stab: Body = .of(.staff, poses, "sf_stab", .{ .beats = &.{
    .{ .frame = 0, .ticks = 10 },
    .{ .frame = 1, .ticks = 4 },
    .{ .frame = 2, .ticks = 16 },
} });
pub const vault: Body = .of(.staff, poses, "sf_vault", .{ .beats = &.{
    .{ .frame = 0, .ticks = 6 },
    .{ .frame = 1, .ticks = 6 },
    .{ .frame = 2, .ticks = 6 },
    .{ .frame = 3, .ticks = 8 },
    .{ .frame = 4, .ticks = 6 },
    .{ .frame = 5, .ticks = 4 },
    .{ .frame = 6, .ticks = 10 },
    .{ .frame = 7, .ticks = 6 },
} });
