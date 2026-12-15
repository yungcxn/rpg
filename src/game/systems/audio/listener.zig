//! what the ambience hears from where the player stands: the nearest water or buzz, the
// forest's side, a banger's hush

const std = @import("std");
const overworld = @import("../../overworld.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const fight_mob_turn = @import("../fight/mob_turn.zig");
const AudioHush = @import("../../audio/Hush.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const world_grid = @import("../../world/grid.zig");
const listener = @import("listener.zig");

pub fn scared(hush: *const AudioHush, at: @Vector(2, f32)) bool {
    const blast = fight_mob_turn.banger_blast;
    return hush.age < blast.hush_ticks and
        engine_vecmath.near(at, hush.at, blast.hush_px);
}

pub fn nearest(points: []const [2]f32, from: @Vector(2, f32)) ?@Vector(2, f32) {
    var best: ?@Vector(2, f32) = null;
    var best_distance: f32 = std.math.floatMax(f32);
    for (points) |point| {
        const offset = point - from;
        const distance = @reduce(.Add, offset * offset);
        if (distance < best_distance) {
            best_distance = distance;
            best = offset;
        }
    }
    return best;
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
    const offset = listener.nearest(overworld.baked.water, from).?;
    try t.expect(offset[0] <= 30 and offset[0] > 0);
    try t.expectEqual(@as(?@Vector(2, f32), null), listener.nearest(&.{}, .{ 0, 0 }));
}
