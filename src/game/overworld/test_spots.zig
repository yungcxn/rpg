//! places of the map its tests stand on, found by what lies there: a map edit moves them along

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const game_overworld = @import("../overworld.zig");
const world_grid = @import("../world/grid.zig");
const world_ground = @import("../world/ground.zig");

/// px, the foot of the first tree that stands alone, and of the last
pub fn lone_trees() [2][2]f32 {
    const crowns = &game_overworld.grids.crowns;
    const first = crowns.next_set(0).?;
    var last = first;
    while (crowns.next_set(last + 1)) |i| last = i;
    return .{ px_of(first), px_of(last) };
}

/// px, open grass as far from every tree as the map knows
pub fn treeless() [2]f32 {
    const grids = game_overworld.grids;
    var best: usize = 0;
    var most: u8 = 0;
    for (grids.near, grids.surface, 0..) |near, surface, i| {
        const apart = near[@backingInt(world_ground.Place.forest)];
        if (surface != .grass or grids.solid.isSet(i) or apart <= most) continue;
        most = apart;
        best = i;
    }
    return px_of(best);
}

fn px_of(i: usize) [2]f32 {
    const tile = [2]usize{ i % world_grid.w, i / world_grid.w };
    return .{ @floatFromInt(tile[0] * layout.tile_px), @floatFromInt(tile[1] * layout.tile_px) };
}

test "the lone trees are two, the treeless spot is far from both" {
    const trees = lone_trees();
    try std.testing.expect(!std.meta.eql(trees[0], trees[1]));
    const bare = treeless();
    for (trees) |tree| {
        const apart = @max(@abs(tree[0] - bare[0]), @abs(tree[1] - bare[1]));
        try std.testing.expect(apart > 10 * layout.tile_px);
    }
}
