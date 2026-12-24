//! what the ambience hears from the player's spot: nearest water or buzz, the forest's side, a hush

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const mob_kind = @import("../../entity/mob/kind.zig");
const ambience = @import("../../world/ambience.zig");
const ambience_bed = @import("../../world/ambience/bed.zig");
const Hush = @import("../../world/ambience/Hush.zig");
const vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");
const tile_grid = @import("engine:tile/grid.zig");
const layout = @import("engine:shader/layout.zig");

pub fn scared(hush: *const Hush, at: @Vector(2, i32)) bool {
    const blast = comptime mob_kind.table.get(.banger).blast.?;
    return hush.age < blast.hush_ticks and fixed.within(at, hush.at, blast.hush);
}

// tiles off the player: one past the farthest water is heard
const water_reach = 1 + @max(
    ambience_bed.water_bed_heard,
    std.math.divCeil(comptime_int, ambience.water_heard, layout.tile_px) catch unreachable,
);

pub fn nearest_water(ear: @Vector(2, f32)) ?@Vector(2, f32) {
    return world_grid.Tiles.nearest_in(&game_overworld.grids.water, ear, water_reach);
}

pub fn forest_side(tile_x: usize, tile_y: usize) i8 {
    const to_side = @min(tile_x, world_grid.w - 1 - tile_x);
    const to_end = @min(tile_y, world_grid.h - 1 - tile_y);
    if (to_end <= to_side) return 0;
    return audio_sfx.pan_of(if (tile_x < world_grid.w / 2) -1000 else 1000);
}

test "the pond is heard from its nearest water tile, nothing without sources" {
    const t = std.testing;
    const first: i32 = @intCast(game_overworld.grids.water.next_set(0).?);
    const middle = @Vector(2, f32){
        tile_grid.tile_pos(@mod(first, world_grid.w)) + layout.tile_px / 2,
        tile_grid.tile_pos(@divFloor(first, world_grid.w)) + layout.tile_px / 2,
    };
    const offset = nearest_water(middle - @Vector(2, f32){ 30, 0 }).?;
    try t.expect(offset[0] <= 30 and offset[0] > 0);
    try t.expectEqual(@as(?@Vector(2, f32), null), vecmath.nearest_offset(&.{}, .{ 0, 0 }));
}
