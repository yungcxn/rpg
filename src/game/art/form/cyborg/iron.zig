//! the cyborg's iron: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"heat"};
/// its bodies in the band, in this order (zig build px -- bodies iron)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "ht_aim", .frames = &.{ 0, 1 } },
    .{ .name = "ht_kick", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "ht_back", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
    .{ .name = "ht_dud", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "ht_fuse", .frames = &.{ 0, 1, 2, 3, 4, 5, 6 } },
    .{ .name = "ht_snap", .frames = &.{ 0, 1 } },
};

/// degrees the arm points in each frame listed, as he faces right (the page's own)
pub const angles = [_]f64{
    // aim, kick, back, dud
    0,  0,   -8, 0,  0,  0,  0,  0,   0,   0, 0, 0, 50, 30, 4, 50,
    // fuse, snap
    50, -20, 10, 24, 24, 26, 26, -50, -20,
};

fn body(comptime name: []const u8, comptime beats: []const [2]u8, comptime loops: u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.iron, poses, name, .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks
pub const aim: Body = body("ht_aim", &.{ .{ 0, 6 }, .{ 1, 4 } }, 0);
pub const kicked: Body = body("ht_kick", &.{ .{ 1, 14 }, .{ 3, 14 } }, 0);
pub const thrown: Body = body("ht_kick", &.{ .{ 0, 14 }, .{ 1, 16 }, .{ 2, 6 }, .{ 3, 6 } }, 0);
pub const backs: Body = body("ht_back", &.{
    .{ 0, 6 }, .{ 1, 6 }, .{ 2, 6 }, .{ 3, 6 }, .{ 4, 6 }, .{ 5, 6 },
}, 6);
pub const waits: Body = body("ht_kick", &.{.{ 3, 10 }}, 0);
pub const sets: Body = body("ht_fuse", &.{ .{ 0, 14 }, .{ 1, 14 }, .{ 2, 17 } }, 0);
pub const holds: Body = body("ht_fuse", &.{ .{ 3, 6 }, .{ 5, 6 } }, 2);
pub const looks: Body = body("ht_fuse", &.{ .{ 4, 6 }, .{ 6, 6 } }, 2);
pub const clicks: Body = body("ht_dud", &.{ .{ 0, 6 }, .{ 1, 4 }, .{ 2, 12 }, .{ 3, 6 } }, 0);
pub const snaps: Body = body("ht_snap", &.{ .{ 0, 6 }, .{ 1, 4 } }, 0);
