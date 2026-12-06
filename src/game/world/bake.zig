//! the builder's last step: the baked world, its distance fields and the tile hash

const art = @import("../art.zig");
const grid = @import("grid.zig");
const types = @import("types.zig");
const Builder = @import("Builder.zig");

const w = grid.w;
const h = grid.h;
const tile_px = grid.tile_px;
const tile_pos = grid.tile_pos;
const forest_band = grid.forest_band;
const World = types.World;
const far = types.far;
const sort_by_bottom = @import("terrain.zig").sort_by_bottom;
const places = types.places;
const Place = types.Place;
const roads = @import("roads.zig");
const fields = @import("fields.zig");

const puddle_every = 9;
pub const first_fill = 0.25;
const firefly_spots = [_][2]f32{
    .{ tile_pos(47), tile_pos(15) },
    .{ tile_pos(48), tile_pos(19) },
    .{ tile_pos(55), tile_pos(16) },
    .{ tile_pos(54), tile_pos(21) },
    .{ tile_pos(35), tile_pos(25) },
    .{ tile_pos(39), tile_pos(24) },
    .{ tile_pos(28), tile_pos(20) },
    .{ tile_pos(44), tile_pos(34) },
};

pub fn finish(b: *Builder, spawn: [2]i32, princess: [2]i32) World {
    fields.decorate(b);
    var out: World = .{
        .cells = undefined,
        .solid = undefined,
        .cover = undefined,
        .props = undefined,
        .stamps = undefined,
        .houses = undefined,
        .spawn = .{ tile_pos(spawn[0]), tile_pos(spawn[1]) },
        .princess = .{ tile_pos(princess[0]), tile_pos(princess[1]) },
        .pickup_pos = undefined,
        .pickup_item = undefined,
        .heart_piece_pos = undefined,
        .water = undefined,
        .dummy = .{ tile_pos(b.dummy_at[0]), tile_pos(b.dummy_at[1]) },
        .robot_homes = undefined,
        .robot_kinds = undefined,
        .puddle_pos = undefined,
        .puddle_fill = undefined,
        .hazards = undefined,
        .thing_pos = undefined,
        .thing_kind = undefined,
        .thing_arg = undefined,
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
    for (0..h) |y| for (0..w) |x| {
        out.surface[y * w + x] = switch (b.kind[y][x]) {
            .grass => .grass,
            .path => .path,
            .sand => .sand,
        };
        if (b.wood[y][x]) out.surface[y * w + x] = .wood;
    };
    var n_puddles: usize = 0;
    var puddle_pos: [w * h][2]f32 = undefined;
    var puddle_fill: [w * h]f32 = undefined;
    for (0..h) |y| for (0..w) |x| {
        const free = b.kind[y][x] == .path and !b.solid[y][x] and !b.wood[y][x] and
            b.over[y][x] == art.empty;
        const r = hash(@intCast(x), @as(u32, @intCast(y)) +% 991);
        if (!free or r % puddle_every != 0) continue;
        puddle_pos[n_puddles] = .{ tile_pos(@intCast(x)), tile_pos(@intCast(y)) };
        puddle_fill[n_puddles] = first_fill + @as(f32, @floatFromInt(r / puddle_every % 100)) /
            100 * (1 - first_fill - 0.1);
        n_puddles += 1;
    };
    const pp = puddle_pos[0..n_puddles].*;
    const pf = puddle_fill[0..n_puddles].*;
    out.puddle_pos = &pp;
    out.puddle_fill = &pf;
    const robot_homes = b.robot_at[0..b.n_robots].*;
    const robot_kinds = b.robot_kind[0..b.n_robots].*;
    out.robot_homes = &robot_homes;
    out.robot_kinds = &robot_kinds;
    const op = b.obj_pos[0..b.n_objs].*;
    const ok = b.obj_kind[0..b.n_objs].*;
    out.obj_pos = &op;
    out.obj_kind = &ok;
    for (0..h) |y| for (0..w) |x| {
        out.ledge[y * w + x] = b.ledge[y][x];
        out.shallow[y * w + x] = b.shallow[y][x];
        out.tall[y * w + x] = b.tall[y][x];
    };
    const hazards = b.hazard[0..b.n_hazards].*;
    out.hazards = &hazards;
    const tp = b.thing_pos[0..b.n_things].*;
    const tk = b.thing_kind[0..b.n_things].*;
    const ta = b.thing_arg[0..b.n_things].*;
    out.thing_pos = &tp;
    out.thing_kind = &tk;
    out.thing_arg = &ta;
    const lamps = b.lamp[0..b.n_lamps].*;
    out.lamps = &lamps;
    const buzz = b.buzz[0..b.n_buzz].*;
    out.buzz = &buzz;
    var n_water: usize = 0;
    var water: [w * h][2]f32 = undefined;
    for (0..h) |y| for (0..w) |x| {
        if (b.over[y][x] != art.ground.water) continue;
        const half = tile_px / 2;
        water[n_water] = .{ tile_pos(@intCast(x)) + half, tile_pos(@intCast(y)) + half };
        n_water += 1;
    };
    const water_const = water[0..n_water].*;
    out.water = &water_const;
    var pos: [b.n_pickups][2]f32 = undefined;
    for (&pos, b.pickup_tile[0..b.n_pickups]) |*p, t| p.* = .{ tile_pos(t[0]), tile_pos(t[1]) };
    const pos_const = pos;
    const item_const = b.pickup_item[0..b.n_pickups].*;
    out.pickup_pos = &pos_const;
    out.pickup_item = &item_const;
    var piece_pos: [b.n_heart_pieces][2]f32 = undefined;
    for (&piece_pos, b.heart_piece_tile[0..b.n_heart_pieces]) |*p, t| {
        p.* = .{ tile_pos(t[0]), tile_pos(t[1]) };
    }
    const piece_const = piece_pos;
    out.heart_piece_pos = &piece_const;
    for (0..h) |y| for (0..w) |x| {
        out.cells[y * w + x] = .{ roads.ground_cell(b, @intCast(x), @intCast(y)), b.over[y][x] };
        out.solid[y * w + x] = b.solid[y][x];
        const pond = b.over[y][x] == art.ground.water;
        out.cover[y * w + x] = b.solid[y][x] and !b.low[y][x] and !pond;
    };
    const sorted = sort_by_bottom(b.props[0..b.n_props].*);
    out.props = &sorted;
    var tree_at: [sorted.len][2]f32 = undefined;
    var n_trees: usize = 0;
    for (sorted) |s| if (s.cell == art.props.tree or is_ramp_tree(s.cell)) {
        tree_at[n_trees] = .{ s.x, s.y };
        n_trees += 1;
    };
    const trees = tree_at[0..n_trees].*;
    out.trees = &trees;
    const stamps = b.stamps[0..b.n_stamps].*;
    out.stamps = &stamps;
    const houses = b.houses[0..b.n_houses].*;
    out.houses = &houses;
    var seeds: [places][h][w]bool = undefined;
    for (0..h) |y| for (0..w) |x| {
        const edge = @min(@min(x, y), @min(w - 1 - x, h - 1 - y));
        seeds[@backingInt(Place.forest)][y][x] = edge < forest_band;
        seeds[@backingInt(Place.water)][y][x] = b.over[y][x] == art.ground.water or
            b.shallow[y][x];
    };
    seeds[@backingInt(Place.cliff)] = b.cliff;
    seeds[@backingInt(Place.relic)] = b.relic;
    for (&seeds, 0..) |*seed, p| {
        const d = nearest_seed_tiles(seed);
        for (0..w * h) |i| out.near[i][p] = d[i];
    }
    return out;
}

pub fn nearest_seed_tiles(seed: *const [h][w]bool) [w * h]u8 {
    const inf = 2 * far;
    var d: [h][w]u32 = undefined;
    for (0..h) |y| for (0..w) |x| {
        d[y][x] = if (seed[y][x]) 0 else inf;
    };
    for (0..h) |y| for (0..w) |x| {
        var v = d[y][x];
        if (x > 0) v = @min(v, d[y][x - 1] + 2);
        if (y > 0) {
            v = @min(v, d[y - 1][x] + 2);
            if (x > 0) v = @min(v, d[y - 1][x - 1] + 3);
            if (x + 1 < w) v = @min(v, d[y - 1][x + 1] + 3);
        }
        d[y][x] = v;
    };
    var y: usize = h;
    while (y > 0) {
        y -= 1;
        var x: usize = w;
        while (x > 0) {
            x -= 1;
            var v = d[y][x];
            if (x + 1 < w) v = @min(v, d[y][x + 1] + 2);
            if (y + 1 < h) {
                v = @min(v, d[y + 1][x] + 2);
                if (x + 1 < w) v = @min(v, d[y + 1][x + 1] + 3);
                if (x > 0) v = @min(v, d[y + 1][x - 1] + 3);
            }
            d[y][x] = v;
        }
    }
    var out: [w * h]u8 = undefined;
    for (0..h) |yy| for (0..w) |x| {
        out[yy * w + x] = @intCast(@min(far, (d[yy][x] + 1) / 2));
    };
    return out;
}

pub fn hash(x: u32, y: u32) u32 {
    var v = x *% 374761393 +% y *% 668265263;
    v = (v ^ (v >> 13)) *% 1274126177;
    return v ^ (v >> 16);
}

fn is_ramp_tree(c: u32) bool {
    for (art.flora.trees.values) |t| if (t == c) return true;
    for (art.flora.forest_trees) |t| if (t == c) return true;
    return false;
}
