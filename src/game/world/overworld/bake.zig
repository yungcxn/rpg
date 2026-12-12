//! the builder's last step: the baked world, its distance fields and the tile hash

const std = @import("std");
const grid = @import("grid.zig");
const types = @import("types.zig");
const Builder = @import("Builder.zig");
const items = @import("../../items.zig");
const mob_types = @import("../../entities/mobs/types.zig");

const roads = @import("roads.zig");
const fields = @import("fields.zig");
const art_ground = @import("../../art/ground.zig");
const engine = @import("engine");
const interactables = @import("../../entities/interactables.zig");
const objects = @import("../../entities/objects.zig");
const terrain = @import("terrain.zig");

const puddle_every = 9;
pub const first_fill = 0.25;
const firefly_spots = [_][2]f32{
    .{ engine.grid.tile_pos(47), engine.grid.tile_pos(15) },
    .{ engine.grid.tile_pos(48), engine.grid.tile_pos(19) },
    .{ engine.grid.tile_pos(55), engine.grid.tile_pos(16) },
    .{ engine.grid.tile_pos(54), engine.grid.tile_pos(21) },
    .{ engine.grid.tile_pos(35), engine.grid.tile_pos(25) },
    .{ engine.grid.tile_pos(39), engine.grid.tile_pos(24) },
    .{ engine.grid.tile_pos(28), engine.grid.tile_pos(20) },
    .{ engine.grid.tile_pos(44), engine.grid.tile_pos(34) },
};

pub fn finish(
    b: *Builder,
    gpa: std.mem.Allocator,
    spawn: [2]i32,
    princess: [2]i32,
) !types.Overworld {
    fields.decorate(b);
    var out: types.Overworld = .{
        .cells = undefined,
        .solid = undefined,
        .cover = undefined,
        .props = undefined,
        .stamps = undefined,
        .houses = undefined,
        .spawn = .{ engine.grid.tile_pos(spawn[0]), engine.grid.tile_pos(spawn[1]) },
        .princess = .{ engine.grid.tile_pos(princess[0]), engine.grid.tile_pos(princess[1]) },
        .pickup_pos = undefined,
        .pickup_item = undefined,
        .heart_piece_pos = undefined,
        .water = undefined,
        .dummy = .{ engine.grid.tile_pos(b.dummy_at[0]), engine.grid.tile_pos(b.dummy_at[1]) },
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
    for (0..grid.h) |y| for (0..grid.w) |x| {
        out.surface[y * grid.w + x] = switch (b.kind[y][x]) {
            .grass => .grass,
            .path => .path,
            .sand => .sand,
        };
        if (b.wood[y][x]) out.surface[y * grid.w + x] = .wood;
    };
    var n_puddles: usize = 0;
    var puddle_pos: [grid.w * grid.h][2]f32 = undefined;
    var puddle_fill: [grid.w * grid.h]f32 = undefined;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const free = b.kind[y][x] == .path and !b.solid[y][x] and !b.wood[y][x] and
            b.over[y][x] == engine.cell.empty;
        const r = hash(@intCast(x), @as(u32, @intCast(y)) +% 991);
        if (!free or r % puddle_every != 0) continue;
        puddle_pos[n_puddles] = .{
            engine.grid.tile_pos(@intCast(x)),
            engine.grid.tile_pos(@intCast(y)),
        };
        puddle_fill[n_puddles] = first_fill + @as(f32, @floatFromInt(r / puddle_every % 100)) /
            100 * (1 - first_fill - 0.1);
        n_puddles += 1;
    };
    out.puddle_pos = try gpa.dupe([2]f32, puddle_pos[0..n_puddles]);
    out.puddle_fill = try gpa.dupe(f32, puddle_fill[0..n_puddles]);
    out.mob_homes = try gpa.dupe([2]f32, b.mob_at[0..b.n_mobs]);
    out.mob_kinds = try gpa.dupe(mob_types.Kind, b.mob_kind[0..b.n_mobs]);
    out.obj_pos = try gpa.dupe([2]f32, b.obj_pos[0..b.n_objs]);
    out.obj_kind = try gpa.dupe(objects.Object, b.obj_kind[0..b.n_objs]);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        out.ledge[y * grid.w + x] = b.ledge[y][x];
        out.shallow[y * grid.w + x] = b.shallow[y][x];
        out.tall[y * grid.w + x] = b.tall[y][x];
    };
    out.hazards = try gpa.dupe([4]f32, b.hazard[0..b.n_hazards]);
    out.interactable_pos = try gpa.dupe([2]f32, b.interactable_pos[0..b.n_interactables]);
    out.interactable_kind = try gpa.dupe(
        interactables.Interactable,
        b.interactable_kind[0..b.n_interactables],
    );
    out.interactable_arg = try gpa.dupe(u8, b.interactable_arg[0..b.n_interactables]);
    out.lamps = try gpa.dupe([2]f32, b.lamp[0..b.n_lamps]);
    out.buzz = try gpa.dupe([2]f32, b.buzz[0..b.n_buzz]);
    var n_water: usize = 0;
    var water: [grid.w * grid.h][2]f32 = undefined;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (b.over[y][x] != art_ground.water) continue;
        const half = engine.layout.tile_px / 2;
        water[n_water] = .{
            engine.grid.tile_pos(@intCast(x)) + half,
            engine.grid.tile_pos(@intCast(y)) + half,
        };
        n_water += 1;
    };
    out.water = try gpa.dupe([2]f32, water[0..n_water]);
    out.pickup_pos = try tile_positions(gpa, b.pickup_tile[0..b.n_pickups]);
    out.pickup_item = try gpa.dupe(items.Id, b.pickup_item[0..b.n_pickups]);
    out.heart_piece_pos = try tile_positions(gpa, b.heart_piece_tile[0..b.n_heart_pieces]);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        out.cells[y * grid.w + x] = .{
            roads.ground_cell(b, @intCast(x), @intCast(y)),
            b.over[y][x],
        };
        out.solid[y * grid.w + x] = b.solid[y][x];
        const pond = b.over[y][x] == art_ground.water;
        out.cover[y * grid.w + x] = b.solid[y][x] and !b.low[y][x] and !pond;
    };
    const sorted = try gpa.dupe(engine.layout.Sprite, b.props[0..b.n_props]);
    engine.cull.sort_by_bottom(sorted);
    out.props = sorted;
    // a tree group counts as one 2x4 tree per two columns, standing on the group's foot row
    var trees: std.ArrayList([2]f32) = .empty;
    for (sorted) |s| if (s.cell == art_ground.props.tree or is_ramp_tree(s.cell)) {
        const size: engine.layout.Size = @bitCast(s.size);
        const foot = @as(f32, @floatFromInt(@as(i32, size.h) - 4)) * engine.layout.tile_px;
        for (0..@max(1, size.w / 2)) |i| {
            try trees.append(
                gpa,
                .{ s.x + @as(f32, @floatFromInt(2 * i)) * engine.layout.tile_px, s.y + foot },
            );
        }
    };
    out.trees = trees.items;
    out.stamps = try gpa.dupe(types.Placed, b.placed[0..b.n_placed]);
    out.houses = try gpa.dupe(types.PlacedHouse, b.houses[0..b.n_houses]);
    var seeds: [types.places][grid.h][grid.w]bool = undefined;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const edge = @min(@min(x, y), @min(grid.w - 1 - x, grid.h - 1 - y));
        seeds[@backingInt(types.Place.forest)][y][x] = edge < grid.forest_band;
        seeds[@backingInt(types.Place.water)][y][x] = b.over[y][x] == art_ground.water or
            b.shallow[y][x];
    };
    seeds[@backingInt(types.Place.cliff)] = b.cliff;
    seeds[@backingInt(types.Place.relic)] = b.relic;
    for (&seeds, 0..) |*seed, p| {
        const d = nearest_seed_tiles(seed);
        for (0..grid.w * grid.h) |i| out.near[i][p] = d[i];
    }
    return out;
}

fn tile_positions(gpa: std.mem.Allocator, tiles: []const [2]i32) ![]const [2]f32 {
    const pos = try gpa.alloc([2]f32, tiles.len);
    for (pos, tiles) |*p, t| p.* = .{ engine.grid.tile_pos(t[0]), engine.grid.tile_pos(t[1]) };
    return pos;
}

pub fn nearest_seed_tiles(seed: *const [grid.h][grid.w]bool) [grid.w * grid.h]u8 {
    const inf = 2 * types.far;
    var d: [grid.h][grid.w]u32 = undefined;
    for (0..grid.h) |y| for (0..grid.w) |x| {
        d[y][x] = if (seed[y][x]) 0 else inf;
    };
    for (0..grid.h) |y| for (0..grid.w) |x| {
        var v = d[y][x];
        if (x > 0) v = @min(v, d[y][x - 1] + 2);
        if (y > 0) {
            v = @min(v, d[y - 1][x] + 2);
            if (x > 0) v = @min(v, d[y - 1][x - 1] + 3);
            if (x + 1 < grid.w) v = @min(v, d[y - 1][x + 1] + 3);
        }
        d[y][x] = v;
    };
    var y: usize = grid.h;
    while (y > 0) {
        y -= 1;
        var x: usize = grid.w;
        while (x > 0) {
            x -= 1;
            var v = d[y][x];
            if (x + 1 < grid.w) v = @min(v, d[y][x + 1] + 2);
            if (y + 1 < grid.h) {
                v = @min(v, d[y + 1][x] + 2);
                if (x + 1 < grid.w) v = @min(v, d[y + 1][x + 1] + 3);
                if (x > 0) v = @min(v, d[y + 1][x - 1] + 3);
            }
            d[y][x] = v;
        }
    }
    var out: [grid.w * grid.h]u8 = undefined;
    for (0..grid.h) |yy| for (0..grid.w) |x| {
        out[yy * grid.w + x] = @intCast(@min(types.far, (d[yy][x] + 1) / 2));
    };
    return out;
}

pub fn hash(x: u32, y: u32) u32 {
    var v = x *% 374761393 +% y *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

fn is_ramp_tree(c: u32) bool {
    for (art_ground.flora.trees.values) |t| if (t == c) return true;
    for (art_ground.flora.forest_trees) |t| if (t == c) return true;
    return false;
}
