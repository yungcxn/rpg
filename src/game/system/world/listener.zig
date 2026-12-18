//! what the ambience hears from the player's spot: nearest water or buzz, the forest's side, a hush

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const overworld = @import("../../overworld.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const entity_mob_kind = @import("../../entity/mob/kind.zig");
const WorldAmbienceHush = @import("../../world/ambience/Hush.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");

pub fn scared(hush: *const WorldAmbienceHush, at: @Vector(2, f32)) bool {
    const blast = comptime entity_mob_kind.table.get(.banger).blast.?;
    const hush_px = @as(f32, blast.hush) / engine_fixed.one;
    return hush.age < blast.hush_ticks and engine_vecmath.near(at, hush.at, hush_px);
}

pub fn forest_side(tile_x: usize, tile_y: usize) i8 {
    const to_side = @min(tile_x, world_grid.w - 1 - tile_x);
    const to_end = @min(tile_y, world_grid.h - 1 - tile_y);
    if (to_end <= to_side) return 0;
    return audio_sfx.pan_of(if (tile_x < world_grid.w / 2) -1000 else 1000);
}

test "the pond is heard from its nearest water tile, nothing without sources" {
    const t = std.testing;
    try t.expect(overworld.baked.water.len > 0);
    const first_water = overworld.baked.water[0];
    const from = @Vector(2, f32){ first_water[0] - 30, first_water[1] };
    const offset = engine_vecmath.nearest_offset(overworld.baked.water, from).?;
    try t.expect(offset[0] <= 30 and offset[0] > 0);
    try t.expectEqual(@as(?@Vector(2, f32), null), engine_vecmath.nearest_offset(&.{}, .{ 0, 0 }));
}
