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
const engine = @import("engine");

/// the camera over the map: centered on the target, clamped to the map, centered when wider
pub fn camera(target: [2]f32, view: [2]f32) [2]f32 {
    const map_px = [2]f32{ grid.w * engine.layout.tile_px, grid.h * engine.layout.tile_px };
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
pub const baked: types.Overworld = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk blob.read(types.Overworld, @embedFile("overworld"), null) catch |e|
        @compileError("overworld.bin: " ++ @errorName(e) ++ ", rebuild tools/overworld.zig");
};

test "the overworld read at comptime equals the blob read at run time, every field" {
    var arena = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena.deinit();
    var bytes: []const u8 = @embedFile("overworld");
    _ = &bytes;
    try std.testing.expectEqualDeep(
        baked,
        try blob.read(types.Overworld, bytes, arena.allocator()),
    );
}

test {
    _ = @import("overworld/test_overworld.zig");
}

/// the map tile under a world point, clamped onto the map
pub fn tile_index(p: [2]f32) usize {
    const tx: usize = @intFromFloat(@max(p[0], 0) / engine.layout.tile_px);
    const ty: usize = @intFromFloat(@max(p[1], 0) / engine.layout.tile_px);
    const row: usize = @min(ty, grid.h - 1);
    const col: usize = @min(tx, grid.w - 1);
    return row * grid.w + col;
}
