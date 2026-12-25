//! the cyborg's drill: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"auger"};
/// its bodies in the band, in this order (zig build px -- bodies drill)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "dr_thrust", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7, 8 } },
    .{ .name = "dr_dive", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
};

fn body(comptime name: []const u8, comptime beats: []const [2]u8, comptime loops: u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.drill, poses, name, .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks: dr_a_light_<level> from its frame 5, 19, 23, 53 on
pub const thrusts: Body = body("dr_thrust", &.{ .{ 0, 16 }, .{ 1, 12 }, .{ 2, 16 } }, 0);
pub const thrusts_on: Body = body("dr_thrust", &.{ .{ 2, 8 }, .{ 3, 10 }, .{ 7, 14 } }, 0);
/// the bit stays in: a step a bite
pub const bores: Body = body("dr_thrust", &.{ .{ 3, 10 }, .{ 7, 10 }, .{ 8, 10 } }, 2);
pub const steps_through: Body = body(
    "dr_thrust",
    &.{ .{ 4, 16 }, .{ 5, 8 }, .{ 3, 20 }, .{ 2, 16 } },
    0,
);
pub const flies_through: Body = body("dr_thrust", &.{ .{ 4, 16 }, .{ 5, 20 }, .{ 6, 20 } }, 0);
/// dr_heavy_<level> from its frame 4 (45), 28 and 91 on
pub const dives: Body = body("dr_dive", &.{ .{ 0, 12 }, .{ 1, 18 } }, 0);
/// never seen: he is under the ground
pub const below: Body = body("dr_dive", &.{.{ 3, 18 }}, 0);
pub const hops_out: Body = body("dr_dive", &.{ .{ 3, 10 }, .{ 4, 22 }, .{ 5, 14 } }, 0);
pub const leaps_out: Body = body("dr_dive", &.{ .{ 3, 10 }, .{ 4, 32 }, .{ 5, 14 } }, 0);
