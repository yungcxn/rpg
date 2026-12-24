//! fills the woods' byte a tile from the painted land, in the build

const std = @import("std");
const world_grid = @import("../../world/grid.zig");
const Source = @import("../Source.zig");
const woods = @import("../woods.zig");
const plot = @import("plot.zig");

const Kind = Source.Kind;
const Stand = plot.Stand;
const Use = plot.Use;
const w = world_grid.w;
const h = world_grid.h;

const Regions = [h][w]Kind;

/// whose wood a tile is, where a tree stands, where only its crown shows, where plants may grow
pub fn fill(gpa: std.mem.Allocator, source: *const Source, out: *woods.Grid) !void {
    const regions = try gpa.create(Regions);
    defer gpa.destroy(regions);
    try spread(gpa, source, regions);
    for (out, 0..) |*row, y| for (row, 0..) |*of, x| {
        const kind = source.kind[y][x];
        of.* = .{ .stand = stand_of(regions[y][x], x, y), .use = ground_use(source, x, y) };
        if (is_tree_wood(kind) and !on_face(source, x, y)) of.use = wood_use(source, x, y);
        if (kind == .tree) of.use = .loose;
    };
    thin_front(source, out);
    for (0..h) |y| for (0..w) |x| if (is_block_corner(source, x, y)) {
        for (out[y][x..][0..trunk_w]) |*of| of.use = .wood;
        for (out[y + 1][x..][0..trunk_w]) |*of| of.use = .wood;
        out[y + 1][x + trunk_w / 2].use = .trunk;
    };
    plant_giants(source, out);
    plant_blooms(out);
}

fn is_tree_wood(kind: Kind) bool {
    return switch (kind) {
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan => true,
        .wood_pine, .wood_shore, .wood_night => true,
        .none, .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb => false,
        .stones, .field, .petals, .floor, .bog, .bridge, .sea, .river, .pool, .fall => false,
        .giant_drowned, .giant_red, .giant_sakura => false,
        .trunk, .tree, .wall, .stairs, .hollow, .log => false,
    };
}

fn is_giant_wood(kind: Kind) bool {
    return kind == .giant_drowned or kind == .giant_red or kind == .giant_sakura;
}

// what closes a wood to the south: more of it, giants, or what he never sees
fn closes(kind: Kind) bool {
    return is_tree_wood(kind) or is_giant_wood(kind) or kind == .none;
}

// the rock under high land: `up` rows north the land is that much higher or more
fn on_face(source: *const Source, x: usize, y: usize) bool {
    const own = source.high[y][x];
    const highest_rim = 15;
    for (0..@min(y, highest_rim)) |north| {
        if (source.high[y - north - 1][x] > own + north) return true;
    }
    return false;
}

// the regions: every tile takes the wood nearest to it

fn spread(gpa: std.mem.Allocator, source: *const Source, out: *Regions) !void {
    for (out, &source.kind) |*row, *kinds| for (row, kinds) |*of, kind| {
        const is_seed = is_tree_wood(kind) and kind != .wood_night;
        of.* = if (is_seed or is_giant_wood(kind)) kind else .none;
    };
    const seeds = try gpa.create(Regions);
    defer gpa.destroy(seeds);
    seeds.* = out.*;
    try flood(gpa, out);
    // the coast and the heath are the shore pine's, but for the heather up at the great steps
    for (seeds, &source.kind, out) |*row, *kinds, *near| for (row, kinds, near) |*of, kind, by| {
        const is_open = kind == .heather or kind == .sand or kind == .flat or kind == .ebb;
        if (is_open and (by == .wood_groves or by == .wood_shore)) of.* = .wood_shore;
    };
    try flood(gpa, seeds);
    out.* = seeds.*;
    for (out, &source.kind) |*row, *kinds| for (row, kinds) |*of, kind| {
        if (kind == .wood_night) of.* = .wood_night;
        if (kind == .floor) of.* = .giant_red;
        if (kind == .petals) of.* = .giant_sakura;
    };
}

// breadth first from all seeds at once; .none is still open
fn flood(gpa: std.mem.Allocator, out: *Regions) !void {
    const flat: *[w * h]Kind = @ptrCast(out);
    const queue = try gpa.alloc(u32, w * h);
    defer gpa.free(queue);
    var last: usize = 0;
    for (flat, 0..) |kind, i| if (kind != .none) {
        queue[last] = @intCast(i);
        last += 1;
    };
    var next: usize = 0;
    while (next < last) : (next += 1) {
        const i = queue[next];
        const x = i % w;
        const beside = [_]?usize{
            if (x > 0) i - 1 else null,     if (i >= w) i - w else null,
            if (x + 1 < w) i + 1 else null, if (i + w < w * h) i + w else null,
        };
        for (beside) |maybe| if (maybe) |at| if (flat[at] == .none) {
            flat[at] = flat[i];
            queue[last] = @intCast(at);
            last += 1;
        };
    }
}

fn stand_of(region: Kind, x: usize, y: usize) Stand {
    return switch (region) {
        .wood_mixed => .mixed,
        .wood_groves => grove_at(x, y),
        .wood_river => .river,
        .wood_rowan => .rowan,
        .wood_pine => .pine,
        .wood_shore => .shore,
        .wood_night => .night,
        .giant_drowned => .drowned,
        .giant_red => .red,
        .giant_sakura => .sakura,
        // a map without a wood
        .none, .grass, .lawn, .heather, .moss, .road, .sand, .flat, .creek, .ebb => .mixed,
        .stones, .field, .petals, .floor, .bog, .bridge, .sea, .river, .pool => .mixed,
        .fall, .trunk, .tree, .wall, .stairs, .hollow, .log => .mixed,
    };
}

// groves: each tile is of the nearest of a loose net of middles, the lines between them bent

const grove_w = 13;
const grove_h = 10;
const groves = [_]Stand{
    .grove_his, .grove_his,   .grove_his,   .grove_linden,   .grove_linden,    .grove_oak,
    .grove_oak, .grove_rowan, .grove_rowan, .grove_chestnut, .grove_shorepine,
};

fn grove_at(tile_x: usize, tile_y: usize) Stand {
    const bend = 4;
    const roll = plot.hash_of(@intCast(tile_x), @intCast(tile_y + 4096));
    // a tree or two of the next grove stand in this one's rim
    const x = @as(f32, @floatFromInt(tile_x)) + bend * wave(tile_x, tile_y, 1) +
        @as(f32, @floatFromInt(roll & 3)) * 0.5;
    const y = @as(f32, @floatFromInt(tile_y)) + bend * wave(tile_x, tile_y, 2) +
        @as(f32, @floatFromInt(roll >> 2 & 3)) * 0.5;
    var nearest: f32 = std.math.inf(f32);
    var found: Stand = groves[0];
    for (0..5) |down| for (0..5) |along| {
        const net_x: u32 = @intCast(tile_x / grove_w + along);
        const net_y: u32 = @intCast(tile_y / grove_h + down);
        const hash = plot.hash_of(net_x + 512, net_y + 512);
        const middle_x = @as(f32, @floatFromInt((net_x * 256 + (hash & 0xff)) * grove_w)) / 256;
        const net_down = net_y * 256 + (hash >> 8 & 0xff);
        const middle_y = @as(f32, @floatFromInt(net_down * grove_h)) / 256;
        const dx = middle_x - 2 * grove_w - x;
        const dy = middle_y - 2 * grove_h - y;
        const far = dx * dx + dy * dy * (grove_w * grove_w) / (grove_h * grove_h);
        if (far < nearest) {
            nearest = far;
            found = groves[(hash >> 16) % groves.len];
        }
    };
    return found;
}

// -1 .. 1, smooth over some tiles
fn wave(x: usize, y: usize, salt: u32) f32 {
    const step = 6;
    const fx = @as(f32, @floatFromInt(x % step)) / step;
    const fy = @as(f32, @floatFromInt(y % step)) / step;
    const sx = fx * fx * (3 - 2 * fx);
    const sy = fy * fy * (3 - 2 * fy);
    var out: f32 = 0;
    for ([_]f32{ 1 - sy, sy }, 0..) |share_y, j| for ([_]f32{ 1 - sx, sx }, 0..) |share_x, i| {
        const hash = plot.hash_of(@intCast(x / step + i + 1024 * salt), @intCast(y / step + j));
        out += share_x * share_y * (@as(f32, @floatFromInt(hash & 0xffff)) / 32768 - 1);
    };
    return out;
}

// trees

fn wood_use(source: *const Source, x: usize, y: usize) Use {
    if (y + 1 == h) return .wood;
    const own = source.high[y][x];
    if (source.high[y + 1][x] > own) return if (is_rim_end(source, x, y)) .rim_end else .rim;
    const below = source.kind[y + 1][x];
    if (!closes(below) or on_face(source, x, y + 1)) {
        return if (is_under_high(source, x, y, 0)) .wood else .front;
    }
    if (is_under_high(source, x, y, crown_over)) return .wood;
    if (plot.roof_middle(@intCast(x), plot.roof_shift(@intCast(y))) == null) return .wood;
    return if (is_side(source, x, y)) .roof_side else .roof;
}

// beside it the line steps up, or is no more: a cut crown would lie on the high land or hang in
// the air. where it steps down the next tile's own trees cover the cut
fn is_rim_end(source: *const Source, x: usize, y: usize) bool {
    const own = source.high[y][x];
    if (x == 0 or x + 1 == w or y + rim_step >= h) return true;
    for ([_]usize{ x - 1, x + 1 }) |at| {
        if (source.high[y][at] > own or source.high[y + rim_step][at] <= own) return true;
    }
    return false;
}

const rim_step = 2;

const side_reach = 2;

fn is_side(source: *const Source, x: usize, y: usize) bool {
    for (x -| side_reach..@min(w, x + side_reach + 1)) |at| {
        if (!closes(source.kind[y][at])) return true;
    }
    return false;
}

const crown_rows = 4;
// the rows over its foot that a crown alone leaves free
const crown_over = 2;

// high land beside the tile lies in front of what stands on it, and no sprite is cut there: a
// crown one tile off just reaches it. `from`: the first row over its foot that the art takes
fn is_under_high(source: *const Source, x: usize, y: usize, from: usize) bool {
    const own = source.high[y][x];
    for ([_]usize{ x -| 1, @min(x + 1, w - 1) }) |at| for (from..crown_rows) |up| {
        if (up <= y and source.high[y - up][at] > own + up) return true;
    };
    return false;
}

// the wood's southern edge: a trunk to one, two or three tiles by hash, so every tile of it is one
// or has one beside it; a step of the edge has it on the lower tile. through every other gap a
// trunk of the next row shows
fn thin_front(source: *const Source, out: *woods.Grid) void {
    const gaps = [8]u8{ 1, 2, 2, 2, 2, 2, 3, 3 };
    var is_gap: [w]bool = @splat(false);
    var y: usize = h - 1;
    while (y > 0) {
        y -= 1;
        const was_gap = is_gap;
        is_gap = @splat(false);
        var last: usize = 0;
        var gap: usize = 0;
        for (1..w - 1) |x| {
            if (!out[y][x].is(.front)) continue;
            const below = out[y + 1][x - 1].is(.front) or out[y + 1][x + 1].is(.front);
            const is_last = !out[y][x + 1].is(.front) and x - last >= 2;
            if (below or (x - last < gap and !is_last)) {
                out[y][x].use = .wood;
                is_gap[x] = true;
                continue;
            }
            last = x;
            gap = gaps[plot.hash_of(@intCast(x), @intCast(y)) >> 29];
        }
        for (was_gap, 0..) |shows, x| {
            if (!shows or plot.hash_of(@intCast(x), @intCast(y)) >> 28 & 1 == 0) continue;
            const is_inside = out[y][x].is(.roof) or out[y][x].is(.roof_side) or
                out[y][x].is(.wood);
            if (is_inside and !is_gap[x] and !out[y][x - 1].is(.front) and
                !is_under_high(source, x, y, 0)) out[y][x].use = .front;
        }
    }
}

// giants

const trunk_w = 5;

fn is_block_corner(source: *const Source, x: usize, y: usize) bool {
    if (source.kind[y][x] != .trunk or y + 1 == h or x + trunk_w > w) return false;
    return (x == 0 or source.kind[y][x - 1] != .trunk) and source.kind[y - 1][x] != .trunk;
}

// the giants' own wood: some along its southern edge, darker ones behind them close every gap
fn plant_giants(source: *const Source, out: *woods.Grid) void {
    for (out, &source.kind) |*row, *kinds| for (row, kinds) |*of, kind| {
        if (is_giant_wood(kind)) of.use = .wood;
    };
    var y: usize = h - 1;
    while (y > 1) {
        y -= 1;
        for (root_half..w - root_half) |x| {
            if (!is_giant_wood(source.kind[y][x]) or closes(source.kind[y + 1][x])) continue;
            const apart = 6 + (plot.hash_of(@intCast(x), @intCast(y)) >> 24) % 5;
            if (!has_room(source, out, x, y, 2) or is_near(out, x, y, apart, 3)) continue;
            out[y][x].use = .giant;
        }
    }
    y = h - far_back - 1;
    while (y > 1) {
        y -= 1;
        for (root_half..w - root_half) |x| {
            if (!is_giant_wood(source.kind[y][x]) or !has_room(source, out, x, y, 1)) continue;
            // it stands back from the edge, now and then a tile more
            const back = far_back + (plot.hash_of(@intCast(x / 3), @intCast(y)) >> 30) / 2;
            if (!closes(source.kind[y + back][x])) continue;
            if (is_near(out, x, y, 4, 1) or is_near(out, x, y, 2, 3)) continue;
            out[y][x].use = .giant_far;
        }
    }
}

const far_back = 2;

const root_half = 4;

// its foot stands in the wood, its root on no way and before no other tree's trunk
fn has_room(
    source: *const Source,
    out: *const woods.Grid,
    x: usize,
    y: usize,
    half: usize,
) bool {
    for (source.kind[y][x - half .. x + half + 1]) |kind| if (!is_giant_wood(kind)) return false;
    for (y - 1..y + 1) |at| for (x - root_half..x + root_half + 1) |along| {
        const kind = source.kind[at][along];
        if (kind == .road or kind == .bridge or kind == .hollow or kind == .log) return false;
        if (out[at][along].is(.front)) return false;
    };
    return true;
}

fn is_near(out: *const woods.Grid, x: usize, y: usize, wide: usize, high: usize) bool {
    for (y..@min(h, y + high + 1)) |at| for (out[at][x -| wide..@min(w, x + wide + 1)]) |of| {
        if (of.is(.giant) or of.is(.giant_far)) return true;
    };
    return false;
}

// tall flowers: so many of 16 patches have one to three, next to each other, on ground of one kind
const bloom_share = 6;

fn plant_blooms(out: *woods.Grid) void {
    const across = plot.patch_w;
    const down = plot.patch_h;
    for (0..h / down) |patch_y| for (0..w / across) |patch_x| {
        const hash = plot.hash_of(@intCast(patch_x + 1024), @intCast(patch_y + 2048));
        if (hash >> 28 >= bloom_share) continue;
        const at = [2]usize{
            patch_x * across + 1 + (hash & 0xff) * (across - 3) / 256,
            patch_y * down + 1 + (hash >> 8 & 0xff) * (down - 3) / 256,
        };
        const beside = [3][2]usize{ .{ 0, 0 }, .{ 1, hash >> 16 & 1 }, .{ hash >> 17 & 1, 2 } };
        for (beside[0 .. 1 + (hash >> 18 & 0xff) * 3 / 256]) |off| {
            const of = &out[at[1] + off[1]][at[0] + off[0]];
            const bears = of.is(.grass) or of.is(.lawn) or of.is(.heather);
            if (bears) of.use = .bloom;
        }
    };
}

// small plants: only where the ground is one all over the tile (a tile shows the ground of its own
// corner and of the next ones east and south: lay.zig)
fn ground_use(source: *const Source, x: usize, y: usize) Use {
    if (x + 1 == w or y + 1 == h) return .bare;
    const use = bearing(source.kind[y][x]);
    if (use == .bare or on_face(source, x, y)) return .bare;
    for (source.kind[y .. y + 2]) |*row| for (row[x .. x + 2]) |kind| {
        if (bearing(kind) != use) return .bare;
    };
    return use;
}

fn bearing(kind: Kind) Use {
    return switch (kind) {
        .grass => .grass,
        .lawn => .lawn,
        .heather => .heather,
        .moss, .floor, .petals => .moss,
        .none, .road, .sand, .flat, .creek, .ebb, .stones, .field, .bog, .bridge => .bare,
        .sea, .river, .pool, .fall, .trunk, .tree, .wall, .stairs, .hollow, .log => .bare,
        .wood_mixed, .wood_groves, .wood_river, .wood_rowan, .wood_pine, .wood_shore => .bare,
        .giant_drowned, .giant_red, .giant_sakura, .wood_night => .bare,
    };
}

const testing = std.testing;

// a letter a tile: the land's kinds, `up` the height of capital ones
fn painted(rows: []const []const u8, up: u8) !struct { *Source, *woods.Grid } {
    const source = try testing.allocator.create(Source);
    errdefer testing.allocator.destroy(source);
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (rows, 0..) |row, y| for (row, 0..) |letter, x| {
        source.kind[y + 8][x + 8] = switch (std.ascii.toLower(letter)) {
            'w' => .wood_rowan,
            'g' => .giant_red,
            'r' => .road,
            't' => .trunk,
            'l' => .tree,
            'n' => .none,
            else => .grass,
        };
        if (std.ascii.isUpper(letter)) source.high[y + 8][x + 8] = up;
    };
    const grid = try testing.allocator.create(woods.Grid);
    errdefer testing.allocator.destroy(grid);
    try fill(testing.allocator, source, grid);
    return .{ source, grid };
}

fn uses(grid: *const woods.Grid, x: usize, y: usize, comptime n: usize) [n]Use {
    var out: [n]Use = undefined;
    for (&out, grid[y + 8][x + 8 ..][0..n]) |*use, of| use.* = of.use;
    return out;
}

test "a southern edge has a trunk on each tile or beside it, the wood behind crowns only" {
    const wide = "wwwwwwwwwwwwwwww";
    const source, const grid = try painted(&.{ wide, wide, "wwwwwwww" }, 0);
    defer testing.allocator.destroy(source);
    defer testing.allocator.destroy(grid);
    for ([_][3]usize{ .{ 2, 0, 8 }, .{ 1, 9, 16 } }) |edge| for (edge[1]..edge[2]) |x| {
        var trunks: usize = 0;
        for (grid[edge[0] + 8][x + 7 ..][0..3]) |of| trunks += @intFromBool(of.is(.front));
        try testing.expect(trunks > 0);
    };
    for (0..2) |y| for (0..8) |x| {
        const use = grid[y + 8][x + 8].use;
        const is_crown = use == .roof or use == .roof_side or use == .wood;
        try testing.expect(is_crown or (y == 1 and use == .front));
    };
}

test "what he never sees and giants close a wood, a single tree is one, a road grows nothing" {
    const source, const grid = try painted(&.{ "wwwwww", "nnnggg", "", "l rr", "  rr" }, 0);
    defer testing.allocator.destroy(source);
    defer testing.allocator.destroy(grid);
    for (uses(grid, 0, 0, 6)) |use| try testing.expect(use != .front);
    try testing.expectEqual(.loose, grid[11][8].use);
    try testing.expectEqual([4]Use{ .bare, .bare, .bare, .grass }, uses(grid, 1, 3, 4));
}

test "north of high land the line cuts the crowns, its ends show them whole, a face bears none" {
    const source, const grid = try painted(&.{
        "wwwwwwww", " WWWWWW ", " WWWWWW ", " wwwwww ", " wwwwww ",
    }, 2);
    defer testing.allocator.destroy(source);
    defer testing.allocator.destroy(grid);
    const line = uses(grid, 1, 0, 6);
    try testing.expectEqual([6]Use{ .rim_end, .rim, .rim, .rim, .rim, .rim_end }, line);
    // two rows of rock under the high land's southern edge, the edge itself is a wood's
    for (0..2) |y| for (uses(grid, 1, 3 + y, 6)) |use| try testing.expectEqual(.bare, use);
    try testing.expect(std.mem.indexOfScalar(Use, &uses(grid, 1, 2, 6), .front) != null);
}

test "a trunk's block is one giant, a giants' wood has some in front and darker ones behind" {
    const wide: [9][]const u8 = @splat("gggggggggggggggggggggggggggggg");
    const alone = [_][]const u8{ "", "", " ttttt", " ttttt" };
    const source, const grid = try painted(&(wide ++ alone), 0);
    defer testing.allocator.destroy(source);
    defer testing.allocator.destroy(grid);
    try testing.expectEqual([5]Use{ .wood, .wood, .trunk, .wood, .wood }, uses(grid, 1, 12, 5));
    try testing.expectEqual(plot.Stand.red, grid[20][11].stand);
    var near: usize = 0;
    var far: usize = 0;
    for (grid[8..17], 0..) |*row, y| for (row) |of| {
        if (of.is(.giant)) try testing.expectEqual(8, y);
        near += @intFromBool(of.is(.giant));
        far += @intFromBool(of.is(.giant_far));
    };
    try testing.expect(near >= 2 and far > near);
}

test "tall flowers stand on open ground only, in small patches with bare ones between" {
    const wide = "                                                ";
    const rows: [48][]const u8 = @splat(wide ++ wide);
    const source, const grid = try painted(&rows, 0);
    defer testing.allocator.destroy(source);
    defer testing.allocator.destroy(grid);
    for (source.kind[8..56]) |*row| @memset(row[40..60], .road);
    try fill(testing.allocator, source, grid);

    var blooms: usize = 0;
    var patches: usize = 0;
    for (0..56 / plot.patch_h) |patch_y| for (0..104 / plot.patch_w) |patch_x| {
        var here: usize = 0;
        for (grid[patch_y * plot.patch_h ..][0..plot.patch_h]) |*row| {
            for (row[patch_x * plot.patch_w ..][0..plot.patch_w]) |of| {
                here += @intFromBool(of.is(.bloom));
            }
        }
        try testing.expect(here <= 3);
        patches += @intFromBool(here > 0);
        blooms += here;
    };
    for (grid[8..56]) |*row| for (row[40..60]) |of| try testing.expect(!of.is(.bloom));
    try testing.expect(blooms > patches and patches > 15 and patches < 60);
}
