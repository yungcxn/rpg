//! tests: the overworld's map, sight cover, places, terrain blocks, houses and puddles

const std = @import("std");
const game_overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");
const terrain = @import("terrain.zig");
const bake = @import("bake.zig");

const cull = @import("engine:cull.zig");
const draw = @import("engine:draw.zig");

const layout = @import("engine:shader/layout.zig");

const cell = @import("engine:sheet/cell.zig");

const tile_grid = @import("engine:tile/grid.zig");
const art_ground = @import("../art/ground.zig");
const prop = @import("../art/prop.zig");
const base_sheet = @import("../art/base/sheet.zig");
const world_ground = @import("../world/ground.zig");
const Stamp = @import("../art/base/Stamp.zig");

test "map invariants" {
    const t = std.testing;
    const world = &game_overworld.built;
    try t.expect(world.is_solid(0, 0));
    try t.expect(world.is_solid(-1, 5));
    try t.expect(world.is_solid(world_grid.w, 5));
    try t.expect(!world.is_solid(40, 30));
    for (world.cells) |sheet_cell| {
        const ground: layout.Cell = @bitCast(sheet_cell[0]);
        try t.expect(ground.present);
    }
    try t.expectEqual(cell.at(64, 33), world.cells[31 * world_grid.w + 40][0]);
    try t.expectEqual(cell.at(69, 33), world.cells[33 * world_grid.w + 72][0]);
    try t.expectEqual(cell.at(72, 33), world.cells[30 * world_grid.w + 69][0]);
    try t.expectEqual(cell.at(66, 33), world.cells[40 * world_grid.w + 30][0]);
    const middle = world.cells[32 * world_grid.w + 40][0];
    try t.expect(std.mem.indexOfScalar(u32, &art_ground.way.middle_x, middle) != null);
    try t.expectEqual(art_ground.water, world.cells[13 * world_grid.w + 51][1]);
    const map = world.map_image();
    try t.expectEqual(draw.content_hash(map.w, map.h, map.texels), map.hash);
}

test "cover: trunks, houses, cliffs and the forest block sight; low solid tiles do not" {
    const t = std.testing;
    const world = &game_overworld.built;
    for (world.cover, world.solid) |covered, solid| try t.expect(!covered or solid);
    for ([_][2]usize{ .{ 34, 11 }, .{ 25, 17 }, .{ 0, 30 } }) |spot| {
        try t.expect(world.cover[spot[1] * world_grid.w + spot[0]]);
    }
    var plateau: usize = 0;
    for (world.stamps) |placed| if (std.meta.eql(placed.stamp, Stamp.plateau_1)) {
        for (0..placed.stamp.h) |j| for (0..placed.stamp.w) |i| {
            const row = @as(usize, @intCast(placed.y)) + j;
            const tile = row * world_grid.w + @as(usize, @intCast(placed.x)) + i;
            plateau += @intFromBool(world.cover[tile]);
        };
    };
    try t.expect(plateau > 0);
    for ([_][2]usize{ .{ 43, 34 }, .{ 21, 18 }, .{ 62, 36 }, .{ 51, 13 } }) |spot| {
        try t.expect(world.solid[spot[1] * world_grid.w + spot[0]]);
        try t.expect(!world.cover[spot[1] * world_grid.w + spot[0]]);
    }
}

test "places: forest 0 in the edge band and growing inward, every place somewhere" {
    const t = std.testing;
    const world = &game_overworld.built;
    const forest = @backingInt(world_ground.Place.forest);
    try t.expectEqual(@as(u8, 0), world.near[30 * world_grid.w + 0][forest]);
    try t.expectEqual(
        @as(u8, 0),
        world.near[30 * world_grid.w + world_grid.forest_band - 1][forest],
    );
    try t.expectEqual(@as(u8, 1), world.near[30 * world_grid.w + world_grid.forest_band][forest]);
    const above_band = (world_grid.h - world_grid.forest_band - 5) * world_grid.w + 40;
    try t.expectEqual(@as(u8, 5), world.near[above_band][forest]);
    for (0..world_ground.places) |place| {
        var on: usize = 0;
        for (world.near) |nearness| on += @intFromBool(nearness[place] == 0);
        try t.expect(on > 0 and on < world_grid.w * world_grid.h / 2);
    }
    try t.expectEqual(
        @as(u8, 0),
        world.near[13 * world_grid.w + 51][@backingInt(world_ground.Place.water)],
    );
    try t.expectEqual(
        @as(u8, 0),
        world.near[34 * world_grid.w + 16][@backingInt(world_ground.Place.relic)],
    );
    try t.expectEqual(
        @as(u8, 2),
        world.near[36 * world_grid.w + 16][@backingInt(world_ground.Place.relic)],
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
        if (in_coarse(block)) continue;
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

fn in_coarse(sprite: layout.Sprite) bool {
    for (game_overworld.built.stamps, 0..) |placed, index| {
        if (!game_overworld.built.coarse(index)) continue;
        const x0 = tile_grid.tile_pos(placed.x);
        const y0 = tile_grid.tile_pos(placed.y);
        const inside_x =
            sprite.x >= x0 and sprite.x < x0 + tile_grid.tile_pos(placed.stamp.w);
        const inside_y =
            sprite.y >= y0 and sprite.y < y0 + tile_grid.tile_pos(placed.stamp.h);
        if (inside_x and inside_y) return true;
    }
    return false;
}

fn stamp_top(pattern: Stamp) u32 {
    var top: u32 = 0;
    const x0 = @as(u32, pattern.tx) * layout.tile_px;
    const y0 = @as(u32, pattern.ty) * layout.tile_px;
    const y1 = y0 + @as(u32, pattern.h) * layout.tile_px;
    const x1 = x0 + @as(u32, pattern.w) * layout.tile_px;
    for (y0..y1) |y| for (x0..x1) |x| {
        top = @max(top, base_sheet.elevation(@intCast(x), @intCast(y)));
    };
    return top;
}

test "houses: the door is used from the tile below, no prop inside, blocks under the top" {
    const t = std.testing;
    const world = &game_overworld.built;
    var buf: [terrain.max_blocks]layout.Sprite = undefined;
    const blocks = terrain.terrain_blocks(world, &buf);
    var houses_placed: usize = 0;
    inline for (comptime std.meta.declarations(prop.houses)) |name| {
        const house: prop.House = @field(prop.houses, name);
        const pattern = house.stamp;
        for (world.stamps) |stamp_at| if (std.meta.eql(stamp_at.stamp, pattern)) {
            houses_placed += 1;
            const door = [2]i32{ stamp_at.x + house.door, stamp_at.y + pattern.h - 1 };
            try t.expect(world.is_solid(door[0], door[1]));
            try t.expect(!world.is_solid(door[0], door[1] + 1));
            var used = false;
            for (world.interactable_pos, world.interactable_kind) |pos, kind| {
                const at_door = std.meta.eql(pos, tile_grid.corner_of(door));
                used = used or (kind == .door and at_door);
            }
            try t.expect(used);
            const x0 = tile_grid.tile_pos(stamp_at.x);
            const x1 = tile_grid.tile_pos(stamp_at.x + pattern.w);
            const y0 = tile_grid.tile_pos(stamp_at.y);
            const y1 = tile_grid.tile_pos(door[1] + 1);
            for (world.standing) |placed_prop| {
                const in_x = placed_prop.x >= x0 and placed_prop.x < x1;
                const bottom = cull.bottom(placed_prop);
                try t.expect(!(in_x and bottom > y0 and bottom <= y1));
            }
            const top = stamp_top(pattern);
            var highest: u32 = 0;
            for (blocks) |block| {
                const lift: layout.Block = @bitCast(block.cell);
                const inside_x = block.x >= x0 and block.x < x1;
                const inside = inside_x and block.y >= y0 and block.y < y1;
                if (inside) highest = @max(highest, lift.top);
            }
            try t.expect(top > 3 * layout.tile_px and top <=
                layout.max_lift);
            try t.expect(highest > top / 2 and highest <= top);
        };
    }
    try t.expect(houses_placed > 0);
}

test "house blocks: rise at most a px a row northward, empty rows stay empty, floored" {
    var col = [_]u8{ 0, 90, 90, 60, 40, 40, 0 };
    terrain.coarse_profile(&col);
    try std.testing.expectEqualSlices(u8, &.{ 0, 40, 40, 40, 40, 40, 0 }, &col);
    var low = [_]u8{ 0, 9, 21, 22, 0 };
    terrain.coarse_profile(&low);
    try std.testing.expectEqualSlices(u8, &.{ 0, 8, 20, 20, 0 }, &low);
}

test "puddle spots lie on free road tiles and fill at different wetness" {
    const t = std.testing;
    const world = &game_overworld.built;
    try t.expect(world.puddle_pos.len >= 5);
    var driest: f32 = 1;
    var wettest: f32 = 0;
    for (world.puddle_pos, world.puddle_fill) |pos, fill| {
        const tx: usize = @intFromFloat(pos[0] / layout.tile_px);
        const tile =
            @as(usize, @intFromFloat(pos[1] / layout.tile_px)) * world_grid.w + tx;
        try t.expect(world.surface[tile] == .path and !world.solid[tile]);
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
        const sheet_cell = game_overworld.built.cells[y * world_grid.w + x][0];
        const floor = std.mem.indexOfScalar(u32, &art_ground.floor, sheet_cell) != null;
        const edge = sheet_cell == art_ground.floor_edge;
        if (y >= floor_top) try t.expect(sheet_cell != art_ground.grass and !edge);
        if (y == floor_top - 1) try t.expect(sheet_cell != art_ground.grass and !floor);
        if (y < floor_top - 1) try t.expect(!floor and !edge);
    };
}

test "flat and standing props run by bottom, trees by y: the view and the crowns band them" {
    const built = game_overworld.built;
    const lists = [_][]const layout.Sprite{ built.flats, built.standing };
    for (lists, [_]bool{ true, false }) |props, flat| {
        try std.testing.expect(props.len > 0);
        for (props) |placed_prop| try std.testing.expectEqual(flat, cull.is_flat(placed_prop));
        for (props[1..], props[0 .. props.len - 1]) |placed_prop, before| {
            try std.testing.expect(cull.bottom(placed_prop) >= cull.bottom(before));
        }
    }
    const trees = game_overworld.built.trees;
    for (trees[1..], trees[0 .. trees.len - 1]) |tree, before| {
        try std.testing.expect(tree[1] >= before[1]);
    }
}
