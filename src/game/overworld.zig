//! the overworld (baked by tool/overworld.zig): its tile grids and the lists of what stands on it

// QUESTION: what is this solving that other world/map structs/files dont do?
//   it looks to short to have real meaning - reconcile this

const std = @import("std");
const world_grid = @import("world/grid.zig");
const air = @import("world/air.zig");
const meadow = @import("world/meadow.zig");
const baked = @import("overworld/baked.zig");
const blob = @import("blob");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");

/// the camera's corner over the map in whole px: centered on the target, clamped to the map,
/// centered when wider
pub fn camera(target: [2]i32, view: [2]i32) [2]i32 {
    const tile = layout.tile_px;
    const map_px = [2]i32{ world_grid.w * tile, world_grid.h * tile };
    var corner: [2]i32 = undefined;
    inline for (0..2) |i| {
        corner[i] = if (view[i] >= map_px[i])
            @divFloor(map_px[i] - view[i], 2)
        else
            std.math.clamp(target[i] - @divFloor(view[i], 2), 0, map_px[i] - view[i]);
    }

    return corner;
}

/// tool/overworld.zig runs it natively: the map at comptime cost 10 s of every game compile
pub const built: baked.Overworld = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk blob.read(baked.Overworld, @embedFile("overworld"), null) catch |e|
        @compileError("overworld.bin: " ++ @errorName(e) ++ ", rebuild tool/overworld.zig");
};

/// linked, never embedded: known at run time only
pub const grids: *const baked.Grids = @extern(*const baked.Grids, .{
    .name = baked.Grids.symbol,
    .visibility = .hidden,
});

pub fn map_image() draw.Image {
    return .{
        .w = world_grid.w,
        .h = world_grid.h,
        .texels = grids.texels(),
        .hash = built.map_hash,
    };
}

pub fn floor_image() draw.Image {
    return .{
        .w = world_grid.w,
        .h = world_grid.h,
        .texels = &grids.floor,
        .hash = built.floor_hash,
    };
}

pub fn air_land() air.Land {
    return .{
        .crowns = &grids.crowns,
        .ground = meadow_ground(),
    };
}

pub fn meadow_ground() meadow.Ground {
    return .{ .surface = &grids.surface, .solid = &grids.solid, .near = &grids.near };
}

test "the overworld read at comptime equals the blob read at run time, every field" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var bytes: []const u8 = @embedFile("overworld");
    _ = &bytes;
    try std.testing.expectEqualDeep(
        built,
        try blob.read(baked.Overworld, bytes, arena.allocator()),
    );
}

test {
    _ = @import("overworld/test_overworld.zig");
    _ = @import("overworld/test_spots.zig");
    _ = @import("overworld/hollows.zig");
    _ = @import("overworld/land_floor.zig");
    _ = @import("overworld/painted.zig");
}

/// the tile a whole px lies in, clamped onto the map
pub fn tile_index(at: [2]i32) usize {
    const col = std.math.clamp(tile_grid.tile_of(at[0]), 0, world_grid.w - 1);
    const row = std.math.clamp(tile_grid.tile_of(at[1]), 0, world_grid.h - 1);
    return @intCast(row * world_grid.w + col);
}

/// a tile's top left, px
pub fn tile_corner(index: usize) [2]f32 {
    return .{
        @floatFromInt(index % world_grid.w * layout.tile_px),
        @floatFromInt(index / world_grid.w * layout.tile_px),
    };
}
