//! the cyborg's buster: its bodies' cells in its band, its effects drawn through a pen

const std = @import("std");
const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"buster"};
/// its bodies in the band, in this order (zig build px -- bodies buster)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "bu_aim2", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
    .{ .name = "bu_aim3", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
    .{ .name = "bu_backfist", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "bu_fire", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "bu_full", .frames = &.{ 0, 1, 2, 3, 5 } },
    .{ .name = "bu_clench", .frames = &.{ 0, 1, 2, 3, 4, 5, 6 } },
    // the band's last line: the heavy's bodies run through all of it (Heavy)
    .{ .name = "bu_tap", .frames = &.{ 0, 1, 2 } },
    .{ .name = "bu_push", .frames = &.{ 0, 1, 2 } },
    .{ .name = "bu_snap", .frames = &.{ 0, 1 } },
    .{ .name = "bu_jab", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "bu_deep", .frames = &.{ 0, 1, 2, 3 } },
};

fn body(comptime name: []const u8, comptime beats: []const [2]u8) Body {
    comptime var out: [beats.len]SheetStrip.Beat = undefined;
    for (beats, &out) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
    const own = out;
    return .of(.buster, poses, name, .{ .beats = &own });
}

/// a frame of a strip is two ticks; walking under a load, a step a frame
pub const aims: Body = body("bu_aim2", &.{.{ 0, 6 }});
pub const braces: Body = body("bu_aim3", &.{.{ 0, 6 }});
pub const taps: Body = body("bu_tap", &.{ .{ 0, 6 }, .{ 1, 6 }, .{ 2, 6 } });
pub const fires: Body = body("bu_fire", &.{ .{ 0, 6 }, .{ 1, 6 }, .{ 2, 8 }, .{ 3, 6 } });
pub const fires_full: Body = body("bu_full", &.{
    .{ 0, 6 }, .{ 1, 4 }, .{ 2, 6 }, .{ 3, 14 }, .{ 4, 26 },
});

// where its poses stand in the last line, from its first cell
const Heavy = struct {
    const push = 3;
    const snap = 6;
    const jab = 8;
    const deep = 12;

    fn body_of(comptime beats: []const [2]u8) Body {
        comptime var out: Body = body("bu_tap", &.{.{ 0, 1 }});
        comptime for (std.enums.values(SheetStrip.Dir)) |dir| {
            out.strips.getPtr(dir).frames = arm_band.columns;
        };
        comptime var own: [beats.len]SheetStrip.Beat = undefined;
        for (beats, &own) |beat, *to| to.* = .{ .frame = beat[0], .ticks = beat[1] };
        const kept = own;
        out.beats = &kept;
        return out;
    }
};

/// his ticks are those of the jaws (fight/form/cyborg/buster.zig Beat): the arm is drawn back as
/// the claws come near
pub const sets: Body = Heavy.body_of(&.{
    .{ Heavy.push, 8 }, .{ Heavy.push + 1, 10 }, .{ Heavy.push + 2, 6 }, .{ Heavy.snap, 14 },
    .{ Heavy.jab, 10 },
});
/// his fist on the sphere, then drawn back again
pub const second: Body = Heavy.body_of(&.{
    .{ Heavy.jab + 2, 8 }, .{ Heavy.jab + 3, 6 }, .{ Heavy.snap, 8 }, .{ Heavy.jab, 10 },
});
pub const third: Body = Heavy.body_of(&.{
    .{ Heavy.jab + 2, 8 }, .{ Heavy.jab + 3, 6 }, .{ Heavy.snap, 2 }, .{ Heavy.jab, 10 },
});
/// the great blow by level: he leans back and drives it in once
pub const straight: Body = Heavy.body_of(&.{
    .{ Heavy.snap + 1, 4 }, .{ Heavy.jab, 4 }, .{ Heavy.jab + 1, 6 }, .{ Heavy.jab + 2, 8 },
    .{ Heavy.jab + 3, 12 },
});
pub const back_fist: Body = body("bu_backfist", &.{
    .{ 0, 8 }, .{ 1, 6 }, .{ 2, 8 }, .{ 3, 12 },
});
pub const hook: Body = Heavy.body_of(&.{
    .{ Heavy.snap + 1, 4 },  .{ Heavy.deep, 4 }, .{ Heavy.deep + 1, 6 }, .{ Heavy.deep + 2, 8 },
    .{ Heavy.deep + 3, 12 },
});
/// his hand held open, wrenched shut as a ring slams, thrown up by the burst
pub const calls: Body = body("bu_clench", &.{.{ 0, 12 }});
pub const shuts: Body = body("bu_clench", &.{ .{ 1, 6 }, .{ 0, 12 } });
pub const bursts: Body = body("bu_clench", &.{
    .{ 2, 4 }, .{ 3, 10 }, .{ 4, 12 }, .{ 5, 12 }, .{ 6, 10 },
});
pub const slips: Body = Heavy.body_of(&.{.{ Heavy.snap, 16 }});

test "buster: the heavy's poses stand in one line of the band, where its bodies look for them" {
    const names = [_][]const u8{ "bu_push", "bu_snap", "bu_jab", "bu_deep" };
    const spots = [_]usize{ Heavy.push, Heavy.snap, Heavy.jab, Heavy.deep };
    for (names, spots) |name, want| for (poses, 0..) |pose, i| {
        if (!std.mem.eql(u8, pose.name, name)) continue;
        const spot = arm_band.bands.get(.buster).spot_of(poses, i);
        try std.testing.expectEqual(2 * arm_band.columns + want, spot);
    };
}
