//! baked ground shadows: navy blobs at a sprite cell's feet the renderer's shadows replace

const std = @import("std");
const palette = @import("palette");
const Grid = @import("Grid.zig");
const flood = @import("flood.zig");

const navy = @backingInt(palette.Color.navy);

// a blob counts when it reaches this close to the cell's bottom row
const ground_rows = 5;

/// marks the ground shadow px of every cell_w x cell_h cell in `mask`, returns their count
pub fn ground(
    gpa: std.mem.Allocator,
    grid: Grid,
    cell_w: usize,
    cell_h: usize,
    mask: []bool,
) !usize {
    @memset(mask, false);
    const seen = try gpa.alloc(bool, grid.px.len);
    defer gpa.free(seen);
    @memset(seen, false);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    var n: usize = 0;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const start = y * grid.w + x;
        const cell: Cell = .{
            .grid = grid,
            .seen = seen,
            .x0 = x / cell_w * cell_w,
            .y0 = y / cell_h * cell_h,
            .w = cell_w,
            .h = cell_h,
        };
        if (!cell.joins(start)) continue;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        _ = try flood.spread(gpa, &queue, grid.w, grid.h, .eight, cell);
        var touches_clear = false;
        var lowest: usize = 0;
        for (queue.items) |at| {
            lowest = @max(lowest, at / grid.w - cell.y0);
            touches_clear = touches_clear or cell.by_clear(at);
        }
        if (!touches_clear or lowest + ground_rows < cell_h) continue;
        for (queue.items) |at| mask[at] = true;
        n += queue.items.len;
    };
    return n;
}

// a navy px of one sprite cell not yet in a shadow
const Cell = struct {
    grid: Grid,
    seen: []bool,
    x0: usize,
    y0: usize,
    w: usize,
    h: usize,

    fn holds(cell: Cell, x: usize, y: usize) bool {
        return x >= cell.x0 and y >= cell.y0 and x < cell.x0 + cell.w and y < cell.y0 + cell.h;
    }

    pub fn joins(cell: Cell, at: usize) bool {
        const x = at % cell.grid.w;
        const y = at / cell.grid.w;
        if (!cell.holds(x, y) or cell.seen[at] or cell.grid.px[at] != navy) return false;
        cell.seen[at] = true;
        return true;
    }

    // a clear px beside it (4 way) inside the cell
    fn by_clear(cell: Cell, at: usize) bool {
        const x = at % cell.grid.w;
        const y = at / cell.grid.w;
        const sides = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        for (sides) |side| {
            const nx = @as(isize, @intCast(x)) + side[0];
            const ny = @as(isize, @intCast(y)) + side[1];
            if (nx < 0 or ny < 0) continue;
            const ux: usize = @intCast(nx);
            const uy: usize = @intCast(ny);
            if (!cell.holds(ux, uy)) continue;
            if (cell.grid.px[uy * cell.grid.w + ux] == 0) return true;
        }
        return false;
    }
};

test "ground shadows: navy touching clear at the bottom goes, enclosed navy stays" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const grid = try Grid.parse(gpa,
        \\..kk..
        \\.kuuk.
        \\.kunk.
        \\.kuuk.
        \\.kuuk.
        \\.kuuk.
        \\nkkkkn
        \\.nnnn.
    , &line);
    defer gpa.free(grid.px);
    var mask: [6 * 8]bool = undefined;
    try std.testing.expectEqual(@as(usize, 6), try ground(gpa, grid, 6, 8, &mask));
    try std.testing.expect(!mask[2 * 6 + 3]);
    try std.testing.expect(mask[7 * 6 + 1] and mask[6 * 6]);
}
