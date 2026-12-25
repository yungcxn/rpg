//! the grounds of the painted land as map cells: each region's fill, its soft edge over the next

const std = @import("std");
const Source = @import("Source.zig");
const drift = @import("drift.zig");
const world_grid = @import("../world/grid.zig");
const land_pack = @import("../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

const Ground = land_pack.grounds.Ground;

/// from the lowest up: where two meet, the later one's edge lies over the other. water last: its
/// line is drawn in its own edge
const order = [_]Ground{
    .flat, .beach, .shade, .moss, .grass, .heather, .lawn, .heaps, .heaps_deep, .road, .pool,
};

const rank_of: std.EnumArray(Ground, u8) = blk: {
    var ranks: std.EnumArray(Ground, u8) = .initFill(0);
    for (order, 0..) |ground, i| ranks.set(ground, i);
    break :blk ranks;
};

/// what lies under a kind; null: what lies beside it
fn ground_of(kind: Source.Kind) ?Ground {
    return switch (kind) {
        .grass, .petals => .grass,
        .lawn, .field => .lawn,
        .heather => .heather,
        .moss, .floor => .moss,
        .road, .stairs => .road,
        .sand => .beach,
        .flat, .ebb, .stones => .flat,
        .creek, .bog, .bridge, .sea, .river, .pool, .fall => .pool,
        .none,
        .wood_mixed,
        .wood_groves,
        .wood_river,
        .wood_rowan,
        .wood_pine,
        .wood_shore,
        .giant_drowned,
        .giant_red,
        .giant_sakura,
        .wood_night,
        => .shade,
        .trunk, .tree, .wall, .hollow, .log => null,
    };
}

/// how far what lies beside a kind without a ground of its own is looked for, tiles
const beside_reach = 12;

pub fn ground_at(source: *const Source, x: usize, y: usize) Ground {
    // the sea over the shore is the tide's (engine shader/water.zig), its bed is the flat
    if (is_tidal_sea(source, x, y)) return .flat;
    if (source.kind[y][x] == .petals) return drift.at(source, x, y);
    if (ground_of(source.kind[y][x])) |ground| return ground;
    for (1..beside_reach) |far| {
        const beside = [_][2]usize{
            .{ x -| far, y },                        .{ @min(x + far, world_grid.w - 1), y },
            .{ x, @min(y + far, world_grid.h - 1) }, .{ x, y -| far },
        };
        for (beside) |at| if (ground_of(source.kind[at[1]][at[0]])) |ground| {
            if (source.kind[at[1]][at[0]] == .petals) return drift.at(source, x, y);
            if (ground != .shade and ground != .road) return ground;
        };
    }
    return .grass;
}

fn is_tidal_sea(source: *const Source, x: usize, y: usize) bool {
    return source.kind[y][x] == .sea and source.floor[y][x] != layout.Floor.land;
}

pub const Cells = [world_grid.h][world_grid.w][2]u32;

/// a ground's tile over the two its map cell holds, where three meet
pub const Third = struct { at: [2]u16, cell: u32 };

const Tiles = [world_grid.h][world_grid.w]Tile;
// a ground's edge never crosses a step: tiles of one level only round it
const Tile = struct { rank: u8, deep: bool, level: u8 };

/// the step whose ground a tile shows: its own; the low land's under an edge of high land, whose
/// pieces bring the high ground along (cliff.zig); `rock` under a cliff's face: none
pub const Shown = [world_grid.h][world_grid.w]u8;
pub const rock = 255;

pub fn grounds(
    gpa: std.mem.Allocator,
    source: *const Source,
    shown: *const Shown,
    out: *Cells,
) !std.ArrayList(Third) {
    const tiles = try gpa.create(Tiles);
    defer gpa.destroy(tiles);
    for (tiles, 0..) |*row, y| for (row, 0..) |*tile, x| {
        tile.* = .{
            .rank = rank_of.get(ground_at(source, x, y)),
            .deep = is_deep(source.kind[y][x]) and !is_tidal_sea(source, x, y),
            .level = if (shown[y][x] == rock) rock else source.high[y][x],
        };
    };
    var thirds: std.ArrayList(Third) = .empty;
    for (out, 0..) |*row, y| for (row, 0..) |*cells, x| {
        const level = shown[y][x];
        if (level == rock) {
            cells.* = @splat(cell.empty);
            continue;
        }
        const ranks = corners(tiles, x, y, level);
        const at = [2]u32{ @intCast(x), @intCast(y) };
        var rank = std.mem.min(u8, &ranks);
        cells.* = .{ ground_cell(order[rank], at, 15), cell.empty };
        while (above(ranks, rank)) |next| : (rank = next) {
            const drawn = ground_cell(order[next], at, held_from(ranks, next));
            if (cells[1] == cell.empty) {
                cells[1] = drawn;
            } else try thirds.append(gpa, .{ .at = .{ @intCast(x), @intCast(y) }, .cell = drawn });
        }
    };
    return thirds;
}

/// the whole ground of a tile, no edge
pub fn fill_at(source: *const Source, x: usize, y: usize) u32 {
    return ground_cell(ground_at(source, x, y), .{ @intCast(x), @intCast(y) }, 15);
}

fn above(ranks: [4]u8, rank: u8) ?u8 {
    var next: ?u8 = null;
    for (ranks) |one| if (one > rank and (next == null or one < next.?)) {
        next = one;
    };
    return next;
}

// the corners a ground lies at, the ones over it too: its edge never shows under theirs
fn held_from(ranks: [4]u8, rank: u8) u4 {
    var held: u4 = 0;
    for (ranks, 0..) |one, i| {
        if (one >= rank) held |= @as(u4, 1) << @intCast(i);
    }
    return held;
}

fn ground_cell(ground: Ground, at: [2]u32, held: u4) u32 {
    const drawn = land_pack.ground(ground, at[0], at[1], held);
    return if (ground == .pool) cell.shimmering(drawn) else drawn;
}

/// water he cannot walk in; the shallow kinds take their edge like any ground
pub fn is_deep(kind: Source.Kind) bool {
    return switch (kind) {
        .sea, .river, .pool, .fall => true,
        .none, .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb, .stones => false,
        .field, .petals, .floor, .bog, .bridge, .trunk, .tree, .wall, .stairs, .hollow => false,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => false,
        .giant_drowned, .giant_red, .giant_sakura, .wood_night, .log => false,
    };
}

// a corner no tile of that level touches goes on like the one beside it, else the one over or
// under it: there the high land covers it
fn corners(tiles: *const Tiles, x: usize, y: usize, level: u8) [4]u8 {
    const found = [4]?u8{
        corner(tiles, x, y, level),     corner(tiles, x + 1, y, level),
        corner(tiles, x, y + 1, level), corner(tiles, x + 1, y + 1, level),
    };
    var ranks: [4]u8 = undefined;
    for (&ranks, 0..) |*rank, i| {
        rank.* = found[i] orelse found[i ^ 1] orelse found[i ^ 2] orelse found[i ^ 3] orelse
            tiles[y][x].rank;
    }
    return ranks;
}

// the ground at a tile's north west corner: deep water only where all tiles round it are, so its
// line runs inside the water's tiles, on every side as far from where he stops; else the tile's
// own, or the first dry one round it. null: no tile of that level
fn corner(tiles: *const Tiles, x: usize, y: usize, level: u8) ?u8 {
    const x1 = @min(x, world_grid.w - 1);
    const y1 = @min(y, world_grid.h - 1);
    const round = [4]Tile{
        tiles[y1][x1], tiles[y -| 1][x1], tiles[y1][x -| 1], tiles[y -| 1][x -| 1],
    };
    var deep: ?u8 = null;
    for (round) |tile| {
        if (tile.level != level) continue;
        if (!tile.deep) return tile.rank;
        deep = deep orelse tile.rank;
    }
    return deep;
}

const testing = std.testing;

fn small(comptime rows: []const []const u8) !*Source {
    const source = try testing.allocator.create(Source);
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (rows, 0..) |row, y| for (row, 0..) |letter, x| {
        source.kind[y + 1][x + 1] = switch (letter) {
            's' => .sea,
            'c' => .creek,
            'r' => .road,
            'l' => .lawn,
            'b' => .sand,
            else => .grass,
        };
    };
    return source;
}

fn laid(comptime rows: []const []const u8) !struct { *Cells, []const Third } {
    const source = try small(rows);
    defer testing.allocator.destroy(source);
    const cells = try testing.allocator.create(Cells);
    var thirds = try grounds(testing.allocator, source, &source.high, cells);
    return .{ cells, try thirds.toOwnedSlice(testing.allocator) };
}

test "deep water's edge lies in its own tiles on every side, a creek one tile wide holds" {
    const cells, const thirds = try laid(&.{ "gggggg", "gsssgg", "gsssgg", "gsssgg", "gggggc" });
    defer testing.allocator.destroy(cells);
    try testing.expectEqual(0, thirds.len);
    // round the sea's three by three tiles only its own hold water
    const middle = cells[3][3];
    try testing.expectEqual(ground_cell(.pool, .{ 3, 3 }, 15), middle[0]);
    try testing.expectEqual(cell.empty, middle[1]);
    for ([_][2]u8{ .{ 1, 3 }, .{ 5, 3 }, .{ 3, 1 }, .{ 3, 5 } }) |at| {
        try testing.expectEqual(ground_cell(.grass, .{ at[0], at[1] }, 15), cells[at[1]][at[0]][0]);
    }
    try testing.expectEqual(ground_cell(.pool, .{ 2, 3 }, 2 | 8), cells[3][2][1]);
    try testing.expectEqual(ground_cell(.pool, .{ 6, 5 }, 1), cells[5][6][1]);
}

test "where three grounds meet the third is handed out, a road keeps its width" {
    const cells, const thirds = try laid(&.{ "bblll", "bblll", "bbrrr", "gggggg" });
    defer testing.allocator.destroy(cells);
    defer testing.allocator.free(thirds);
    try testing.expect(thirds.len > 0);
    for (thirds) |third| try testing.expect(cells[third.at[1]][third.at[0]][1] != cell.empty);
}
