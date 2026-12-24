//! tests: the overworld's map, sight cover, places, terrain blocks and puddles

const std = @import("std");
const game_overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");
const terrain = @import("terrain.zig");
const bake = @import("bake.zig");

const cull = @import("engine:cull.zig");
const draw = @import("engine:draw.zig");

const layout = @import("engine:shader/layout.zig");

const cell = @import("engine:sheet/cell.zig");

const art_ground = @import("../art/ground.zig");
const world_ground = @import("../world/ground.zig");
const Stamp = @import("../art/base/Stamp.zig");

test "map invariants" {
    const t = std.testing;
    const grids = game_overworld.grids;
    try t.expect(grids.is_solid(0, 0));
    try t.expect(grids.is_solid(-1, 5));
    try t.expect(grids.is_solid(world_grid.w, 5));
    try t.expect(!grids.is_solid(40, 30));
    for (grids.cells) |sheet_cell| {
        const ground: layout.Cell = @bitCast(sheet_cell[0]);
        try t.expect(ground.present);
        // the art of today's map is on the sheet's first page
        for (sheet_cell) |bits| try t.expectEqual(0, layout.get(layout.Cell, "tint", bits));
    }
    try t.expectEqual(cell.at(64, 33), grids.cells[31 * world_grid.w + 40][0]);
    try t.expectEqual(cell.at(69, 33), grids.cells[33 * world_grid.w + 72][0]);
    try t.expectEqual(cell.at(72, 33), grids.cells[30 * world_grid.w + 69][0]);
    try t.expectEqual(cell.at(66, 33), grids.cells[40 * world_grid.w + 30][0]);
    const middle = grids.cells[32 * world_grid.w + 40][0];
    try t.expect(std.mem.indexOfScalar(u32, &art_ground.way.middle_x, middle) != null);
    try t.expectEqual(art_ground.water, grids.cells[13 * world_grid.w + 51][1]);
    const map = game_overworld.map_image();
    try t.expectEqual(draw.content_hash(map.w, map.h, map.texels), map.hash);
}

test "cover: trunks, cliffs and the forest block sight; low solid tiles do not" {
    const t = std.testing;
    const world = &game_overworld.built;
    const grids = game_overworld.grids;
    for (grids.cover.words, grids.solid.words) |cover, solid| try t.expectEqual(0, cover & ~solid);
    for ([_][2]usize{ .{ 44, 25 }, .{ 0, 30 } }) |spot| {
        try t.expect(grids.cover.isSet(spot[1] * world_grid.w + spot[0]));
    }
    var plateau: usize = 0;
    for (world.stamps) |placed| if (std.meta.eql(placed.stamp, Stamp.plateau_1)) {
        for (0..placed.stamp.h) |j| for (0..placed.stamp.w) |i| {
            const row = @as(usize, @intCast(placed.y)) + j;
            const tile = row * world_grid.w + @as(usize, @intCast(placed.x)) + i;
            plateau += @intFromBool(grids.cover.isSet(tile));
        };
    };
    try t.expect(plateau > 0);
    for ([_][2]usize{ .{ 43, 34 }, .{ 21, 18 }, .{ 62, 36 }, .{ 51, 13 } }) |spot| {
        try t.expect(grids.solid.isSet(spot[1] * world_grid.w + spot[0]));
        try t.expect(!grids.cover.isSet(spot[1] * world_grid.w + spot[0]));
    }
}

test "places: forest 0 in the edge band and growing inward, every place somewhere" {
    const t = std.testing;
    const grids = game_overworld.grids;
    const forest = @backingInt(world_ground.Place.forest);
    try t.expectEqual(@as(u8, 0), grids.near[30 * world_grid.w + 0][forest]);
    try t.expectEqual(
        @as(u8, 0),
        grids.near[30 * world_grid.w + world_grid.forest_band - 1][forest],
    );
    try t.expectEqual(@as(u8, 1), grids.near[30 * world_grid.w + world_grid.forest_band][forest]);
    const above_band = (world_grid.h - world_grid.forest_band - 5) * world_grid.w + 40;
    try t.expectEqual(@as(u8, 5), grids.near[above_band][forest]);
    for (0..world_ground.places) |place| {
        var on: usize = 0;
        for (grids.near) |nearness| on += @intFromBool(nearness[place] == 0);
        try t.expect(on > 0 and on < world_grid.w * world_grid.h / 2);
    }
    try t.expectEqual(
        @as(u8, 0),
        grids.near[13 * world_grid.w + 51][@backingInt(world_ground.Place.water)],
    );
    try t.expectEqual(
        @as(u8, 0),
        grids.near[34 * world_grid.w + 16][@backingInt(world_ground.Place.relic)],
    );
    try t.expectEqual(
        @as(u8, 2),
        grids.near[36 * world_grid.w + 16][@backingInt(world_ground.Place.relic)],
    );
}

const lowest_face = 11;

test "terrain blocks: the plateaus stand on the map, each face on one feet row" {
    var buf: [terrain.max_blocks]layout.Sprite = undefined;
    const blocks = terrain.terrain_blocks(&game_overworld.built, &buf);
    try std.testing.expect(
        blocks.len > game_overworld.built.stamps.len and blocks.len < terrain.max_blocks,
    );
    const map_w: f32 = world_grid.w * layout.tile_px;
    const map_h: f32 = world_grid.h * layout.tile_px;
    var rows: [terrain.max_blocks]f32 = undefined;
    var faces: usize = 0;
    var ramp_rows: usize = 0;
    for (blocks) |block| {
        const lift: layout.Block = @bitCast(block.cell);
        try std.testing.expect(lift.top > 0);
        try std.testing.expect(lift.w > 0);
        try std.testing.expect(lift.h > 0);
        try std.testing.expect(lift.top <= layout.max_lift);
        try std.testing.expect(block.x >= 0 and block.x + @as(f32, @floatFromInt(lift.w)) <= map_w);
        const row = block.y + @as(f32, @floatFromInt(lift.h));
        try std.testing.expect(row <= map_h);
        if (lift.top < lowest_face) {
            ramp_rows += 1;
            continue;
        }
        rows[faces] = row;
        faces += 1;
    }
    try std.testing.expect(ramp_rows > 0);
    std.mem.sort(f32, rows[0..faces], {}, std.sort.asc(f32));
    var distinct: usize = 1;
    for (1..faces) |i| distinct += @intFromBool(rows[i] != rows[i - 1]);
    try std.testing.expect(distinct <= 4 * game_overworld.built.stamps.len);
}

test "puddle spots lie on free road tiles and fill at different wetness" {
    const t = std.testing;
    const world = &game_overworld.built;
    const grids = game_overworld.grids;
    try t.expect(world.puddle_pos.len >= 5);
    var driest: f32 = 1;
    var wettest: f32 = 0;
    for (world.puddle_pos, world.puddle_fill) |pos, fill| {
        const tx: usize = @intFromFloat(pos[0] / layout.tile_px);
        const tile =
            @as(usize, @intFromFloat(pos[1] / layout.tile_px)) * world_grid.w + tx;
        try t.expect(grids.surface[tile] == .path and !grids.solid.isSet(tile));
        driest = @min(driest, fill);
        wettest = @max(wettest, fill);
    }
    try t.expect(driest >= bake.first_fill);
    try t.expect(wettest < 1);
    try t.expect(wettest - driest > 0.3);
}

test "forest floor: no meadow grass under the south band, the meadow edge row above it" {
    const t = std.testing;
    const floor_top = world_grid.h - world_grid.forest_band;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const sheet_cell = game_overworld.grids.cells[y * world_grid.w + x][0];
        const floor = std.mem.indexOfScalar(u32, &art_ground.floor, sheet_cell) != null;
        const edge = sheet_cell == art_ground.floor_edge;
        if (y >= floor_top) try t.expect(sheet_cell != art_ground.grass and !edge);
        if (y == floor_top - 1) try t.expect(sheet_cell != art_ground.grass and !floor);
        if (y < floor_top - 1) try t.expect(!floor and !edge);
    };
}

test "flat and standing props run by bottom, trees and puddles by y: each is walked in its band" {
    const built = game_overworld.built;
    const lists = [_][]const layout.Sprite{ built.flats, built.standing };
    for (lists, [_]bool{ true, false }) |props, flat| {
        try std.testing.expect(props.len > 0);
        for (props) |placed_prop| try std.testing.expectEqual(flat, cull.is_flat(placed_prop));
        for (props[1..], props[0 .. props.len - 1]) |placed_prop, before| {
            try std.testing.expect(cull.bottom(placed_prop) >= cull.bottom(before));
        }
    }
    for ([_][]const [2]f32{ built.trees, built.puddle_pos }) |points| {
        for (points[1..], points[0 .. points.len - 1]) |point, before| {
            try std.testing.expect(point[1] >= before[1]);
        }
    }
}
