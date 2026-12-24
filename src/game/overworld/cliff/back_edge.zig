//! where high land falls away to the north: its edge over the wood behind, and the ends' corners

const std = @import("std");
const cliff = @import("../cliff.zig");
const Source = @import("../Source.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const shader_hash = @import("engine:shader/hash.zig");

const Part = land_pack.brow.Part;

/// a side from its corner down to its own rim, or to where its neighbour is high again
pub fn end(gpa: std.mem.Allocator, land: cliff.Land, side: cliff.Side) !void {
    const parts: [4]Part = if (side.west)
        .{ .corner, .side, .side_low, .inner }
    else
        .{ .corner_east, .side_east, .side_low_east, .inner_east };
    if (!side.beside_face) for (0..side.rows) |k| {
        const is_last = side.foot and k + 1 == side.rows;
        const below = if (is_last) parts[2] else parts[1];
        const part = if (k == 0) parts[0] else below;
        const beside = .{ side.inner(), @intFromBool(k == 0) };
        try put(gpa, land, .{ side.x, side.top + k }, beside, part, false);
    };
    if (!side.foot and side.top + side.rows < world_grid.h) {
        const row = side.top + side.rows;
        try put(gpa, land, .{ side.x, row }, .{ side.inner(), 1 }, parts[3], false);
    }
}

/// the first high row of every column that no corner has
pub fn straight(gpa: std.mem.Allocator, land: cliff.Land) !void {
    for (1..world_grid.h) |y| {
        var last: usize = Part.straight.len;
        for (1..world_grid.w - 1) |x| {
            if (!is_edge(land.source, x, y)) {
                last = Part.straight.len;
                continue;
            }
            const roll = shader_hash.scramble(@intCast(x ^ y << 16));
            var drawing = roll % Part.straight.len;
            if (drawing == last) drawing = (drawing + 3) % Part.straight.len;
            last = drawing;
            const mirrored = roll >> 8 & 1 != 0;
            try put(gpa, land, .{ x, y }, .{ 0, 1 }, Part.straight[drawing], mirrored);
        }
    }
}

/// whether high land ends to the north in a tile, no corner of it
pub fn is_edge(source: *const Source, x: usize, y: usize) bool {
    if (x == 0 or x + 1 == world_grid.w) return false;
    if (!cliff.is_seen(source, x, y) or !cliff.is_seen(source, x, y - 1)) return false;
    const own = source.high[y][x];
    if (source.high[y - 1][x] >= own) return false;
    return source.high[y][x - 1] >= own and source.high[y][x + 1] >= own;
}

fn put(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    at: [2]usize,
    // where the ground beside the piece comes from, right and down
    beside: [2]usize,
    part: Part,
    mirrored: bool,
) !void {
    const high = cliff.high_ground(land.source, at[0], at[1], beside[0], beside[1]);
    try cliff.put(gpa, land, at[0], at[1], land_pack.brow_tile(.{
        .part = part,
        .high = high,
        .mirrored = mirrored,
    }));
}
