//! the cyborg's fork: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"pitch"};
/// its bodies in the band, in this order (zig build px -- bodies fork)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "fk_cut", .frames = &.{ 0, 1, 2 } },
    .{ .name = "fk_back", .frames = &.{ 0, 1, 2 } },
    .{ .name = "fk_stab", .frames = &.{ 0, 1, 2 } },
    .{ .name = "fk_break", .frames = &.{ 0, 1, 2 } },
    .{ .name = "fk_hold", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "fk_stamp", .frames = &.{ 0, 1, 3, 4 } },
    .{ .name = "fk_press", .frames = &.{ 0, 2, 4 } },
    .{ .name = "fk_plow", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "fk_reach", .frames = &.{0} },
    .{ .name = "fk_pluck", .frames = &.{ 0, 1, 2, 3 } },
};

/// a frame of a strip is two ticks
pub const cut: Body = swung("fk_cut", 10, 8, 18);
pub const back: Body = swung("fk_back", 10, 8, 16);
pub const stab: Body = swung("fk_stab", 12, 8, 24);
pub const breaks: Body = swung("fk_break", 18, 10, 18);
pub const string: Body = .of(.fork, poses, "fk_hold", .{ .loops = 4, .beats = &.{
    .{ .frame = 0, .ticks = 12 },
    .{ .frame = 1, .ticks = 12 },
    .{ .frame = 2, .ticks = 12 },
    .{ .frame = 3, .ticks = 12 },
} });
pub const pluck: Body = .of(.fork, poses, "fk_pluck", .{ .beats = &.{
    .{ .frame = 0, .ticks = 14 },
    .{ .frame = 1, .ticks = 12 },
    .{ .frame = 2, .ticks = 8 },
    .{ .frame = 3, .ticks = 6 },
} });
pub const lets_go: Body = .of(.fork, poses, "fk_reach", .{ .beats = &.{
    .{ .frame = 0, .ticks = 12 },
} });
pub const stamp: Body = .of(.fork, poses, "fk_stamp", .{ .beats = &.{
    .{ .frame = 0, .ticks = 18 },
    .{ .frame = 1, .ticks = 46 },
    .{ .frame = 2, .ticks = 6 },
    .{ .frame = 3, .ticks = 20 },
} });
pub const plow: Body = .of(.fork, poses, "fk_plow", .{ .loops = 4, .beats = &.{
    .{ .frame = 0, .ticks = 10 },
    .{ .frame = 1, .ticks = 10 },
    .{ .frame = 2, .ticks = 10 },
    .{ .frame = 3, .ticks = 10 },
} });
pub const lift: Body = .of(.fork, poses, "fk_stamp", .{ .beats = &.{
    .{ .frame = 2, .ticks = 8 },
    .{ .frame = 3, .ticks = 24 },
} });

fn swung(comptime name: []const u8, windup: u8, out: u8, rest: u8) Body {
    return .of(.fork, poses, name, .{ .beats = &.{
        .{ .frame = 0, .ticks = windup },
        .{ .frame = 1, .ticks = out },
        .{ .frame = 2, .ticks = rest },
    } });
}
