//! the builder's last step: the baked world, its distance fields and the tile hash

const std = @import("std");
const world_grid = @import("../world/grid.zig");
const baked = @import("baked.zig");
const world_ground = @import("../world/ground.zig");
const Builder = @import("Builder.zig");
const game_item = @import("../item.zig");
const entity_mob = @import("../entity/mob.zig");

const painted = @import("painted.zig");
const shore = @import("shore.zig");
const cull = @import("engine:cull.zig");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");
const interactable = @import("../entity/interactable.zig");
const entity_object = @import("../entity/object.zig");

const puddle_every = 9;
pub const first_fill = 0.25;
pub fn finish(
    builder: *Builder,
    gpa: std.mem.Allocator,
    spawn: [2]i32,
    princess: [2]i32,
) !baked.Built {
    const tile_px: @Vector(2, i32) = @splat(layout.tile_px);
    const grids = try gpa.create(baked.Grids);
    @memset(std.mem.asBytes(grids), 0);
    var out: baked.Overworld = .{
        .flats = undefined,
        .standing = undefined,
        .stamps = undefined,
        .spawn = @as(@Vector(2, i32), spawn) * tile_px,
        .princess = @as(@Vector(2, i32), princess) * tile_px,
        .pickup_pos = undefined,
        .pickup_item = undefined,
        .heart_piece_pos = undefined,
        .map_hash = undefined,
        .floor_hash = undefined,
        .dummy = tile_grid.corner_of(builder.dummy_at),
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
        .decks = builder.decks,
        .standing_keys = undefined,
        .rising = builder.rising,
        .sprays = builder.sprays,
        .moving = builder.moving,
        .rims_west = builder.rims.west,
        .rims_east = builder.rims.east,
        .obj_pos = undefined,
        .obj_kind = undefined,
        .obj_look = undefined,
    };
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const at = y * world_grid.w + x;
        const kind = builder.source.kind[y][x];
        grids.surface[at] = painted.surface(kind);
        grids.crowns.setValue(at, builder.seeds[y][x].is_whole_tree());
    };
    grids.woods = builder.seeds;
    var puddle_pos: std.ArrayList([2]f32) = .empty;
    var puddle_fill: std.ArrayList(f32) = .empty;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const free = builder.source.kind[y][x] == .road and !builder.solid[y][x] and
            !builder.taken[y][x];
        const roll = hash(@intCast(x), @as(u32, @intCast(y)) +% 991);
        if (!free or roll % puddle_every != 0) continue;
        try puddle_pos.append(gpa, .{
            tile_grid.tile_pos(@intCast(x)),
            tile_grid.tile_pos(@intCast(y)),
        });
        const share = @as(f32, @floatFromInt(roll / puddle_every % 100)) / 100;
        try puddle_fill.append(gpa, first_fill + share * (1 - first_fill - 0.1));
    };
    out.puddle_pos = puddle_pos.items;
    out.puddle_fill = puddle_fill.items;
    out.mob_homes = try gpa.dupe([2]i32, builder.mob_at[0..builder.n_mobs]);
    out.mob_kinds = try gpa.dupe(entity_mob.Kind, builder.mob_kinds[0..builder.n_mobs]);
    out.obj_pos = try gpa.dupe([2]i32, builder.obj_pos[0..builder.n_objs]);
    out.obj_kind = try gpa.dupe(entity_object.Id, builder.obj_kind[0..builder.n_objs]);
    out.obj_look = try gpa.dupe(entity_object.Statue, builder.obj_look[0..builder.n_objs]);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        grids.ledge.setValue(y * world_grid.w + x, builder.ledge[y][x]);
        grids.shallow.setValue(y * world_grid.w + x, builder.shallow[y][x] or
            painted.is_shallow(builder.source.kind[y][x]));
        grids.tall[y * world_grid.w + x] = builder.tall[y][x];
    };
    out.hazards = try gpa.dupe([4]i32, builder.hazard[0..builder.n_hazards]);
    const placed_n = builder.n_interactables;
    out.interactable_pos = try gpa.dupe([2]i32, builder.interactable_pos[0..placed_n]);
    out.interactable_kind = try gpa.dupe(
        interactable.Kind,
        builder.interactable_kind[0..placed_n],
    );
    out.interactable_arg = try gpa.dupe(u8, builder.interactable_arg[0..placed_n]);
    out.lamps = try gpa.dupe([2]f32, builder.lamp[0..builder.n_lamps]);
    out.buzz = try gpa.dupe([2]f32, builder.buzz[0..builder.n_buzz]);
    out.pickup_pos = try tile_positions(gpa, builder.pickup_tile[0..builder.n_pickups]);
    out.pickup_item = try gpa.dupe(game_item.Id, builder.pickup_item[0..builder.n_pickups]);
    const heart_tiles = builder.heart_piece_tile[0..builder.n_heart_pieces];
    out.heart_piece_pos = try tile_positions(gpa, heart_tiles);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const at = y * world_grid.w + x;
        grids.cells[at] = builder.cells[y][x];
        grids.solid.setValue(at, builder.solid[y][x]);
        grids.cover.setValue(at, builder.cover[y][x]);
        grids.water.setValue(at, painted.is_water(builder.source.kind[y][x]));
    };
    shore.lay(builder, grids);
    shore.banks(grids);
    try grids.tidal.sort(&grids.high, &grids.solid);
    out.floor_hash = draw.content_hash(world_grid.w, world_grid.h, &grids.floor);
    out.map_hash = draw.content_hash(world_grid.w, world_grid.h, grids.texels());
    for (builder.props[0..builder.n_props]) |one| {
        if (cull.is_flat(one)) {
            try builder.flats.append(gpa, one);
        } else try builder.stand(gpa, one, @intFromFloat(cull.bottom(one)));
    }
    cull.sort_by_bottom(builder.flats.items);
    out.flats = builder.flats.items;
    std.sort.block(Builder.Stand, builder.standing.items, {}, stands_higher);
    const standing = try gpa.alloc(layout.Sprite, builder.standing.items.len);
    const keys = try gpa.alloc(i32, standing.len);
    for (builder.standing.items, standing, keys) |one, *drawn, *key| {
        drawn.* = one.sprite;
        key.* = one.key;
    }
    out.standing = standing;
    out.standing_keys = keys;
    out.stamps = try gpa.dupe(baked.Placed, builder.placed[0..builder.n_placed]);
    const seeds = try gpa.create([world_ground.places][world_grid.h][world_grid.w]bool);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const kind = builder.source.kind[y][x];
        const is_forest = painted.is_wood(kind) or kind == .tree;
        seeds[@backingInt(world_ground.Place.forest)][y][x] = is_forest;
        seeds[@backingInt(world_ground.Place.water)][y][x] =
            painted.is_water(kind) or painted.is_shallow(kind) or builder.shallow[y][x];
    };
    seeds[@backingInt(world_ground.Place.cliff)] = builder.rocky;
    seeds[@backingInt(world_ground.Place.relic)] = builder.relic;
    const distance = try gpa.create([world_grid.h][world_grid.w]u32);
    for (seeds, 0..) |*seed, place| {
        nearest_seed_tiles(seed, distance);
        for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
            const tiles = @min(world_ground.far, (distance[y][x] + 1) / 2);
            grids.near[y * world_grid.w + x][place] = @intCast(tiles);
        };
    }
    return .{ .lists = out, .grids = grids };
}

fn tile_positions(gpa: std.mem.Allocator, tiles: []const [2]i32) ![]const [2]i32 {
    const pos = try gpa.alloc([2]i32, tiles.len);
    const tile_px: @Vector(2, i32) = @splat(layout.tile_px);
    for (pos, tiles) |*p, tile| p.* = @as(@Vector(2, i32), tile) * tile_px;
    return pos;
}

// in half tiles, a diagonal step three
fn nearest_seed_tiles(
    seed: *const [world_grid.h][world_grid.w]bool,
    distance: *[world_grid.h][world_grid.w]u32,
) void {
    const inf = 2 * world_ground.far;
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
}

pub fn hash(x: u32, y: u32) u32 {
    var v = x *% 374761393 +% y *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

fn stands_higher(_: void, a: Builder.Stand, b: Builder.Stand) bool {
    return a.key < b.key;
}
