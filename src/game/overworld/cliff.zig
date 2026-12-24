//! the cliffs of the painted land: rock under every rim, round every side, where nobody may step

// a height is a number of tiles, the land is drawn as he sees it: in a column the h rows under the
// last high tile are the face. a side (its neighbour column lies lower) stands in the outermost
// high column. every rule: agent/workfiles/art/world/rock.txt
const std = @import("std");
const Source = @import("Source.zig");
const lay = @import("lay.zig");
const world_grid = @import("../world/grid.zig");
const land_pack = @import("../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

const dress = @import("cliff/dress.zig");
const back_edge = @import("cliff/back_edge.zig");

const Part = land_pack.rock.Part;
const Hatch = land_pack.rock.Hatch;
const Look = land_pack.rock.Look;

pub const Error = error{ RimTooNear, UnevenSide, TooNarrow } || std.mem.Allocator.Error;

/// the sides that throw the sun's shade, by the row of their foot: one list lies in the sun
pub const Rims = struct { west: []const layout.Sprite, east: []const layout.Sprite };

/// where a rim runs along a column: its first row of rock, and how many there are
const Rim = struct { x: usize, lip: usize, high: usize };

/// a column's side: rows of high land beside a lower neighbour
pub const Side = struct {
    x: usize,
    west: bool,
    top: usize,
    rows: usize,
    high: usize,
    // the neighbour's rim ends at its top: its face stands beside the first rows
    beside_face: bool,
    // its own rim runs under its last row, else the neighbour is high again there
    foot: bool,

    /// how many columns further the ground beside its edge is told by (lay.zig corner)
    pub fn inner(side: Side) usize {
        return @intFromBool(side.west);
    }
};

/// the step whose ground each tile shows, before the grounds are laid
pub fn mark(source: *const Source, shown: *lay.Shown) Error!void {
    shown.* = source.high;
    for (1..world_grid.h) |y| for (0..world_grid.w) |x| {
        if (back_edge.is_edge(source, x, y)) shown[y][x] = source.high[y - 1][x];
    };
    for (0..world_grid.w) |x| for ([_]bool{ true, false }) |west| {
        var y: usize = 0;
        while (try side_from(source, x, y, west)) |side| : (y = side.top + side.rows) {
            // the row under it is the inner corner, where the neighbour is high again
            const end = side.top + side.rows + @intFromBool(!side.foot);
            for (side.top..@min(end, world_grid.h)) |row| {
                shown[row][x] = source.high[side.top][x] - @as(u8, @intCast(side.high));
            }
        }
    };
    for (0..world_grid.w) |x| {
        var y: usize = 0;
        while (rim_from(source, x, y)) |rim| : (y = rim.lip) {
            if (is_way(source, rim)) continue;
            for (rim.lip..@min(rim.lip + rim.high, world_grid.h)) |row| shown[row][x] = lay.rock;
        }
    }
}

pub const Solid = [world_grid.h][world_grid.w]bool;

pub const Land = struct {
    source: *const Source,
    cells: *lay.Cells,
    shown: *const lay.Shown,
    solid: *Solid,
    /// what lies over a cell's own two
    thirds: *std.ArrayList(lay.Third),
};

/// lays every cliff over the grounds; the rims' blocks for the sun
pub fn build(gpa: std.mem.Allocator, land: Land) Error!Rims {
    const source = land.source;
    const walls = try gpa.create(dress.Walls);
    defer gpa.destroy(walls);
    walls.* = @splat(@splat(0));
    const turned = try gpa.create([world_grid.h][world_grid.w]bool);
    defer gpa.destroy(turned);
    turned.* = @splat(@splat(false));

    var west: std.ArrayList(layout.Sprite) = .empty;
    var east: std.ArrayList(layout.Sprite) = .empty;
    for (0..world_grid.w) |x| for ([_]bool{ true, false }) |is_west| {
        var y: usize = 0;
        while (try side_from(source, x, y, is_west)) |side| : (y = side.top + side.rows) {
            try bend(gpa, land, side);
            try back_edge.end(gpa, land, side);
            if (side.foot) turned[side.top + side.rows][x] = true;
            const block = shade_block(side) orelse continue;
            try (if (is_west) &west else &east).append(gpa, block);
        }
    };
    for (0..world_grid.w) |x| {
        var y: usize = 0;
        while (rim_from(source, x, y)) |rim| : (y = rim.lip) {
            if (rim.lip + rim.high >= world_grid.h) break;
            try check_face(source, rim);
            if (land.shown[rim.lip][rim.x] != lay.rock) continue;
            if (turned[rim.lip][x]) continue;
            try wall(gpa, land, rim);
            walls[rim.lip][x] = @intCast(rim.high);
        }
    }
    dress.hang(land, walls);
    try back_edge.straight(gpa, land);
    for ([_]*std.ArrayList(layout.Sprite){ &west, &east }) |list| {
        std.mem.sort(layout.Sprite, list.items, {}, foot_higher);
    }
    return .{ .west = try west.toOwnedSlice(gpa), .east = try east.toOwnedSlice(gpa) };
}

pub fn is_seen(source: *const Source, x: usize, y: usize) bool {
    return source.kind[y][x] != .none;
}

// a road or falling water goes over the edge there: its own pieces lie in the rock
fn is_way(source: *const Source, rim: Rim) bool {
    if (source.kind[rim.lip][rim.x] == .fall) return true;
    return switch (source.kind[rim.lip - 1][rim.x]) {
        .road, .bridge, .river, .fall => true,
        .none, .grass, .lawn, .heather, .moss, .sand, .flat, .creek, .ebb, .stones => false,
        .field, .petals, .floor, .bog, .sea, .pool, .trunk, .tree, .wall, .stairs => false,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => false,
        .giant_drowned, .giant_red, .giant_sakura, .wood_night, .hollow, .log => false,
    };
}

fn rim_from(source: *const Source, x: usize, from: usize) ?Rim {
    for (from..world_grid.h - 1) |y| {
        const high = source.high[y][x] -| source.high[y + 1][x];
        if (high == 0 or !is_seen(source, x, y) or !is_seen(source, x, y + 1)) continue;
        return .{ .x = x, .lip = y + 1, .high = high };
    }
    return null;
}

fn check_face(source: *const Source, rim: Rim) Error!void {
    const low = source.high[rim.lip][rim.x];
    for (rim.lip..rim.lip + rim.high) |y| if (source.high[y][rim.x] != low) {
        std.debug.print("a rim at {d},{d} stands in the face of the one over it\n", .{ rim.x, y });
        return error.RimTooNear;
    };
}

fn drop_beside(source: *const Source, x: usize, y: usize, west: bool) usize {
    const beside = if (west) x -% 1 else x + 1;
    if (beside >= world_grid.w or !is_seen(source, x, y) or !is_seen(source, beside, y)) return 0;
    return source.high[y][x] -| source.high[y][beside];
}

fn side_from(source: *const Source, x: usize, from: usize, west: bool) Error!?Side {
    var top = from;
    while (top < world_grid.h and drop_beside(source, x, top, west) == 0) top += 1;
    if (top == world_grid.h) return null;
    const own = source.high[top][x];
    const high = drop_beside(source, x, top, west);
    var end = top;
    while (end < world_grid.h and source.high[end][x] == own) : (end += 1) {
        const drop = drop_beside(source, x, end, west);
        if (drop == 0) break;
        if (drop != high) {
            std.debug.print("the side at {d},{d} is {d} high, then {d}\n", .{ x, end, high, drop });
            return error.UnevenSide;
        }
        if (drop_beside(source, x, end, !west) > 0) {
            std.debug.print("high land at {d},{d} is one tile wide\n", .{ x, end });
            return error.TooNarrow;
        }
    }
    const under = if (end < world_grid.h and is_seen(source, x, end)) source.high[end][x] else own;
    if (under < own and under + high != own) {
        std.debug.print("the side at {d},{d} is {d} high, the rim under it {d}\n", .{
            x, top, high, own - under,
        });
        return error.UnevenSide;
    }
    const beside = if (west) x - 1 else x + 1;
    return .{
        .x = x,
        .west = west,
        .top = top,
        .rows = end - top,
        .high = high,
        .beside_face = top > 0 and source.high[top - 1][beside] == own,
        .foot = under < own,
    };
}

/// what the shade under a cliff falls on
fn hatch_on(kind: Source.Kind) Hatch {
    return switch (kind) {
        .lawn, .field => .green,
        .grass, .petals, .moss, .floor, .tree, .trunk => .navy,
        .heather => .wine,
        .road, .stairs, .sand, .flat, .ebb, .stones, .wall => .orange,
        .none, .creek, .bog, .bridge, .sea, .river, .pool, .fall, .hollow, .log => .navy,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => .ink,
        .giant_drowned, .giant_red, .giant_sakura, .wood_night => .ink,
    };
}

/// the ground an edge of high land shows: what lies `right` and `down` of it, where the ground
/// laid beside it takes its corners from
pub fn high_ground(
    source: *const Source,
    x: usize,
    y: usize,
    right: usize,
    down: usize,
) land_pack.grounds.High {
    const beside = [2]usize{ @min(x + right, world_grid.w - 1), @min(y + down, world_grid.h - 1) };
    const same = source.high[beside[1]][beside[0]] == source.high[y][x];
    const kind = source.kind[beside[1]][beside[0]];
    // deep water gives no corner (lay.zig corner)
    return high_of(if (same and !lay.is_deep(kind)) kind else source.kind[y][x]);
}

fn high_of(kind: Source.Kind) land_pack.grounds.High {
    return switch (kind) {
        .heather => .heather,
        .lawn, .field, .road, .stairs, .sand, .flat, .ebb, .stones => .lawn,
        .grass, .moss, .petals, .floor, .bog, .bridge, .sea, .river, .pool => .grass,
        .creek, .fall, .trunk, .tree, .wall, .hollow, .log => .grass,
        .none, .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine => .shade,
        .wood_shore, .giant_drowned, .giant_red, .giant_sakura, .wood_night => .shade,
    };
}

fn wall(gpa: std.mem.Allocator, land: Land, rim: Rim) Error!void {
    const x: u32 = @intCast(rim.x);
    const under = rim.lip + rim.high;
    const hatch = hatch_on(land.source.kind[under][rim.x]);
    for (rim.lip..under) |y| {
        const below: Part = if (y + 1 == under) .foot_wave else .face;
        const part: Part = if (y == rim.lip) .lip_wave else below;
        const lift: u5 = @intCast(under - 1 - y);
        const drawn = land_pack.rock_tile(.{ .part = part, .hatch = hatch }, x, @intCast(y), lift);
        const ground_row = if (y == rim.lip) rim.lip - 1 else under;
        const ground =
            if (part == .face) drawn else lay.fill_at(land.source, rim.x, ground_row);
        land.cells[y][rim.x] = .{ ground, if (part == .face) cell.empty else drawn };
        block_step(land, rim.x, y);
    }
    const shade = land_pack.rock_tile(
        .{ .part = .shade_wave, .hatch = hatch },
        @intCast(rim.x + under - 1),
        0,
        0,
    );
    try put(gpa, land, rim.x, under, shade);
}

// the outermost high column, from its top down to the foot of its own face
fn bend(gpa: std.mem.Allocator, land: Land, side: Side) Error!void {
    const own_face = if (side.foot) side.high else 0;
    const under = side.top + side.rows + own_face;
    const hatch = hatch_on(land.source.kind[@min(under, world_grid.h - 1)][side.x]);
    const last_high = side.top + side.rows - 1;
    for (0..side.rows + own_face) |k| {
        const y = side.top + k;
        const look: Look = .{
            .part = bend_part(side, k),
            .hatch = hatch,
            .mirrored = !side.west,
            .high = high_ground(land.source, side.x, @min(y, last_high), side.inner(), 0),
        };
        // beside its neighbour's face it stands on that one's foot, below on its own
        const foot_at = if (k < side.rows) side.high else side.high + side.rows;
        const lift: u5 = @intCast(foot_at -| (k + 1));
        block_step(land, side.x, y);
        const drawn = land_pack.rock_tile(look, 0, 0, lift);
        if (k < side.rows and !side.beside_face) continue;
        if (k < side.rows) {
            try put(gpa, land, side.x, y, drawn);
            continue;
        }
        const beside = if (side.west) side.x - 1 else side.x + 1;
        const ground_row = if (land.shown[y][beside] == lay.rock) under else y;
        const ground_x = if (land.shown[y][beside] == lay.rock) side.x else beside;
        land.cells[y][side.x] = .{ lay.fill_at(land.source, ground_x, ground_row), drawn };
    }
    if (!side.foot or under >= world_grid.h) return;
    const shade: Look = .{ .part = .bend_shade, .hatch = hatch, .mirrored = !side.west };
    try put(gpa, land, side.x, under, land_pack.rock_tile(shade, 0, 0, 0));
}

// the piece in row k of a side: its rows of high land, then its own face
fn bend_part(side: Side, k: usize) Part {
    const n = side.rows;
    const h = side.high;
    if (k < n) {
        if (k < h) {
            if (k == 0) return if (n == 1) .bend_lip else .bend_lip_top;
            if (k + 1 < @min(n, h) or !side.foot) return .bend_lip_mid;
            if (n == h) return .bend_lip_end;
            return if (n < h) .bend_lip_low else .bend_lip_foot;
        }
        if (side.foot and n == h + 1) return .bend_side_one;
        if (k == h) return .bend_side_top;
        return if (side.foot and k + 1 == n) .bend_side_low else .bend_side;
    }
    if (side.beside_face) {
        if (k < h) {
            if (h == n + 1) return .bend_line_one;
            if (k == n) return .bend_line_top;
            return if (k + 1 == h) .bend_line_low else .bend_line;
        }
        if (n == 1) return .bend_foot;
    }
    if (k + 1 == n + h) return .bend_foot_low;
    if (side.beside_face and k == h and n < h) return .bend_foot_top;
    if (side.beside_face and k == h and n == h) return .bend_foot_top_lip;
    return if (k == n) .bend_foot_lip else .bend_foot_mid;
}

pub fn put(gpa: std.mem.Allocator, land: Land, x: usize, y: usize, drawn: u32) !void {
    const cells = &land.cells[y][x];
    if (cells[1] == cell.empty) {
        cells[1] = drawn;
        return;
    }
    try land.thirds.append(gpa, .{ .at = .{ @intCast(x), @intCast(y) }, .cell = drawn });
}

fn block_step(land: Land, x: usize, y: usize) void {
    const kind = land.source.kind[y][x];
    if (kind != .road and kind != .bridge) land.solid[y][x] = true;
}

// a px wide on the side's outer edge, over the ground its rows stand on, as high as they are; in a
// hollow the last of that ground lies behind the high land south of it, no shade may fall there
fn shade_block(side: Side) ?layout.Sprite {
    const px = layout.tile_px;
    const hidden = if (side.foot) 0 else side.high;
    if (side.rows <= hidden) return null;
    const high = side.high * px;
    const left = if (side.west) side.x * px else (side.x + 1) * px - 1;
    const top = side.top * px + high;
    const rows: u12 = @intCast((side.rows - hidden) * px);
    return cell.block(@floatFromInt(left), @floatFromInt(top), 1, rows, @intCast(high));
}

fn foot_higher(_: void, a: layout.Sprite, b: layout.Sprite) bool {
    return block_foot(a) < block_foot(b);
}

fn block_foot(block: layout.Sprite) f32 {
    const size: layout.Block = @bitCast(block.cell);
    return block.y + @as(f32, @floatFromInt(size.h));
}

const testing = std.testing;

// a hill `rows` high and `cols` wide with its north west tile at 10, 10
fn hill(source: *Source, cols: usize, rows: usize, high: u8) void {
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (source.high[10..][0..rows]) |*row| @memset(row[10..][0..cols], high);
}

const Laid = struct {
    source: Source,
    cells: lay.Cells,
    shown: lay.Shown,
    solid: Solid,

    fn build_all(laid: *Laid, arena: std.mem.Allocator) !Rims {
        laid.solid = @splat(@splat(false));
        try mark(&laid.source, &laid.shown);
        var thirds = try lay.grounds(arena, &laid.source, &laid.shown, &laid.cells);
        return build(arena, .{
            .source = &laid.source,
            .cells = &laid.cells,
            .shown = &laid.shown,
            .solid = &laid.solid,
            .thirds = &thirds,
        });
    }
};

test "a hill: rock under its south rim only, solid round its face and sides, shade blocks" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const laid = try arena.allocator().create(Laid);
    hill(&laid.source, 8, 6, 4);
    const rims = try laid.build_all(arena.allocator());

    const under = 10 + 6;
    for (10..18) |x| for (under..under + 4) |y| try testing.expect(laid.solid[y][x]);
    for (10..under) |y| {
        try testing.expect(laid.solid[y][10] and laid.solid[y][17]);
        try testing.expect(!laid.solid[y][12]);
        try testing.expect(!laid.solid[y][9] and !laid.solid[y][18]);
    }
    try testing.expect(!laid.solid[under + 4][12]);
    // the lip stands as many tiles over the foot as the face has rows under it
    for (0..4) |k| {
        const over: layout.Cell = @bitCast(laid.cells[under + k][13][0]);
        const top: layout.Cell = @bitCast(laid.cells[under + k][13][1]);
        const lift = if (over.ticks > 0) over.ticks else top.ticks;
        try testing.expectEqual(3 - k, lift);
    }
    try testing.expectEqual(1, rims.west.len);
    try testing.expectEqual(1, rims.east.len);
    const west: layout.Block = @bitCast(rims.west[0].cell);
    try testing.expectEqual(4 * layout.tile_px, west.top);
    try testing.expectEqual(@as(f32, (under + 4) * layout.tile_px), block_foot(rims.west[0]));
}

test "a hollow's sides throw no shade on the high land south of it" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const laid = try arena.allocator().create(Laid);
    const high = 2;
    for ([_]struct { rows: usize, blocks: usize }{
        .{ .rows = high + 5, .blocks = 1 },
        .{ .rows = high, .blocks = 0 },
    }) |hollow| {
        hill(&laid.source, 20, 20, high);
        for (laid.source.high[14..][0..hollow.rows]) |*row| @memset(row[16..22], 0);
        const rims = try laid.build_all(arena.allocator());
        // the hill's own two sides, then the hollow's
        try testing.expectEqual(1 + hollow.blocks, rims.west.len);
        try testing.expectEqual(1 + hollow.blocks, rims.east.len);
        const south_rim: f32 = @floatFromInt((14 + hollow.rows) * layout.tile_px);
        if (hollow.blocks > 0) try testing.expectEqual(south_rim, block_foot(rims.west[0]));
    }
}

test "the low ground runs on under a hill's edge, its pieces bring the high ground" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const laid = try arena.allocator().create(Laid);
    hill(&laid.source, 8, 6, 2);
    for (laid.source.high, &laid.source.kind) |high, *kinds| for (high, kinds) |step, *kind| {
        kind.* = if (step == 0) .sand else .heather;
    };
    _ = try laid.build_all(arena.allocator());

    for ([_][2]usize{ .{ 10, 10 }, .{ 13, 10 }, .{ 17, 10 }, .{ 10, 13 }, .{ 17, 13 } }) |at| {
        const cells = laid.cells[at[1]][at[0]];
        const x: u32 = @intCast(at[0]);
        const y: u32 = @intCast(at[1]);
        try testing.expectEqual(land_pack.ground(.beach, x, y, 15), cells[0]);
        try testing.expect(cells[1] != cell.empty);
    }
    try testing.expectEqual(land_pack.ground(.heather, 13, 13, 15), laid.cells[13][13][0]);
    const side = land_pack.brow_tile(.{ .part = .side, .high = .heather });
    try testing.expectEqual(side, laid.cells[13][10][1]);
    // each ground has its own piece
    for ([_]land_pack.grounds.High{ .lawn, .grass, .shade }) |high| {
        try testing.expect(side != land_pack.brow_tile(.{ .part = .side, .high = high }));
    }
}

test "outlines nothing can lay stop the build: a rim in a face, a side no piece fits" {
    var arena: std.heap.ArenaAllocator = .init(testing.allocator);
    defer arena.deinit();
    const laid = try arena.allocator().create(Laid);
    hill(&laid.source, 8, 6, 4);
    @memset(laid.source.high[18][13..15], 4);
    try testing.expectError(error.RimTooNear, laid.build_all(arena.allocator()));
    hill(&laid.source, 8, 6, 4);
    laid.source.high[12][18] = 2;
    try testing.expectError(error.UnevenSide, laid.build_all(arena.allocator()));
    // its south lies lower than its west
    hill(&laid.source, 8, 6, 4);
    for (laid.source.high[10..16]) |*row| @memset(row[0..10], 2);
    try testing.expectError(error.UnevenSide, laid.build_all(arena.allocator()));
    hill(&laid.source, 1, 6, 4);
    try testing.expectError(error.TooNarrow, laid.build_all(arena.allocator()));
}

test "a bend takes rock.txt's pieces for each drop" {
    const cases = .{
        .{ 1, 2, &.{ .bend_lip, .bend_line_one, .bend_foot } },
        .{ 1, 4, &.{ .bend_lip, .bend_line_top, .bend_line, .bend_line_low, .bend_foot } },
        .{ 2, 2, &.{ .bend_lip_top, .bend_lip_end, .bend_foot_top_lip, .bend_foot_low } },
        .{ 2, 4, &.{
            .bend_lip_top,  .bend_lip_low,  .bend_line_top,
            .bend_line_low, .bend_foot_top, .bend_foot_low,
        } },
        .{ 3, 4, &.{
            .bend_lip_top,  .bend_lip_mid,  .bend_lip_low,  .bend_line_one,
            .bend_foot_top, .bend_foot_mid, .bend_foot_low,
        } },
        .{ 3, 2, &.{
            .bend_lip_top, .bend_lip_foot, .bend_side_one, .bend_foot_lip, .bend_foot_low,
        } },
        .{ 5, 2, &.{
            .bend_lip_top,  .bend_lip_foot, .bend_side_top, .bend_side,
            .bend_side_low, .bend_foot_lip, .bend_foot_low,
        } },
    };
    inline for (cases) |case| {
        const side: Side = .{
            .x = 5,
            .west = true,
            .top = 5,
            .rows = case[0],
            .high = case[1],
            .beside_face = true,
            .foot = true,
        };
        const parts: []const Part = case[2];
        try testing.expectEqual(side.rows + side.high, parts.len);
        for (parts, 0..) |part, k| try testing.expectEqual(part, bend_part(side, k));
    }
}
