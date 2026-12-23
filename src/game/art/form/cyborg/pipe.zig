//! the cyborg's pipe: its bodies' cells in its band, its effects drawn through a pen (pipe/)

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"blower"};
/// its bodies in the band, in this order (zig build px -- bodies pipe)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "gl_lash", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 10, 11, 12, 13 } },
    .{ .name = "gl_far", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "gl_blow", .frames = &.{ 0, 1, 2, 3, 4, 5, 8 } },
    .{ .name = "gl_bat", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7, 8 } },
};

/// the pipe's angle in each frame listed, as he faces right (the page's own)
pub const angles = [_][]const f64{
    &.{ 10, 160, -4, -120, -50, -150, 0, -40, -8, 28, -12 },
    &.{ 2, 2, 2, 2 },
    &.{ -38, 5, 5, -48, 4, -24, -2 },
    &.{ -50, 6, 190, 0, -40, 130, -62, -150, 14 },
};

/// that angle for a spot of the band's facing
pub fn angle_at(spot: usize) f64 {
    var from: usize = 0;
    for (angles) |row| {
        if (spot < from + row.len) return row[spot - from];
        from += row.len;
    }
    return 0;
}

fn body(comptime name: []const u8, comptime beats: []const [2]u8, comptime loops: u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.pipe, poses, name, .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks
pub const lash: Body = body("gl_lash", &.{ .{ 1, 10 }, .{ 2, 22 } }, 0);
pub const lash_back: Body = body("gl_lash", &.{ .{ 3, 10 }, .{ 4, 22 } }, 0);
pub const stab: Body = body("gl_lash", &.{ .{ 5, 18 }, .{ 6, 24 } }, 0);
pub const whirl: Body = body("gl_lash", &.{ .{ 7, 8 }, .{ 8, 6 }, .{ 9, 8 }, .{ 10, 6 } }, 4);
pub const throw: Body = body("gl_lash", &.{ .{ 9, 2 }, .{ 1, 6 }, .{ 3, 2 }, .{ 2, 24 } }, 0);
pub const puff: Body = body("gl_blow", &.{ .{ 0, 14 }, .{ 1, 18 }, .{ 5, 16 } }, 0);
pub const blow: Body = body("gl_blow", &.{ .{ 1, 18 }, .{ 2, 26 } }, 0);
pub const blow_on: Body = body("gl_blow", &.{
    .{ 1, 18 }, .{ 0, 10 }, .{ 2, 18 }, .{ 3, 12 }, .{ 4, 20 },
}, 0);
pub const tap: Body = body("gl_blow", &.{ .{ 5, 16 }, .{ 6, 34 } }, 0);
pub const carry: Body = body("gl_far", &.{ .{ 0, 8 }, .{ 1, 8 }, .{ 2, 8 }, .{ 3, 8 } }, 4);
pub const juggle: Body = body("gl_bat", &.{
    .{ 1, 12 }, .{ 0, 8 }, .{ 1, 12 }, .{ 0, 8 }, .{ 1, 12 }, .{ 0, 8 },
}, 1);
pub const bat_small: Body = body("gl_bat", &.{ .{ 1, 12 }, .{ 2, 10 }, .{ 3, 10 }, .{ 4, 14 } }, 0);
pub const bat: Body = body("gl_bat", &.{ .{ 0, 10 }, .{ 2, 16 }, .{ 3, 10 }, .{ 4, 16 } }, 0);
pub const bat_row: Body = body("gl_bat", &.{
    .{ 2, 16 }, .{ 3, 8 },  .{ 4, 10 }, .{ 5, 18 },
    .{ 6, 18 }, .{ 7, 16 }, .{ 8, 20 },
}, 0);
