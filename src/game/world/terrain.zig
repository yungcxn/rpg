//! the raised pixels of the placed stamps as terrain blocks, and the y sort of the props

const std = @import("std");
const art = @import("../art.zig");
const grid = @import("grid.zig");
const types = @import("types.zig");

const tile_px = grid.tile_px;
const World = types.World;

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

pub fn terrain_blocks(world: *const World, out: *[max_blocks]art.Sprite) []art.Sprite {
    var n: usize = 0;
    for (world.stamps, 0..) |p, index| {
        const coarse = world.coarse(index);
        const s = p.stamp;
        const group: u32 = if (coarse) coarse_px else 1;
        const cols = @as(u32, s.w) * tile_px / group;
        const rows = @as(u32, s.h) * tile_px;
        std.debug.assert(rows <= max_stamp_rows);
        var run: [max_stamp_rows]u8 = undefined;
        var run_x0: u32 = 0;
        var run_w: u32 = 0;
        for (0..cols + 1) |i| {
            var col: [max_stamp_rows]u8 = @splat(0);
            if (i < cols) for (0..group) |k| {
                var one: [max_stamp_rows]u8 = @splat(0);
                const sx = @as(u32, s.tx) * tile_px + @as(u32, @intCast(i)) * group + k;
                column_heights(one[0..rows], @intCast(sx), @as(u32, s.ty) * tile_px);
                for (col[0..rows], one[0..rows]) |*c, o| c.* = @max(c.*, o);
            };
            if (coarse) coarse_profile(col[0..rows]);
            const raised = std.mem.indexOfNone(u8, col[0..rows], &.{0}) != null;
            if (run_w > 0 and raised and std.mem.eql(u8, run[0..rows], col[0..rows])) {
                run_w += group;
                continue;
            }
            if (run_w > 0) {
                const x0 = p.x * tile_px + @as(i32, @intCast(run_x0));
                n += emit_column(out[n..], run[0..rows], x0, p.y * tile_px, run_w);
                if (n == out.len) return out;
            }
            run_w = 0;
            if (!raised) continue;
            run = col;
            run_x0 = @as(u32, @intCast(i)) * group;
            run_w = group;
        }
    }
    return out[0..n];
}

const max_stamp_rows = 256;

fn column_heights(heights: []u8, sx: u32, sy: u32) void {
    for (0..heights.len) |row| {
        const j: u32 = @intCast(row);
        const e = art.elevation(sx, sy + j);
        if (e == 0 or j + e >= heights.len) continue;
        heights[j + e] = @max(heights[j + e], @as(u8, @intCast(e)));
    }
    var last: ?usize = null;
    for (heights, 0..) |v, r| {
        if (v == 0) continue;
        if (last) |l| if (r > l + 1) @memset(heights[l + 1 .. r], @min(heights[l], v));
        last = r;
    }
}

fn emit_column(out: []art.Sprite, heights: []const u8, x0: i32, y0: i32, cols: u32) usize {
    var n: usize = 0;
    var r: usize = 0;
    while (r < heights.len and n < out.len) {
        const top = heights[r];
        var end = r + 1;
        while (end < heights.len and heights[end] == top) end += 1;
        if (top > 0) {
            const y = y0 + @as(i32, @intCast(r));
            const size = .{ @as(u12, @intCast(cols)), @as(u12, @intCast(end - r)) };
            out[n] = art.block(@floatFromInt(x0), @floatFromInt(y), size[0], size[1], top);
            n += 1;
        }
        r = end;
    }
    return n;
}

pub fn bottom(s: art.Sprite) f32 {
    const size: art.Size = @bitCast(s.size);
    return s.y + @as(f32, @floatFromInt(@as(u32, size.h) * tile_px));
}

pub fn sort_by_bottom(comptime sprites: anytype) @TypeOf(sprites) {
    var a = sprites;
    for (1..a.len) |i| {
        const v = a[i];
        var j = i;
        while (j > 0 and bottom(a[j - 1]) > bottom(v)) : (j -= 1) a[j] = a[j - 1];
        a[j] = v;
    }
    return a;
}
