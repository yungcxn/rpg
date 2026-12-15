//! a three slice row of hud cells: a left cap, the middle repeated across, a right cap

const std = @import("std");
const shaders_layout = @import("engine:shaders/layout.zig");
const cell = @import("engine:sheet/cell.zig");

const Run = @This();

/// the left cap, the middle, the right cap
cells: [3]u32,
/// the first middle this far after the start, the right cap this far before the end
left_px: f32,
right_px: f32,
/// the middles' spacing; the last one is pulled in to meet the right cap
step_px: f32,

/// the row across `width` px from `x`, the sprites it wrote
pub fn draw(run: Run, out: []shaders_layout.Sprite, x: f32, y: f32, width: f32) usize {
    out[0] = cell.hud(x, y, run.cells[0]);
    var n: usize = 1;
    const right = x + width - run.right_px;
    var tile_x = x + run.left_px;
    while (tile_x < right) : (tile_x += run.step_px) {
        out[n] = cell.hud(@min(tile_x, right - run.step_px), y, run.cells[1]);
        n += 1;
    }

    out[n] = cell.hud(right, y, run.cells[2]);
    return n + 1;
}

/// which of the three cells piece `i` of a row of `count` pieces takes
pub fn slot(i: usize, count: usize) usize {
    if (i == 0) return 0;
    if (i + 1 == count) return 2;
    return 1;
}

test "a run: caps at both ends, middles between, the last pulled in to the right cap" {
    const run: Run = .{ .cells = .{ 1, 2, 3 }, .left_px = 8, .right_px = 8, .step_px = 8 };
    var out: [8]shaders_layout.Sprite = undefined;
    const n = run.draw(&out, 0, 0, 36);
    try std.testing.expectEqual(@as(usize, 5), n);
    try std.testing.expectEqual(@as(u32, 1), out[0].cell);
    try std.testing.expectEqual(@as(f32, 20), out[3].x);
    try std.testing.expectEqual(@as(u32, 3), out[4].cell);
    try std.testing.expectEqual(@as(f32, 28), out[4].x);
    try std.testing.expectEqual(@as(usize, 0), slot(0, 3));
    try std.testing.expectEqual(@as(usize, 1), slot(1, 3));
    try std.testing.expectEqual(@as(usize, 2), slot(2, 3));
}
