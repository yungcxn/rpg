//! the builder's last step: the baked world, its distance fields and the tile hash

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const world_grid = @import("../world/grid.zig");
const baked = @import("baked.zig");
const world_ground = @import("../world/ground.zig");
const Builder = @import("Builder.zig");
const item = @import("../item.zig");
const entity_mob = @import("../entity/mob.zig");

const road = @import("road.zig");
const field = @import("field.zig");
const art_ground = @import("../art/ground.zig");
const engine_cull = @import("engine:cull.zig");
const engine_draw = @import("engine:draw.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_tile_grid = @import("engine:tile/grid.zig");
const entity_interactable = @import("../entity/interactable.zig");
const entity_object = @import("../entity/object.zig");

const puddle_every = 9;
pub const first_fill = 0.25;
const firefly_spots = [_][2]f32{
    .{ engine_tile_grid.tile_pos(47), engine_tile_grid.tile_pos(15) },
    .{ engine_tile_grid.tile_pos(48), engine_tile_grid.tile_pos(19) },
    .{ engine_tile_grid.tile_pos(55), engine_tile_grid.tile_pos(16) },
    .{ engine_tile_grid.tile_pos(54), engine_tile_grid.tile_pos(21) },
    .{ engine_tile_grid.tile_pos(35), engine_tile_grid.tile_pos(25) },
    .{ engine_tile_grid.tile_pos(39), engine_tile_grid.tile_pos(24) },
    .{ engine_tile_grid.tile_pos(28), engine_tile_grid.tile_pos(20) },
    .{ engine_tile_grid.tile_pos(44), engine_tile_grid.tile_pos(34) },
};

pub fn finish(
    builder: *Builder,
    gpa: std.mem.Allocator,
    spawn: [2]i32,
    princess: [2]i32,
) !baked.Overworld {
    const tile_px: engine_fixed.Vec = @splat(engine_shader_layout.tile_px);
    field.decorate(builder);
    var out: baked.Overworld = .{
        .cells = undefined,
        .solid = undefined,
        .cover = undefined,
        .props = undefined,
        .stamps = undefined,
        .houses = undefined,
        .spawn = engine_fixed.from_px(@as(engine_fixed.Vec, spawn) * tile_px),
        .princess = .{
            engine_tile_grid.tile_pos(princess[0]),
            engine_tile_grid.tile_pos(princess[1]),
        },
        .pickup_pos = undefined,
        .pickup_item = undefined,
        .heart_piece_pos = undefined,
        .map_hash = undefined,
        .water = undefined,
        .dummy = .{
            engine_tile_grid.tile_pos(builder.dummy_at[0]),
            engine_tile_grid.tile_pos(builder.dummy_at[1]),
        },
        .mob_homes = undefined,
        .mob_kinds = undefined,
        .puddle_pos = undefined,
        .puddle_fill = undefined,
        .hazards = undefined,
        .interactable_pos = undefined,
        .interactable_kind = undefined,
        .interactable_arg = undefined,
        .lamps = undefined,
        .buzz = undefined,
        .fireflies = &firefly_spots,
        .trees = undefined,
        .tall = undefined,
        .obj_pos = undefined,
        .obj_kind = undefined,
        .ledge = undefined,
        .shallow = undefined,
        .surface = undefined,
        .near = undefined,
    };
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        out.surface[y * world_grid.w + x] = switch (builder.kind[y][x]) {
            .grass => .grass,
            .path => .path,
            .sand => .sand,
        };
        if (builder.wood[y][x]) out.surface[y * world_grid.w + x] = .wood;
    };
    var n_puddles: usize = 0;
    var puddle_pos: [world_grid.w * world_grid.h][2]f32 = undefined;
    var puddle_fill: [world_grid.w * world_grid.h]f32 = undefined;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const bare_path =
            builder.kind[y][x] == .path and builder.over[y][x] == engine_sheet_cell.empty;
        const free = bare_path and !builder.solid[y][x] and !builder.wood[y][x];
        const roll = hash(@intCast(x), @as(u32, @intCast(y)) +% 991);
        if (!free or roll % puddle_every != 0) continue;
        puddle_pos[n_puddles] = .{
            engine_tile_grid.tile_pos(@intCast(x)),
            engine_tile_grid.tile_pos(@intCast(y)),
        };
        const share = @as(f32, @floatFromInt(roll / puddle_every % 100)) / 100;
        puddle_fill[n_puddles] = first_fill + share * (1 - first_fill - 0.1);
        n_puddles += 1;
    };
    out.puddle_pos = try gpa.dupe([2]f32, puddle_pos[0..n_puddles]);
    out.puddle_fill = try gpa.dupe(f32, puddle_fill[0..n_puddles]);
    out.mob_homes = try gpa.dupe([2]f32, builder.mob_at[0..builder.n_mobs]);
    out.mob_kinds = try gpa.dupe(entity_mob.Kind, builder.mob_kind[0..builder.n_mobs]);
    out.obj_pos = try gpa.dupe([2]f32, builder.obj_pos[0..builder.n_objs]);
    out.obj_kind = try gpa.dupe(entity_object.Object, builder.obj_kind[0..builder.n_objs]);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        out.ledge[y * world_grid.w + x] = builder.ledge[y][x];
        out.shallow[y * world_grid.w + x] = builder.shallow[y][x];
        out.tall[y * world_grid.w + x] = builder.tall[y][x];
    };
    out.hazards = try gpa.dupe([4]f32, builder.hazard[0..builder.n_hazards]);
    const placed_n = builder.n_interactables;
    out.interactable_pos = try gpa.dupe([2]f32, builder.interactable_pos[0..placed_n]);
    out.interactable_kind = try gpa.dupe(
        entity_interactable.Interactable,
        builder.interactable_kind[0..placed_n],
    );
    out.interactable_arg = try gpa.dupe(u8, builder.interactable_arg[0..placed_n]);
    out.lamps = try gpa.dupe([2]f32, builder.lamp[0..builder.n_lamps]);
    out.buzz = try gpa.dupe([2]f32, builder.buzz[0..builder.n_buzz]);
    var n_water: usize = 0;
    var water: [world_grid.w * world_grid.h][2]f32 = undefined;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        if (builder.over[y][x] != art_ground.water) continue;
        const half = engine_shader_layout.tile_px / 2;
        water[n_water] = .{
            engine_tile_grid.tile_pos(@intCast(x)) + half,
            engine_tile_grid.tile_pos(@intCast(y)) + half,
        };
        n_water += 1;
    };
    out.water = try gpa.dupe([2]f32, water[0..n_water]);
    out.pickup_pos = try tile_positions(gpa, builder.pickup_tile[0..builder.n_pickups]);
    out.pickup_item = try gpa.dupe(item.Id, builder.pickup_item[0..builder.n_pickups]);
    const heart_tiles = builder.heart_piece_tile[0..builder.n_heart_pieces];
    out.heart_piece_pos = try tile_positions(gpa, heart_tiles);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        out.cells[y * world_grid.w + x] = .{
            road.ground_cell(builder, @intCast(x), @intCast(y)),
            builder.over[y][x],
        };
        out.solid[y * world_grid.w + x] = builder.solid[y][x];
        const pond = builder.over[y][x] == art_ground.water;
        out.cover[y * world_grid.w + x] = builder.solid[y][x] and !builder.low[y][x] and !pond;
    };
    const map_texels = baked.Overworld.map_texels(&out.cells);
    out.map_hash = engine_draw.content_hash(world_grid.w, world_grid.h, map_texels);
    const sorted = try gpa.dupe(engine_shader_layout.Sprite, builder.props[0..builder.n_props]);
    engine_cull.sort_by_bottom(sorted);
    out.props = sorted;
    // a tree group counts as one 2x4 tree per two columns, standing on the group's foot row
    var trees: std.ArrayList([2]f32) = .empty;
    for (sorted) |sprite| if (sprite.cell == art_ground.props.tree or is_ramp_tree(sprite.cell)) {
        const size: engine_shader_layout.Size = @bitCast(sprite.size);
        const foot = @as(f32, @floatFromInt(@as(i32, size.h) - 4)) * engine_shader_layout.tile_px;
        for (0..@max(1, size.w / 2)) |i| {
            const column_x =
                sprite.x + @as(f32, @floatFromInt(2 * i)) * engine_shader_layout.tile_px;
            try trees.append(gpa, .{ column_x, sprite.y + foot });
        }
    };
    out.trees = trees.items;
    out.stamps = try gpa.dupe(baked.Placed, builder.placed[0..builder.n_placed]);
    out.houses = try gpa.dupe(baked.PlacedHouse, builder.houses[0..builder.n_houses]);
    var seeds: [world_ground.places][world_grid.h][world_grid.w]bool = undefined;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const edge = @min(@min(x, y), @min(world_grid.w - 1 - x, world_grid.h - 1 - y));
        seeds[@backingInt(world_ground.Place.forest)][y][x] = edge < world_grid.forest_band;
        seeds[
            @backingInt(
                world_ground.Place.water,
            )
        ][y][x] = builder.over[y][x] == art_ground.water or
            builder.shallow[y][x];
    };
    seeds[@backingInt(world_ground.Place.cliff)] = builder.cliff;
    seeds[@backingInt(world_ground.Place.relic)] = builder.relic;
    for (&seeds, 0..) |*seed, place| {
        const distances = nearest_seed_tiles(seed);
        for (0..world_grid.w * world_grid.h) |i| out.near[i][place] = distances[i];
    }
    return out;
}

fn tile_positions(gpa: std.mem.Allocator, tiles: []const [2]i32) ![]const [2]f32 {
    const pos = try gpa.alloc([2]f32, tiles.len);
    for (pos, tiles) |*p, tile| {
        p.* = .{ engine_tile_grid.tile_pos(tile[0]), engine_tile_grid.tile_pos(tile[1]) };
    }
    return pos;
}

fn nearest_seed_tiles(
    seed: *const [world_grid.h][world_grid.w]bool,
) [world_grid.w * world_grid.h]u8 {
    const inf = 2 * world_ground.far;
    var distance: [world_grid.h][world_grid.w]u32 = undefined;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        distance[y][x] = if (seed[y][x]) 0 else inf;
    };
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        var best = distance[y][x];
        if (x > 0) best = @min(best, distance[y][x - 1] + 2);
        if (y > 0) {
            best = @min(best, distance[y - 1][x] + 2);
            if (x > 0) best = @min(best, distance[y - 1][x - 1] + 3);
            if (x + 1 < world_grid.w) best = @min(best, distance[y - 1][x + 1] + 3);
        }
        distance[y][x] = best;
    };
    var y: usize = world_grid.h;
    while (y > 0) {
        y -= 1;
        var x: usize = world_grid.w;
        while (x > 0) {
            x -= 1;
            var best = distance[y][x];
            if (x + 1 < world_grid.w) best = @min(best, distance[y][x + 1] + 2);
            if (y + 1 < world_grid.h) {
                best = @min(best, distance[y + 1][x] + 2);
                if (x + 1 < world_grid.w) best = @min(best, distance[y + 1][x + 1] + 3);
                if (x > 0) best = @min(best, distance[y + 1][x - 1] + 3);
            }
            distance[y][x] = best;
        }
    }
    var out: [world_grid.w * world_grid.h]u8 = undefined;
    for (0..world_grid.h) |row| for (0..world_grid.w) |x| {
        out[row * world_grid.w + x] = @intCast(@min(world_ground.far, (distance[row][x] + 1) / 2));
    };
    return out;
}

pub fn hash(x: u32, y: u32) u32 {
    var v = x *% 374761393 +% y *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

fn is_ramp_tree(cell: u32) bool {
    for (art_ground.flora.trees.values) |tree| if (tree == cell) return true;
    for (art_ground.flora.forest_trees) |tree| if (tree == cell) return true;
    return false;
}
