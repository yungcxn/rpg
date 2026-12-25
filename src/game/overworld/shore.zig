//! the water's ground, baked: how high the shore stands under the tide, how far a bank is

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const world_grid = @import("../world/grid.zig");
const baked = @import("baked.zig");
const Builder = @import("Builder.zig");

const w = world_grid.w;
const h = world_grid.h;
const land = layout.Floor.land;
// no flood climbs over this (Counters: a full moon's, and the swell on it)
pub const top = 200;

/// the open tiles the tide can close, lowest first
pub const Tidal = extern struct {
    const most = 60_000;

    /// where the tiles of each height start; the last one ends the list
    starts: [@as(usize, land) + 1]u32,
    tiles: [most]u32,

    /// those from height `low` on, lower than `high`
    pub fn between(tidal: *const Tidal, low: u8, high: u8) []const u32 {
        return tidal.tiles[tidal.starts[low]..tidal.starts[high]];
    }

    /// counted by height, then each put in its place, in the map's order
    pub fn sort(tidal: *Tidal, high: []const u8, solid: *const world_grid.Tiles.Solid) !void {
        var next: [land]u32 = @splat(0);
        for (high, 0..) |height, tile| {
            if (height < land and !solid.isSet(tile)) next[height] += 1;
        }
        var count: u32 = 0;
        for (&next, tidal.starts[0..land]) |*tiles, *start| {
            start.* = count;
            count += tiles.*;
            tiles.* = start.*;
        }
        tidal.starts[land] = count;
        if (count > most) return error.TooManyTidalTiles;
        for (high, 0..) |height, tile| {
            if (height == land or solid.isSet(tile)) continue;
            tidal.tiles[next[height]] = @intCast(tile);
            next[height] += 1;
        }
    }
};

/// the corners' heights, and the mark on every ground cell the water may lie over
pub fn lay(builder: *const Builder, grids: *baked.Grids) void {
    for (0..h) |y| for (0..w) |x| {
        const i = y * w + x;
        grids.high[i] = floor_of(builder, x, y);
        if (grids.high[i] == land) {
            grids.floor[i] = @bitCast(layout.Floor.dry);
            const upper = &grids.cells[i][1];
            if (is_present(upper.*) and stands_in_water(builder, x, y)) {
                upper.* = cell.swaying(upper.*);
            }
            continue;
        }
        const corners = [4]u8{
            corner(builder, x, y),     corner(builder, x + 1, y),
            corner(builder, x, y + 1), corner(builder, x + 1, y + 1),
        };
        grids.floor[i] = @bitCast(layout.Floor{
            .north_west = corners[0],
            .north_east = corners[1],
            .south_west = corners[2],
            .south_east = corners[3],
        });
        if (std.mem.min(u8, &corners) < top) {
            grids.cells[i][0] = cell.swaying(grids.cells[i][0]);
        }
    };
}

// a rail or a cliff's side leaves px of the low ground open in its own tile: the flood beside it
// comes over them, up to the stone
fn stands_in_water(builder: *const Builder, x: usize, y: usize) bool {
    if (!builder.solid[y][x] and !builder.raised[y][x]) return false;
    return floor_of(builder, x -| 1, y) != land or floor_of(builder, @min(x + 1, w - 1), y) != land;
}

fn floor_of(builder: *const Builder, x: usize, y: usize) u8 {
    return if (builder.raised[y][x]) land else builder.source.floor[y][x];
}

// the mean of the four tiles round a tile's north west corner: dry where open land touches it, but
// up to a wall's foot the water comes
fn corner(builder: *const Builder, x: usize, y: usize) u8 {
    var sum: u32 = 0;
    var n: u32 = 0;
    for ([_][2]usize{ .{ x, y }, .{ x -| 1, y }, .{ x, y -| 1 }, .{ x -| 1, y -| 1 } }) |at| {
        const tx = @min(at[0], w - 1);
        const ty = @min(at[1], h - 1);
        const high = floor_of(builder, tx, ty);
        if (high == land) {
            if (builder.solid[ty][tx] or builder.raised[ty][tx]) continue;
            return land;
        }
        sum += high;
        n += 1;
    }
    return if (n == 0) land else @intCast(sum / n);
}

/// how far the corners of each tile of nothing but water are from the bank, in its empty upper cell
pub fn banks(grids: *baked.Grids) void {
    for (0..h) |y| for (0..w) |x| {
        const cells = &grids.cells[y * w + x];
        if (!is_open_water(cells.*)) continue;
        cells[1] = @bitCast(layout.Floor{
            .north_west = bank(grids, x, y),
            .north_east = bank(grids, x + 1, y),
            .south_west = bank(grids, x, y + 1),
            .south_east = bank(grids, x + 1, y + 1),
        });
        std.debug.assert(!is_present(cells[1]));
    };
}

fn is_open_water(cells: [2]u32) bool {
    const ground: layout.Cell = @bitCast(cells[0]);
    return ground.present and ground.shimmer and !is_present(cells[1]);
}

fn is_present(bits: u32) bool {
    const one: layout.Cell = @bitCast(bits);
    return one.present;
}

const bank_tiles = @divExact(layout.bank_most, layout.tile_px);

// px from a tile's north west corner to the nearest tile with land on it; the map's end is no bank
fn bank(grids: *const baked.Grids, x: usize, y: usize) u8 {
    var least: f32 = layout.bank_most;
    for (y -| bank_tiles..@min(y + bank_tiles, h)) |ty| {
        for (x -| bank_tiles..@min(x + bank_tiles, w)) |tx| {
            if (is_open_water(grids.cells[ty * w + tx])) continue;
            const across: f32 = @floatFromInt(if (tx >= x) tx - x else x - tx - 1);
            const down: f32 = @floatFromInt(if (ty >= y) ty - y else y - ty - 1);
            least = @min(least, layout.tile_px * std.math.hypot(across, down));
        }
    }
    return @round(least);
}
