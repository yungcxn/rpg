//! the overworld (baked by tools/overworld.zig): gpu map cells, collision grid and y sorted props

const std = @import("std");
const world_grid = @import("world/grid.zig");
const overworld_types = @import("overworld/types.zig");
const blob = @import("blob");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

/// the camera over the map: centered on the target, clamped to the map, centered when wider
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const tile = engine_shaders_layout.tile_px;
    const map_px = [2]f32{ world_grid.w * tile, world_grid.h * tile };
    var corner: [2]f32 = undefined;
    inline for (0..2) |i| {
        corner[i] = if (view[i] >= map_px[i])
            (map_px[i] - view[i]) / 2
        else
            std.math.clamp(target[i] - view[i] / 2, 0, map_px[i] - view[i]);
    }

    return corner;
}

/// tools/overworld.zig runs it natively: the map at comptime cost 10 s of every game compile
pub const baked: overworld_types.Overworld = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk blob.read(overworld_types.Overworld, @embedFile("overworld"), null) catch |e|
        @compileError("overworld.bin: " ++ @errorName(e) ++ ", rebuild tools/overworld.zig");
};

test "the overworld read at comptime equals the blob read at run time, every field" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var bytes: []const u8 = @embedFile("overworld");
    _ = &bytes;
    try std.testing.expectEqualDeep(
        baked,
        try blob.read(overworld_types.Overworld, bytes, arena.allocator()),
    );
}

test {
    _ = @import("overworld/test_overworld.zig");
}

/// the map tile under a world point, clamped onto the map
pub fn tile_index(pos: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(pos[0], 0) / engine_shaders_layout.tile_px);
    const ty: usize = @intFromFloat(@max(pos[1], 0) / engine_shaders_layout.tile_px);
    const row: usize = @min(ty, world_grid.h - 1);
    const col: usize = @min(tx, world_grid.w - 1);
    return row * world_grid.w + col;
}
