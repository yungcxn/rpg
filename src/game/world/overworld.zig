//! the overworld (baked by tools/overworld.zig): gpu map cells, collision grid and y sorted props

const std = @import("std");
const grid = @import("overworld/grid.zig");
const types = @import("overworld/types.zig");
const terrain = @import("overworld/terrain.zig");
const bake = @import("overworld/bake.zig");
const map = @import("overworld/map.zig");
const blob = @import("blob");
const interactables = @import("../entities/interactables.zig");
const objects = @import("../entities/objects.zig");
pub const first_fill = bake.first_fill;

pub const w = grid.w;
pub const h = grid.h;
pub const forest_band = grid.forest_band;
pub const Solid = grid.Solid;
pub const first_solid_in = grid.first_solid_in;
pub const is_solid_in = grid.is_solid_in;
pub const tile_of = grid.tile_of;
pub const Overworld = types.Overworld;
pub const Placed = types.Placed;
pub const PlacedHouse = types.PlacedHouse;
pub const Interactable = interactables.Interactable;
pub const Surface = types.Surface;
pub const Place = types.Place;
pub const Object = objects.Object;
pub const Near = types.Near;
pub const places = types.places;
pub const far = types.far;
pub const max_pickups = types.max_pickups;
pub const max_heart_pieces = types.max_heart_pieces;
pub const max_interactables = interactables.max;
pub const max_objects = objects.max;
pub const lamp_height = types.lamp_height;
pub const max_houses = types.max_houses;
pub const interactable_foot = interactables.foot;
pub const max_blocks = terrain.max_blocks;
pub const terrain_blocks = terrain.terrain_blocks;
pub const bottom = terrain.bottom;

/// the camera over the map: centered on the target, clamped to the map, centered when wider
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const map_px = [2]f32{ w * grid.tile_px, h * grid.tile_px };
    var cam: [2]f32 = undefined;
    inline for (0..2) |i| {
        cam[i] = if (view[i] >= map_px[i])
            (map_px[i] - view[i]) / 2
        else
            std.math.clamp(target[i] - view[i] / 2, 0, map_px[i] - view[i]);
    }

    return cam;
}

/// tools/overworld.zig runs it natively: the map at comptime cost 10 s of every game compile
pub const build = map.build;

pub const baked: Overworld = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk blob.read(Overworld, @embedFile("overworld"), null) catch |e|
        @compileError("overworld.bin: " ++ @errorName(e) ++ ", rebuild tools/overworld.zig");
};

test "the overworld read at comptime equals the blob read at run time, every field" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var bytes: []const u8 = @embedFile("overworld");
    _ = &bytes;
    try std.testing.expectEqualDeep(baked, try blob.read(Overworld, bytes, arena.allocator()));
}

test {
    _ = @import("overworld/test_overworld.zig");
}

/// the map tile under a world point, clamped onto the map
pub fn tile_index(p: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(p[0], 0) / grid.tile_px);
    const ty: usize = @intFromFloat(@max(p[1], 0) / grid.tile_px);
    const row: usize = @min(ty, h - 1);
    const col: usize = @min(tx, w - 1);
    return row * w + col;
}
