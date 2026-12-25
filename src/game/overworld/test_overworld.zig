//! tests: the overworld's map, sight cover, places, terrain blocks, puddles, ways through it

const std = @import("std");
const game_overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");
const terrain = @import("terrain.zig");
const bake = @import("bake.zig");
const hollows = @import("hollows.zig");
const cull = @import("engine:cull.zig");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");
const world_ground = @import("../world/ground.zig");
const Stamp = @import("../art/base/Stamp.zig");

const t = std.testing;

fn index_of(at: [2]i32) usize {
    return game_overworld.tile_index(at);
}

test "map invariants" {
    const grids = game_overworld.grids;
    try t.expect(grids.is_solid(0, 0));
    try t.expect(grids.is_solid(-1, 5));
    try t.expect(grids.is_solid(world_grid.w, 5));
    const spawn = game_overworld.built.spawn;
    try t.expect(!grids.solid.isSet(index_of(spawn)));
    for (grids.cells) |sheet_cell| {
        const ground: layout.Cell = @bitCast(sheet_cell[0]);
        const over: layout.Cell = @bitCast(sheet_cell[1]);
        try t.expect(ground.present or over.present);
    }
    const map = game_overworld.map_image();
    try t.expectEqual(draw.content_hash(map.w, map.h, map.texels), map.hash);
}

test "the water knows how far its bank is: none at land, whole px from there, no step in between" {
    const cells = &game_overworld.grids.cells;
    var whole: usize = 0;
    var far: usize = 0;
    for (0..world_grid.h - 1) |y| for (0..world_grid.w - 1) |x| {
        const i = y * world_grid.w + x;
        if (!is_open_water(cells[i])) continue;
        whole += 1;
        const bank: layout.Floor = @bitCast(cells[i][1]);
        const east = cells[i + 1];
        const south = cells[i + world_grid.w];
        const across = cells[i + world_grid.w + 1];
        if (is_open_water(east)) {
            const beside: layout.Floor = @bitCast(east[1]);
            try t.expectEqual(bank.north_east, beside.north_west);
            try t.expectEqual(bank.south_east, beside.south_west);
        }
        const at_land = !(is_open_water(east) and is_open_water(south) and is_open_water(across));
        try t.expectEqual(at_land, bank.south_east == 0);
        try t.expect(at_land or bank.south_east >= layout.tile_px);
        try t.expect(bank.south_east <= layout.bank_most);
        far += @intFromBool(bank.south_east == layout.bank_most);
    };
    try t.expect(whole > 1000 and far > 0 and far < whole);
}

test "the flood comes up to what stands in it: a rail, a cliff's side; a tree has no dry square" {
    const upper = struct {
        fn of(at: [2]usize) layout.Cell {
            return @bitCast(game_overworld.grids.cells[tile_of(at)][1]);
        }
    }.of;
    for ([_][2]usize{ .{ 545, 836 }, .{ 547, 837 }, .{ 864, 888 } }) |at| {
        try t.expectEqual(layout.Floor.land, game_overworld.grids.high[tile_of(at)]);
        try t.expect(upper(at).present and upper(at).sway);
    }
    try t.expect(!upper(.{ 546, 836 }).sway);
    const tree_in_the_flat = [2]usize{ 974, 341 };
    try t.expect(game_overworld.grids.high[tile_of(tree_in_the_flat)] != layout.Floor.land);
}

fn tile_of(at: [2]usize) usize {
    return at[1] * world_grid.w + at[0];
}

fn is_open_water(cells: [2]u32) bool {
    const ground: layout.Cell = @bitCast(cells[0]);
    const over: layout.Cell = @bitCast(cells[1]);
    return ground.shimmer and !over.present;
}

test "cover: what hides him is solid; plateaus and woods do, water and signs do not" {
    const world = &game_overworld.built;
    const grids = game_overworld.grids;
    for (grids.cover.words, grids.solid.words) |cover, solid| try t.expectEqual(0, cover & ~solid);
    for (grids.water.words, grids.cover.words) |water, cover| try t.expectEqual(0, water & cover);
    var plateau: usize = 0;
    for (world.stamps) |placed| if (std.meta.eql(placed.stamp, Stamp.plateau_1)) {
        for (0..placed.stamp.h) |j| for (0..placed.stamp.w) |i| {
            const row = @as(usize, @intCast(placed.y)) + j;
            const tile = row * world_grid.w + @as(usize, @intCast(placed.x)) + i;
            plateau += @intFromBool(grids.cover.isSet(tile));
        };
    };
    try t.expect(plateau > 0);
    for (world.interactable_pos, world.interactable_kind) |at, kind| if (kind == .sign) {
        try t.expect(grids.solid.isSet(index_of(at)) and !grids.cover.isSet(index_of(at)));
    };
}

test "places: every place somewhere, nearness grows a tile at a time" {
    const grids = game_overworld.grids;
    for (0..world_ground.places) |place| {
        var on: usize = 0;
        for (grids.near) |nearness| on += @intFromBool(nearness[place] == 0);
        try t.expect(on > 0 and on < world_grid.w * world_grid.h / 2);
        for (grids.near[1..], grids.near[0 .. grids.near.len - 1], 1..) |here, west, i| {
            if (i % world_grid.w == 0) continue;
            try t.expect(@max(here[place], west[place]) - @min(here[place], west[place]) <= 1);
        }
    }
}

test "he can walk from the start to every pickup, chest, sign and mob" {
    const gpa = t.allocator;
    const built = &game_overworld.built;
    const solid = &game_overworld.grids.solid;
    const seen = try gpa.create(world_grid.Tiles.Solid);
    defer gpa.destroy(seen);
    seen.* = solid.*;
    var open: std.ArrayList(u32) = .empty;
    defer open.deinit(gpa);
    try open.append(gpa, @intCast(index_of(built.spawn)));
    while (open.pop()) |i| {
        if (seen.isSet(i)) continue;
        seen.setValue(i, true);
        const x = i % world_grid.w;
        const y = i / world_grid.w;
        if (x > 0) try open.append(gpa, i - 1);
        if (x + 1 < world_grid.w) try open.append(gpa, i + 1);
        if (y > 0) try open.append(gpa, i - world_grid.w);
        if (y + 1 < world_grid.h) try open.append(gpa, i + world_grid.w);
        if (hollows.inside(x, y)) |end| {
            const out = hollows.threshold(hollows.other(end));
            try open.append(gpa, @intCast(out[1] * world_grid.w + out[0]));
        }
    }
    const lists = [_][]const [2]i32{ built.pickup_pos, built.heart_piece_pos, built.mob_homes };
    var missed: usize = 0;
    for (lists) |list| for (list) |at| if (!seen.isSet(index_of(at))) {
        missed += 1;
        std.debug.print("no way to {d},{d}\n", .{
            tile_grid.tile_of(at[0]), tile_grid.tile_of(at[1]),
        });
    };
    try t.expectEqual(0, missed);
}

const lowest_face = 11;

test "terrain blocks: the plateaus stand on the map, each face on one feet row" {
    var buf: [terrain.max_blocks]layout.Sprite = undefined;
    const blocks = terrain.terrain_blocks(&game_overworld.built, &buf);
    try t.expect(blocks.len > game_overworld.built.stamps.len and blocks.len < terrain.max_blocks);
    const map_w: f32 = world_grid.w * layout.tile_px;
    const map_h: f32 = world_grid.h * layout.tile_px;
    var rows: [terrain.max_blocks]f32 = undefined;
    var faces: usize = 0;
    var ramp_rows: usize = 0;
    for (blocks) |block| {
        const lift: layout.Block = @bitCast(block.cell);
        try t.expect(lift.top > 0 and lift.w > 0 and lift.h > 0);
        try t.expect(lift.top <= layout.max_lift);
        try t.expect(block.x >= 0 and block.x + @as(f32, @floatFromInt(lift.w)) <= map_w);
        const row = block.y + @as(f32, @floatFromInt(lift.h));
        try t.expect(row <= map_h);
        if (lift.top < lowest_face) {
            ramp_rows += 1;
            continue;
        }
        rows[faces] = row;
        faces += 1;
    }
    try t.expect(ramp_rows > 0);
    std.mem.sort(f32, rows[0..faces], {}, std.sort.asc(f32));
    var distinct: usize = 1;
    for (1..faces) |i| distinct += @intFromBool(rows[i] != rows[i - 1]);
    try t.expect(distinct <= 4 * game_overworld.built.stamps.len);
}

test "puddle spots lie on free road tiles and fill at different wetness" {
    const world = &game_overworld.built;
    const grids = game_overworld.grids;
    try t.expect(world.puddle_pos.len >= 5);
    var driest: f32 = 1;
    var wettest: f32 = 0;
    for (world.puddle_pos, world.puddle_fill) |pos, fill| {
        const tile = index_of(.{ @intFromFloat(pos[0]), @intFromFloat(pos[1]) });
        try t.expect(grids.surface[tile] == .path and !grids.solid.isSet(tile));
        driest = @min(driest, fill);
        wettest = @max(wettest, fill);
    }
    try t.expect(driest >= bake.first_fill);
    try t.expect(wettest < 1);
    try t.expect(wettest - driest > 0.3);
}

test "flat things run by bottom, standing ones by their foot row, puddles by y" {
    const built = game_overworld.built;
    try t.expect(built.flats.len > 0 and built.standing.len == built.standing_keys.len);
    for (built.flats) |one| try t.expect(cull.is_flat(one));
    for (built.flats[1..], built.flats[0 .. built.flats.len - 1]) |one, before| {
        try t.expect(cull.bottom(one) >= cull.bottom(before));
    }
    const keys = built.standing_keys;
    for (keys[1..], keys[0 .. keys.len - 1]) |key, before| try t.expect(key >= before);
    const points = built.puddle_pos;
    for (points[1..], points[0 .. points.len - 1]) |point, before| {
        try t.expect(point[1] >= before[1]);
    }
}
