//! the cyborg's fangs: its bodies' cells in its band, its effects drawn through a pen

const arm_band = @import("arm_band.zig");
const Body = @import("Body.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");

/// where its poses come from: agent/workfiles/blender/cyborg/arsenal/<group>.py
pub const groups: []const []const u8 = &.{"fangs"};
/// its bodies in the band, in this order (zig build px -- bodies fangs)
pub const poses: []const arm_band.Pose = &.{
    .{ .name = "fg_hunt", .frames = &.{ 0, 1, 2, 3, 4, 5 } },
    .{ .name = "fg_bite", .frames = &.{1} },
    .{ .name = "fg_turn", .frames = &.{ 1, 4 } },
    .{ .name = "fg_fly", .frames = &.{ 0, 1, 2, 3 } },
    .{ .name = "fg_set", .frames = &.{ 2, 5 } },
    .{ .name = "fg_run", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
    .{ .name = "fg_sway", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7 } },
};

// the poses of the band's first line stand in one row: a body there runs through several of them
const line_frames = 15;
const hunt = 0;
const bite = 6;
const turn = 7;
const fly = 9;
const set = 13;

fn lined(comptime rows: []const [2]u8) Body {
    return comptime blk: {
        var body: Body = .of(.fangs, poses, "fg_hunt", .{ .beats = beats(&.{.{ hunt, 1 }}) });
        for (&body.strips.values) |*strip| strip.frames = line_frames;
        body.beats = beats(rows);
        break :blk body;
    };
}

fn beats(comptime rows: []const [2]u8) []const SheetStrip.Beat {
    comptime var out: [rows.len]SheetStrip.Beat = undefined;
    for (rows, 0..) |row, i| out[i] = .{ .frame = row[0], .ticks = row[1] };
    const all = out;
    return &all;
}

/// a frame of a strip is two ticks
pub const biting: Body = lined(&.{
    .{ hunt, 2 }, .{ hunt + 1, 6 }, .{ hunt + 2, 6 }, .{ bite, 30 },
});
pub const pulled: Body = lined(&.{
    .{ hunt, 2 }, .{ hunt + 1, 4 }, .{ fly, 4 }, .{ fly + 1, 4 }, .{ set, 14 },
});
pub const turning: Body = lined(&.{ .{ turn + 1, 18 }, .{ turn, 30 } });
pub const throwing: Body = lined(&.{ .{ hunt + 3, 8 }, .{ hunt + 4, 10 }, .{ hunt + 5, 18 } });
pub const leaping: Body = lined(&.{
    .{ hunt, 2 },     .{ hunt + 1, 6 }, .{ hunt + 2, 8 },  .{ fly, 4 },
    .{ fly + 1, 16 }, .{ set, 6 },      .{ hunt + 5, 28 },
});
const steps: Body.How = .{ .beats = beats(&.{
    .{ 0, 3 }, .{ 1, 3 }, .{ 2, 3 }, .{ 3, 3 }, .{ 4, 3 }, .{ 5, 3 }, .{ 6, 3 }, .{ 7, 3 },
}), .loops = 8 };
pub const running: Body = .of(.fangs, poses, "fg_run", steps);
pub const swaying: Body = .of(.fangs, poses, "fg_sway", steps);
