//! the meadows' spots near a point: seed fluff rises there by day, a firefly hovers by night

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");
const world_grid = @import("grid.zig");
const world_ground = @import("ground.zig");

const cell_tiles = 8;
const cell_px = cell_tiles * layout.tile_px;
// so many cells of 16 have one, where grass lies near water or a wood
const share = 9;
const near_tiles = 12;

pub const Spot = struct { at: [2]f32, seed: u32 };

pub const Ground = struct {
    surface: *const [world_grid.w * world_grid.h]world_ground.Surface,
    solid: *const world_grid.Tiles.Solid,
    near: *const [world_grid.w * world_grid.h]world_ground.Near,
};

/// a cell of the land has one spot at most, picked by its hash
pub const Iterator = struct {
    ground: Ground,
    first: [2]usize,
    end: [2]usize,
    x: usize,
    y: usize,

    /// px: every spot from `top_left` to `last`, and a few round them
    pub fn over(ground: Ground, top_left: [2]f32, last: [2]f32) Iterator {
        const first = cell_of(top_left);
        const until = cell_of(last);
        return .{
            .ground = ground,
            .first = first,
            .end = .{ until[0] + 1, until[1] + 1 },
            .x = first[0],
            .y = first[1],
        };
    }

    pub fn next(spots: *Iterator) ?Spot {
        while (spots.y < spots.end[1]) : ({
            spots.y += 1;
            spots.x = spots.first[0];
        }) {
            while (spots.x < spots.end[0]) {
                const x = spots.x;
                spots.x += 1;
                if (spot_in(spots.ground, x, spots.y)) |spot| return spot;
            }
        }
        return null;
    }
};

fn cell_of(at: [2]f32) [2]usize {
    var out: [2]usize = undefined;
    for (&out, at, [2]usize{ world_grid.w, world_grid.h }) |*one, px, tiles| {
        const most: f32 = @floatFromInt((tiles - 1) / cell_tiles);
        one.* = @intFromFloat(std.math.clamp(px / cell_px, 0, most));
    }
    return out;
}

fn spot_in(ground: Ground, cell_x: usize, cell_y: usize) ?Spot {
    const seed = shader_hash.scramble(@intCast(cell_x | cell_y << 16));
    if (seed & 15 >= share) return null;
    const x = cell_x * cell_tiles + (seed >> 4) % cell_tiles;
    const y = cell_y * cell_tiles + (seed >> 8) % cell_tiles;
    if (x >= world_grid.w or y >= world_grid.h) return null;
    const tile = y * world_grid.w + x;
    if (ground.surface[tile] != .grass or ground.solid.isSet(tile)) return null;
    const near = ground.near[tile];
    const damp = @min(
        near[@backingInt(world_ground.Place.forest)],
        near[@backingInt(world_ground.Place.water)],
    );
    if (damp > near_tiles) return null;
    return .{
        .at = .{ @floatFromInt(x * layout.tile_px), @floatFromInt(y * layout.tile_px) },
        .seed = seed,
    };
}
