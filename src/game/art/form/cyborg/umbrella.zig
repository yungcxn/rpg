//! the cyborg's umbrella: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"canopy"};
/// its bodies in the band, in this order (zig build px -- bodies umbrella)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "um_cane", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7, 14, 17, 18, 19 } },
};

fn body(comptime beats: []const [2]u8, comptime loops: u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.umbrella, poses, "um_cane", .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks
pub const stab: Body = body(&.{ .{ 1, 12 }, .{ 2, 16 } }, 0);
pub const turned_stab: Body = body(&.{ .{ 4, 12 }, .{ 3, 16 } }, 0);
/// a step after his foe first
pub const stepped_stab: Body = body(&.{ .{ 6, 4 }, .{ 7, 4 }, .{ 1, 4 }, .{ 2, 16 } }, 0);
pub const last_stab: Body = body(&.{ .{ 4, 12 }, .{ 3, 18 }, .{ 8, 8 } }, 0);
/// slow steps behind the open cloth
pub const strolls: Body = body(&.{ .{ 6, 6 }, .{ 10, 6 }, .{ 7, 6 }, .{ 11, 6 } }, 4);
pub const braced: Body = body(&.{.{ 5, 20 }}, 0);
/// thrown back by a blow the slack cloth stopped
pub const heels: Body = body(&.{.{ 9, 20 }}, 0);
/// shut, he leans into the shot
pub const shoots: Body = body(&.{ .{ 1, 10 }, .{ 2, 38 }, .{ 8, 8 } }, 0);
pub const shoots_great: Body = body(&.{ .{ 1, 14 }, .{ 2, 30 }, .{ 8, 8 } }, 0);
