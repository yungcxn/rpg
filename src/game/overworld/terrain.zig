//! the raised pixels of the placed stamps as terrain blocks, and the y sort of the props

const std = @import("std");
const types = @import("types.zig");

pub const max_blocks = 1024;

pub const coarse_px = 4;

pub const coarse_step = 4;

pub fn coarse_profile(col: []u8) void {
    var i = col.len;
    while (i > 1) {
        i -= 1;
        if (col[i] > 0 and col[i - 1] > col[i] + 1) col[i - 1] = col[i] + 1;
    }
    for (col) |*c| c.* = c.* / coarse_step * coarse_step;
}

pub fn terrain_blocks(
    world: *const types.Overworld,
    out: *[max_blocks]engine_shaders_layout.Sprite,
) []engine_shaders_layout.Sprite {
    var count: usize = 0;
    for (world.stamps, 0..) |placed, index| {
        const coarse = world.coarse(index);
        const stamp = placed.stamp;
        const group: u32 = if (coarse) coarse_px else 1;
        const cols = @as(u32, stamp.w) * engine_shaders_layout.tile_px / group;
        const rows = @as(u32, stamp.h) * engine_shaders_layout.tile_px;
        std.debug.assert(rows <= max_stamp_rows);
        const stamp_x = @as(u32, stamp.tx) * engine_shaders_layout.tile_px;
        const stamp_y = @as(u32, stamp.ty) * engine_shaders_layout.tile_px;
        var run: [max_stamp_rows]u8 = undefined;
        var run_x0: u32 = 0;
        var run_w: u32 = 0;
        for (0..cols + 1) |i| {
            var col: [max_stamp_rows]u8 = @splat(0);
            if (i < cols) for (0..group) |k| {
                var one: [max_stamp_rows]u8 = @splat(0);
                const sheet_x = stamp_x + @as(u32, @intCast(i)) * group + k;
                column_heights(one[0..rows], @intCast(sheet_x), stamp_y);
                for (col[0..rows], one[0..rows]) |*c, o| c.* = @max(c.*, o);
            };
            if (coarse) coarse_profile(col[0..rows]);
            const raised = std.mem.indexOfNone(u8, col[0..rows], &.{0}) != null;
            const same_run = run_w > 0 and raised and std.mem.eql(u8, run[0..rows], col[0..rows]);
            if (same_run) {
                run_w += group;
                continue;
            }
            if (run_w > 0) {
                const x0 = placed.x * engine_shaders_layout.tile_px + @as(i32, @intCast(run_x0));
                const y0 = placed.y * engine_shaders_layout.tile_px;
                count += emit_column(out[count..], run[0..rows], x0, y0, run_w);
                if (count == out.len) return out;
            }
            run_w = 0;
            if (!raised) continue;
            run = col;
            run_x0 = @as(u32, @intCast(i)) * group;
            run_w = group;
        }
    }
    return out[0..count];
}

const max_stamp_rows = 256;

fn column_heights(heights: []u8, sx: u32, sy: u32) void {
    for (0..heights.len) |row| {
        const y: u32 = @intCast(row);
        const rise = art_base_sheet.elevation(sx, sy + y);
        if (rise == 0 or y + rise >= heights.len) continue;
        heights[y + rise] = @max(heights[y + rise], @as(u8, @intCast(rise)));
    }
    var last: ?usize = null;
    for (heights, 0..) |height, row_index| {
        if (height == 0) continue;
        if (last) |previous| if (row_index > previous + 1) {
            @memset(heights[previous + 1 .. row_index], @min(heights[previous], height));
        };
        last = row_index;
    }
}

fn emit_column(
    out: []engine_shaders_layout.Sprite,
    heights: []const u8,
    x0: i32,
    y0: i32,
    cols: u32,
) usize {
    var count: usize = 0;
    var row: usize = 0;
    while (row < heights.len and count < out.len) {
        const top = heights[row];
        var end = row + 1;
        while (end < heights.len and heights[end] == top) end += 1;
        if (top > 0) {
            const y = y0 + @as(i32, @intCast(row));
            const size = .{ @as(u12, @intCast(cols)), @as(u12, @intCast(end - row)) };
            const x: f32 = @floatFromInt(x0);
            out[count] = engine_sheet_cell.block(x, @floatFromInt(y), size[0], size[1], top);
            count += 1;
        }
        row = end;
    }
    return count;
}

const art_base_sheet = @import("../art/base/sheet.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
