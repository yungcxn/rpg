//! tests: the overworld's map, sight cover, places, terrain blocks, houses and puddles

const std = @import("std");
const overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");
const terrain = @import("terrain.zig");
const bake = @import("bake.zig");

const engine_cull = @import("engine:cull.zig");
const engine_draw = @import("engine:draw.zig");

const engine_shader_layout = @import("engine:shader/layout.zig");

const engine_sheet_cell = @import("engine:sheet/cell.zig");

const engine_tile_grid = @import("engine:tile/grid.zig");
const art_ground = @import("../art/ground.zig");
const art_prop = @import("../art/prop.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const world_ground = @import("../world/ground.zig");
const art_base_stamp = @import("../art/base/stamp.zig");

test "map invariants" {
    const t = std.testing;
    const world = &overworld.baked;
    try t.expect(world.is_solid(0, 0));
    try t.expect(world.is_solid(-1, 5));
    try t.expect(world.is_solid(world_grid.w, 5));
    try t.expect(!world.is_solid(40, 30));
    for (world.cells) |cell| {
        const ground: engine_shader_layout.Cell = @bitCast(cell[0]);
        try t.expect(ground.present);
    }
    for (1..world.props.len) |i| try t.expect(
        engine_cull.bottom(world.props[i - 1]) <= engine_cull.bottom(world.props[i]),
    );
    try t.expectEqual(engine_sheet_cell.at(64, 33), world.cells[31 * world_grid.w + 40][0]);
    try t.expectEqual(engine_sheet_cell.at(69, 33), world.cells[33 * world_grid.w + 72][0]);
    try t.expectEqual(engine_sheet_cell.at(72, 33), world.cells[30 * world_grid.w + 69][0]);
    try t.expectEqual(engine_sheet_cell.at(66, 33), world.cells[40 * world_grid.w + 30][0]);
    const middle = world.cells[32 * world_grid.w + 40][0];
    try t.expect(std.mem.indexOfScalar(u32, &art_ground.way.middle_x, middle) != null);
    try t.expectEqual(art_ground.water, world.cells[13 * world_grid.w + 51][1]);
    const map = world.map_image();
    try t.expectEqual(engine_draw.content_hash(map.w, map.h, map.texels), map.hash);
}

test "cover: trunks, houses, cliffs and the forest block sight; low solid tiles do not" {
    const t = std.testing;
    const world = &overworld.baked;
    for (world.cover, world.solid) |covered, solid| try t.expect(!covered or solid);
    for ([_][2]usize{ .{ 34, 11 }, .{ 25, 17 }, .{ 0, 30 } }) |spot| {
        try t.expect(world.cover[spot[1] * world_grid.w + spot[0]]);
    }
    var plateau: usize = 0;
    for (world.stamps) |placed| if (std.meta.eql(placed.stamp, art_base_stamp.plateau_1)) {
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
    const world = &overworld.baked;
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
    var buf: [terrain.max_blocks]engine_shader_layout.Sprite = undefined;
    const blocks = terrain.terrain_blocks(&overworld.baked, &buf);
    try std.testing.expect(
        blocks.len > overworld.baked.stamps.len and blocks.len < terrain.max_blocks,
    );
    const map_w: f32 = world_grid.w * engine_shader_layout.tile_px;
    const map_h: f32 = world_grid.h * engine_shader_layout.tile_px;
    var rows: [terrain.max_blocks]f32 = undefined;
    var faces: usize = 0;
    var ramp_rows: usize = 0;
    for (blocks) |block| {
        const lift: engine_shader_layout.Block = @bitCast(block.cell);
        try std.testing.expect(lift.top > 0);
        try std.testing.expect(lift.w > 0);
        try std.testing.expect(lift.h > 0);
        try std.testing.expect(lift.top <= engine_shader_layout.max_lift);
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
    try std.testing.expect(distinct <= 4 * overworld.baked.stamps.len);
}

fn in_coarse(sprite: engine_shader_layout.Sprite) bool {
    for (overworld.baked.stamps, 0..) |placed, index| {
        if (!overworld.baked.coarse(index)) continue;
        const x0 = engine_tile_grid.tile_pos(placed.x);
        const y0 = engine_tile_grid.tile_pos(placed.y);
        const inside_x =
            sprite.x >= x0 and sprite.x < x0 + engine_tile_grid.tile_pos(placed.stamp.w);
        const inside_y =
            sprite.y >= y0 and sprite.y < y0 + engine_tile_grid.tile_pos(placed.stamp.h);
        if (inside_x and inside_y) return true;
    }
    return false;
}

fn stamp_top(pattern: art_base_stamp.Stamp) u32 {
    var top: u32 = 0;
    const x0 = @as(u32, pattern.tx) * engine_shader_layout.tile_px;
    const y0 = @as(u32, pattern.ty) * engine_shader_layout.tile_px;
    const y1 = y0 + @as(u32, pattern.h) * engine_shader_layout.tile_px;
    const x1 = x0 + @as(u32, pattern.w) * engine_shader_layout.tile_px;
    for (y0..y1) |y| for (x0..x1) |x| {
        top = @max(top, art_base_sheet.elevation(@intCast(x), @intCast(y)));
    };
    return top;
}

test "houses: the door is used from the tile below, no prop inside, blocks under the top" {
    const t = std.testing;
    const world = &overworld.baked;
    var buf: [terrain.max_blocks]engine_shader_layout.Sprite = undefined;
    const blocks = terrain.terrain_blocks(world, &buf);
    var houses_placed: usize = 0;
    inline for (comptime std.meta.declarations(art_prop.houses)) |name| {
        const house: art_prop.House = @field(art_prop.houses, name);
        const pattern = house.stamp;
        for (world.stamps) |stamp_at| if (std.meta.eql(stamp_at.stamp, pattern)) {
            houses_placed += 1;
            const door = [2]i32{ stamp_at.x + house.door, stamp_at.y + pattern.h - 1 };
            try t.expect(world.is_solid(door[0], door[1]));
            try t.expect(!world.is_solid(door[0], door[1] + 1));
            var used = false;
            for (world.interactable_pos, world.interactable_kind) |pos, kind| {
                const at_door = pos[0] == engine_tile_grid.tile_pos(door[0]) and
                    pos[1] == engine_tile_grid.tile_pos(door[1]);
                used = used or (kind == .door and at_door);
            }
            try t.expect(used);
            const x0 = engine_tile_grid.tile_pos(stamp_at.x);
            const x1 = engine_tile_grid.tile_pos(stamp_at.x + pattern.w);
            const y0 = engine_tile_grid.tile_pos(stamp_at.y);
            const y1 = engine_tile_grid.tile_pos(door[1] + 1);
            for (world.props) |prop| {
                const size: engine_shader_layout.Size = @bitCast(prop.size);
                const in_x = prop.x >= x0 and prop.x < x1;
                const bottom = engine_cull.bottom(prop);
                const inside = in_x and bottom > y0 and bottom <= y1;
                try t.expect(size.flat or !inside);
            }
            const top = stamp_top(pattern);
            var highest: u32 = 0;
            for (blocks) |block| {
                const lift: engine_shader_layout.Block = @bitCast(block.cell);
                const inside_x = block.x >= x0 and block.x < x1;
                const inside = inside_x and block.y >= y0 and block.y < y1;
                if (inside) highest = @max(highest, lift.top);
            }
            try t.expect(top > 3 * engine_shader_layout.tile_px and top <=
                engine_shader_layout.max_lift);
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
    const world = &overworld.baked;
    try t.expect(world.puddle_pos.len >= 5);
    var driest: f32 = 1;
    var wettest: f32 = 0;
    for (world.puddle_pos, world.puddle_fill) |pos, fill| {
        const tx: usize = @intFromFloat(pos[0] / engine_shader_layout.tile_px);
        const tile =
            @as(usize, @intFromFloat(pos[1] / engine_shader_layout.tile_px)) * world_grid.w + tx;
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
        const cell = overworld.baked.cells[y * world_grid.w + x][0];
        const floor = std.mem.indexOfScalar(u32, &art_ground.floor, cell) != null;
        const edge = cell == art_ground.floor_edge;
        if (y >= floor_top) try t.expect(cell != art_ground.grass and !edge);
        if (y == floor_top - 1) try t.expect(cell != art_ground.grass and !floor);
        if (y < floor_top - 1) try t.expect(!floor and !edge);
    };
}

test "props run by bottom and trees by y: the view and the crowns band them (cull.band, air.zig)" {
    const props = overworld.baked.props;
    for (props[1..], props[0 .. props.len - 1]) |prop, before| {
        try std.testing.expect(engine_cull.bottom(prop) >= engine_cull.bottom(before));
    }
    const trees = overworld.baked.trees;
    for (trees[1..], trees[0 .. trees.len - 1]) |tree, before| {
        try std.testing.expect(tree[1] >= before[1]);
    }
}
