//! the cyborg's wheel: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"spool"};
/// its bodies in the band, in this order (zig build px -- bodies wheel)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "wh_yo", .frames = &.{ 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11 } },
    .{ .name = "wh_walk", .frames = &.{ 0, 2, 3, 5 } },
    .{ .name = "wh_push", .frames = &.{ 0, 2, 3, 5, 6, 7, 8, 11 } },
    .{ .name = "wh_back", .frames = &.{ 0, 2, 3, 5 } },
    .{ .name = "wh_side", .frames = &.{ 0, 1, 2, 3 } },
};

fn body(comptime name: []const u8, comptime beats: []const [2]u8, comptime loops: u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.wheel, poses, name, .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks
pub const throws: Body = body("wh_yo", &.{ .{ 1, 11 }, .{ 2, 14 } }, 0);
pub const calls: Body = body("wh_yo", &.{ .{ 3, 6 }, .{ 4, 10 } }, 0);
pub const tows: Body = body("wh_yo", &.{ .{ 6, 8 }, .{ 7, 8 } }, 2);
pub const drives: Body = body("wh_push", &.{
    .{ 7, 8 }, .{ 0, 7 }, .{ 1, 7 }, .{ 2, 7 }, .{ 3, 7 },
}, 4);
pub const shoves: Body = body("wh_push", &.{ .{ 5, 4 }, .{ 6, 14 } }, 0);
pub const launches: Body = body("wh_push", &.{ .{ 5, 10 }, .{ 6, 26 } }, 0);
pub const spent: Body = body("wh_push", &.{.{ 4, 40 }}, 0);
pub const leads: Body = body("wh_walk", &.{ .{ 0, 8 }, .{ 1, 8 }, .{ 2, 8 }, .{ 3, 8 } }, 4);
pub const stands: Body = body("wh_push", &.{ .{ 0, 20 }, .{ 1, 20 } }, 2);
/// at home again, for a moment
pub const caught: Body = body("wh_yo", &.{.{ 5, 10 }}, 0);
/// drawing the load after him, stepping along the field
pub const backs: Body = body("wh_back", &.{ .{ 0, 7 }, .{ 1, 7 }, .{ 2, 7 }, .{ 3, 7 } }, 4);
pub const sidles: Body = body("wh_side", &.{ .{ 0, 7 }, .{ 1, 7 }, .{ 2, 7 }, .{ 3, 7 } }, 4);
