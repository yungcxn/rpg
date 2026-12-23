//! the loose wheel's heavy, a scene a level: where the stick points and when he lets go

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_drag = @import("wheel_drag.zig");
const drag_show = @import("drag_show.zig");

pub fn heavy(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            try drag_show.play(scenes[level], cast, out);
        }
    }.draw;
}

pub fn spent(cast: kit.Cast, out: []Canvas) !void {
    try drag_show.play(out_of_breath, cast, out);
}

const scenes = [3]wheel_drag.Scene{
    .{
        .level = 0,
        .start = .{ 24, -2 },
        .sticks = &.{
            .{ .at = 0 },
            .{ .at = 7, .go = .{ 1.6, 0 } },
            .{ .at = 26 },
            .{ .at = 37, .go = .{ 2.8, 0 } },
            .{ .at = 52, .go = .{ 0.6, -2 } },
            .{ .at = 63, .go = .{ -2.7, 0 } },
            .{ .at = 76, .go = .{ 0, 2 } },
            .{ .at = 90 },
        },
        .holds = &.{
            .{ .press = 3, .free = 19 },
            .{ .press = 35, .free = 88, .out = 26, .flies = 9, .saws = 3, .home = 9 },
        },
        .foes = &.{ .{ .x = 62, .y = -2 }, .{ .x = 146, .y = -2 } },
    },
    .{
        .level = 1,
        .start = .{ 22, 2 },
        .sticks = &.{
            .{ .at = 0 },
            .{ .at = 7, .go = .{ 1.9, 0 } },
            .{ .at = 21, .go = .{ 1.7, -1.6 } },
            .{ .at = 34, .go = .{ 1.6, -0.2 } },
            .{ .at = 42, .go = .{ -2.4, 0 } },
            .{ .at = 62, .go = .{ -0.2, 1.9 } },
            .{ .at = 77, .go = .{ 1.6, 0 } },
        },
        .holds = &.{
            .{ .press = 3, .free = 80, .out = 88, .flies = 12, .saws = 10, .home = 10 },
        },
        .foes = &.{ .{ .x = 62, .y = 2 }, .{ .x = 98, .y = -19 }, .{ .x = 150, .y = 2 } },
    },
    .{
        .level = 2,
        .start = .{ 20, -4 },
        .sticks = &.{
            .{ .at = 0 },
            .{ .at = 7, .go = .{ 2, 0 } },
            .{ .at = 18, .go = .{ 1.6, -1.8 } },
            .{ .at = 30, .go = .{ 1.5, 2 } },
            .{ .at = 42, .go = .{ -2.7, 0.2 } },
            .{ .at = 66, .go = .{ 0, 0.3 } },
        },
        .holds = &.{.{
            .press = 3,
            .free = 70,
            .out = 112,
            .flies = 13,
            .saws = 4,
            .home = 18,
            .rail = true,
        }},
        .foes = &.{
            .{ .x = 54, .y = -4, .dies = true },
            .{ .x = 88, .y = -21, .dies = true },
            .{ .x = 104, .y = 2, .dies = true },
            .{ .x = 154, .y = -3, .dies = true },
        },
    },
};

const out_of_breath: wheel_drag.Scene = .{
    .level = 1,
    .start = .{ 40, -4 },
    .sticks = &.{
        .{ .at = 0 },
        .{ .at = 7, .go = .{ 1.8, 0 } },
        .{ .at = 26, .go = .{ 0, -1.4 } },
        .{ .at = 40, .go = .{ -1.6, 0 } },
        .{ .at = 58, .go = .{ 0.9, 1 } },
        .{ .at = 70, .go = .{ 0.7, 0 } },
        .{ .at = 78 },
    },
    .holds = &.{.{ .press = 3, .free = 131 }},
    .foes = &.{.{ .x = 84, .y = -4, .claws = 104 }},
    .breath = 80,
};
