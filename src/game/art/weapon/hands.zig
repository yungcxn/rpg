//! where the hand that holds a weapon is in each frame of a blow, px from between his feet

// read off the specs of the blades that were drawn on him: a body several weapons share has the
// middle one of theirs; facing left it is the right one's mirror (art/player/pack.zig moves it
// out of a wider coat)
const SheetStrip = @import("engine:sheet/Strip.zig");

const Row = struct {
    right: []const ?[2]i8,
    down: []const ?[2]i8,
    up: []const ?[2]i8,
};

const rows = std.EnumArray(SheetStrip.Arc, ?Row).initDefault(@as(?Row, null), .{
    .swing = .{
        .right = &.{ .{ -2, -7 }, .{ 6, -7 }, .{ 4, -6 }, .{ 4, -5 } },
        .down = &.{ .{ -6, -10 }, .{ -3, -4 }, .{ 2, -5 }, .{ -2, -5 } },
        .up = &.{ .{ 6, -10 }, .{ 2, -13 }, .{ -2, -7 }, .{ 2, -7 } },
    },
    .back = .{
        .right = &.{ .{ 5, -7 }, .{ 3, -9 }, .{ 0, -10 }, .{ 3, -6 } },
        .down = &.{ .{ 3, -4 }, .{ -2, -9 }, .{ -6, -13 }, .{ -5, -6 } },
        .up = &.{ .{ -3, -6 }, .{ 2, -13 }, .{ 6, -11 }, .{ 5, -8 } },
    },
    .chop = .{
        .right = &.{ .{ -3, -11 }, .{ 5, -5 }, .{ 3, -2 }, .{ 3, -5 } },
        .down = &.{ .{ -3, -13 }, .{ -3, -4 }, .{ -3, -2 }, .{ -4, -5 } },
        .up = &.{ .{ 3, -11 }, .{ 3, -7 }, .{ 3, -4 }, .{ 4, -7 } },
    },
    .thrust = .{
        .right = &.{ .{ -1, -5 }, .{ 6, -6 }, .{ 3, -5 }, .{ 3, -5 } },
        .down = &.{ .{ -4, -9 }, .{ -1, -5 }, .{ -3, -7 }, .{ -4, -5 } },
        .up = &.{ .{ 6, -5 }, .{ 5, -12 }, .{ 4, -10 }, .{ 4, -7 } },
    },
    .sweep = .{
        .right = &.{ .{ -6, -5 }, .{ 6, -6 }, .{ 6, -6 }, .{ 4, -5 } },
        .down = &.{ .{ -6, -8 }, .{ 2, -5 }, .{ 4, -6 }, .{ -2, -5 } },
        .up = &.{ .{ 6, -5 }, .{ -1, -9 }, .{ -3, -7 }, .{ 2, -7 } },
    },
    .back_cut = .{
        .right = &.{ .{ 3, -8 }, .{ -1, -9 }, .{ -4, -10 }, .{ 1, -6 } },
        .down = &.{ .{ 3, -5 }, .{ -2, -8 }, .{ -6, -13 }, .{ -5, -6 } },
        .up = &.{ .{ -3, -6 }, .{ 2, -12 }, .{ 6, -9 }, .{ 5, -7 } },
    },
    .turn = .{
        .right = &.{ .{ 4, -5 }, .{ 7, -6 }, .{ 6, -6 }, .{ 4, -5 }, null },
        .down = &.{ .{ -6, -5 }, .{ 3, -4 }, .{ 1, -4 }, .{ -2, -5 }, null },
        .up = &.{ .{ 6, -7 }, .{ -2, -8 }, .{ -3, -7 }, .{ 2, -7 }, null },
    },
    .cleave = .{
        .right = &.{ .{ -6, -12 }, .{ 4, 1 }, .{ 4, 0 }, .{ 4, -4 } },
        .down = &.{ .{ -4, -15 }, .{ -3, 1 }, .{ -4, 0 }, .{ -4, -4 } },
        .up = &.{ .{ 5, -11 }, .{ 2, -6 }, .{ 2, -6 }, .{ 4, -6 } },
    },
    .broad_sweep = .{
        .right = &.{ .{ -9, -5 }, .{ 8, -3 }, .{ 6, -4 }, .{ 4, -5 } },
        .down = &.{ .{ -2, -8 }, .{ 1, -2 }, .{ 6, -1 }, .{ -1, -4 } },
        .up = &.{ .{ 2, -6 }, .{ -1, -8 }, .{ -6, -5 }, .{ 1, -6 } },
    },
    .reap = .{
        .right = &.{ .{ -7, -6 }, .{ 7, -4 }, .{ 5, -6 }, .{ 4, -5 } },
        .down = &.{ .{ -5, -9 }, .{ -1, -3 }, .{ 4, -3 }, .{ -2, -5 } },
        .up = &.{ .{ 5, -5 }, .{ 1, -6 }, .{ -4, -6 }, .{ 2, -7 } },
    },
    .back_reap = .{
        .right = &.{ .{ 5, -6 }, .{ 4, -3 }, .{ -7, -5 }, .{ 3, -5 } },
        .down = &.{ .{ 3, -4 }, .{ -5, -4 }, .{ -5, -8 }, .{ -5, -5 } },
        .up = &.{ .{ -3, -7 }, .{ 5, -6 }, .{ 5, -5 }, .{ 5, -7 } },
    },
    .hook = .{
        .right = &.{ .{ -3, -12 }, .{ 6, -3 }, .{ 2, -8 }, .{ 3, -5 } },
        .down = &.{ .{ -2, -13 }, .{ -3, -2 }, .{ -3, -8 }, .{ -4, -5 } },
        .up = &.{ .{ 2, -11 }, .{ 3, -10 }, .{ 3, -9 }, .{ 4, -7 } },
    },
    .rip_back = .{
        .right = &.{ .{ 5, -7 }, .{ 4, -6 }, .{ 2, -6 }, .{ 3, -6 } },
        .down = &.{ .{ 0, -6 }, .{ -4, -5 }, .{ -3, -6 }, .{ -4, -6 } },
        .up = &.{ .{ 0, -9 }, .{ 4, -8 }, .{ 3, -7 }, .{ 4, -8 } },
    },
});

const std = @import("std");

/// null: he shows none there; facing left as if he faced right
pub fn at(arc: SheetStrip.Arc, dir: SheetStrip.Dir, frame: u8) ?[2]i8 {
    const row = rows.getPtrConst(arc).* orelse return null;
    return switch (dir) {
        .right, .left => row.right[frame],
        .down => row.down[frame],
        .up => row.up[frame],
    };
}
