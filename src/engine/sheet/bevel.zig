//! the silhouette bevel of one tile: normal and height per px, the code of bake and live bodies

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const normals = @import("engine:shader/normals.zig");

const tile = layout.tile_px;
/// px a tile's rim rises over, then it lies flat
const rise = 3;

/// the low byte of each px's layout.Material
pub const Low = [tile][tile]u8;

// by the slope across and down (each -rise..rise) and the height
const slopes = 2 * rise + 1;
const table: [rise + 1][slopes][slopes]u8 = blk: {
    @setEvalBranchQuota(100_000);
    var out: [rise + 1][slopes][slopes]u8 = @splat(@splat(@splat(0)));
    for (1..rise + 1) |height| for (0..slopes) |down| for (0..slopes) |across| {
        const dx = rise - @as(f32, @floatFromInt(across));
        const dy = rise - @as(f32, @floatFromInt(down));
        const normal = if (height == rise) normals.flat else normals.index(dx, dy, height == 1);
        out[height][down][across] = @intCast(layout.put(layout.Material, "normal", normal) |
            layout.put(layout.Material, "height", @intCast(height)));
    };
    break :blk out;
};

/// of a tile's inked px, bit x of row y: height is the distance to the nearest clear px of the
/// tile, the normal points down that slope; a full tile is flat ground
pub fn of(ink: @Vector(tile, u16)) Low {
    var out: Low = @splat(@splat(0));
    if (@reduce(.And, ink) == std.math.maxInt(u16)) return out;
    const second = eroded(ink);
    const third = eroded(second);
    var heights: [tile][tile]u8 = undefined;
    for (&heights, @as([tile]u16, ink), @as([tile]u16, second), @as([tile]u16, third)) |
        *row,
        a,
        b,
        c,
    | {
        row.* = spread(a) + spread(b) + spread(c);
    }
    for (&out, &heights, 0..) |*row, *here, y| {
        const above = &heights[y -| 1];
        const below = &heights[@min(y + 1, tile - 1)];
        for (row, here, 0..) |*px, height, x| {
            if (height == 0) continue;
            const across = rise + here[@min(x + 1, tile - 1)] - here[x -| 1];
            const down = rise + below[x] - above[x];
            px.* = table[height][down][across];
        }
    }
    return out;
}

fn spread(row: u16) @Vector(tile, u8) {
    const bits: @Vector(tile, bool) = @bitCast(row);
    return @intFromBool(bits);
}

// the px whose eight neighbours are inked too; past the tile counts as inked
fn eroded(ink: @Vector(tile, u16)) @Vector(tile, u16) {
    const one: @Vector(tile, u4) = @splat(1);
    const left_rim: @Vector(tile, u16) = @splat(1);
    const right_rim: @Vector(tile, u16) = @splat(1 << (tile - 1));
    const rows = ink & (ink << one | left_rim) & (ink >> one | right_rim);
    const full: u16 = std.math.maxInt(u16);
    return rows & std.simd.shiftElementsRight(rows, 1, full) &
        std.simd.shiftElementsLeft(rows, 1, full);
}

test "a square in the middle: steep at its rim, gentle inside it, flat on top; a full tile is 0" {
    const t = std.testing;
    try t.expectEqual(@as(Low, @splat(@splat(0))), of(@splat(std.math.maxInt(u16))));
    var rows: [tile]u16 = @splat(0);
    for (rows[4..12]) |*row| row.* = 0x0ff0;
    const low = of(rows);
    try t.expectEqual(1, layout.get(layout.Material, "height", low[8][4]));
    try t.expectEqual(normals.index(-1, 0, true), layout.get(layout.Material, "normal", low[8][4]));
    try t.expectEqual(2, layout.get(layout.Material, "height", low[8][5]));
    try t.expectEqual(3, layout.get(layout.Material, "height", low[8][8]));
    try t.expectEqual(normals.flat, layout.get(layout.Material, "normal", low[8][8]));
    try t.expectEqual(0, low[1][1]);
}
