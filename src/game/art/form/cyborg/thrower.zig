//! the cyborg's thrower: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"grasp"};
/// its bodies in the band, in this order (zig build px -- bodies thrower)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "bare_hn_club", .frames = &.{ 0, 1, 2, 3, 4, 5, 6 } },
    .{ .name = "bare_hn_drag", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "bare_hn_under", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "bare_hn_heel", .frames = &.{
        0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15,
    } },
    .{ .name = "bare_hn_tower", .frames = &.{ 0, 1, 2, 3, 4 } },
    .{ .name = "bare_hn_sole", .frames = &.{ 0, 1 } },
    .{ .name = "bare_hn_hurl", .frames = &.{ 0, 1 } },
    .{ .name = "bare_hn_floored", .frames = &.{ 0, 1 } },
    .{ .name = "bare_hn_lies", .frames = &.{ 0, 1 } },
    .{ .name = "bare_hn_sits", .frames = &.{ 0, 1 } },
};

fn body(
    comptime name: []const u8,
    comptime beats: []const [2]u8,
    comptime loops: u8,
) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.thrower, poses, name, .{ .beats = &own, .loops = loops });
}

/// a frame of a strip is two ticks
pub const grabs: Body = body("bare_hn_club", &.{.{ 0, 26 }}, 0);
pub const brings: Body = body("bare_hn_club", &.{ .{ 1, 22 }, .{ 2, 20 } }, 0);
pub const round: Body = body("bare_hn_sole", &.{ .{ 0, 8 }, .{ 1, 8 }, .{ 0, 8 }, .{ 1, 8 } }, 0);
pub const rising: Body = body(
    "bare_hn_club",
    &.{ .{ 5, 12 }, .{ 6, 18 }, .{ 1, 14 }, .{ 0, 12 } },
    0,
);
pub const throws: Body = body("bare_hn_club", &.{ .{ 1, 10 }, .{ 2, 28 } }, 0);
pub const drags: Body = body("bare_hn_drag", &.{ .{ 0, 8 }, .{ 1, 8 }, .{ 2, 8 }, .{ 3, 8 } }, 4);
/// once round the hand that holds the grass, then his knees come in under him
pub const heels: Body = turning: {
    var beats: [18][2]u8 = undefined;
    beats[0] = .{ 15, 4 };
    for (beats[1..15], 0..) |*beat, step| beat.* = .{ step, 2 };
    beats[15] = .{ 14, 2 };
    beats[16] = .{ 15, 4 };
    beats[17] = .{ 15, 14 };
    const own = beats;
    break :turning body("bare_hn_heel", &own, 0);
};
pub const picks: Body = body("bare_hn_tower", &.{ .{ 0, 10 }, .{ 1, 12 } }, 0);
/// slow steps under what lies on his palm
pub const bears: Body = body("bare_hn_under", &.{ .{ 0, 8 }, .{ 1, 8 }, .{ 2, 8 }, .{ 3, 8 } }, 4);
pub const leans_back: Body = body("bare_hn_tower", &.{.{ 2, 20 }}, 0);
pub const leans_ahead: Body = body("bare_hn_tower", &.{.{ 3, 20 }}, 0);
pub const fells: Body = body("bare_hn_tower", &.{ .{ 3, 6 }, .{ 4, 42 } }, 0);
/// it comes down on him: his knees give, he goes over backwards, lies, sits up
pub const drops: Body = .of(.thrower, poses, "bare_hn_floored", .{ .with = 2, .beats = &.{
    .{ .frame = 0, .ticks = 8 },
    .{ .frame = 1, .ticks = 9 },
    .{ .frame = 2, .ticks = 3 },
    .{ .frame = 3, .ticks = 5 },
    .{ .frame = 2, .ticks = 17 },
    .{ .frame = 4, .ticks = 12 },
    .{ .frame = 5, .ticks = 10 },
} });

test {
    _ = @import("thrower/debris.zig");
}
