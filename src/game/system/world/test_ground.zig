//! tests: the ground under the player: ledges, shallow water, rain soak

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const overworld = @import("../../overworld.zig");
const world_lighting = @import("../../world/lighting.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");

test "a ledge: walking south hops down it, from below it is a wall" {
    const t = std.testing;
    var game = Game.init_plain();
    const ledge_index = std.mem.indexOfScalar(bool, &overworld.baked.ledge, true).?;
    const lx: f32 = @floatFromInt(ledge_index % world_grid.w * engine_shader_layout.tile_px);
    const ly: f32 = @floatFromInt(ledge_index / world_grid.w * engine_shader_layout.tile_px);
    game.player.place(engine_fixed.from_floats(.{ lx + 16, ly - 32 }));
    var hopped = false;
    for (0..40) |_| {
        game.step(test_util.press(.down));
        if (game.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and engine_fixed.to_float(game.player.pos)[1] > ly);
    for (0..80) |_| game.step(test_util.press(.up));
    const feet_y: f32 = @floatFromInt(game.player.feet()[1]);
    try t.expect(feet_y >= ly + engine_shader_layout.tile_px);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var game = Game.init_plain();
    const shallow_index = std.mem.indexOfScalar(bool, &overworld.baked.shallow, true).?;
    const sx: f32 = @floatFromInt(shallow_index % world_grid.w * engine_shader_layout.tile_px);
    const sy: f32 = @floatFromInt(shallow_index / world_grid.w * engine_shader_layout.tile_px);
    game.player.place(engine_fixed.from_floats(.{ sx + 16, sy + 16 - 28 }));
    const start_x = engine_fixed.to_float(game.player.pos)[0];
    for (0..10) |_| game.step(test_util.press(.right));
    const in_water = engine_fixed.to_float(game.player.pos)[0] - start_x;
    game.player.place(overworld.baked.spawn);
    const end_x = engine_fixed.to_float(game.player.pos)[0];
    for (0..10) |_| game.step(test_util.press(.right));
    try t.expect(in_water < engine_fixed.to_float(game.player.pos)[0] - end_x);
}

test "the ground soaks up in rain and dries slowly after" {
    const t = std.testing;
    var game = Game.init_plain();
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..700) |_| game.step(.empty);
    try t.expect(game.vitals.wetness > 0.95);
    game.weather_forced = .{};
    for (0..world_lighting.ticks_per_hour) |_| game.step(.empty);
    try t.expect(game.vitals.wetness > 0.3 and game.vitals.wetness < 0.7);
    for (0..2 * world_lighting.ticks_per_hour) |_| game.step(.empty);
    try t.expectEqual(@as(f32, 0), game.vitals.wetness);
}
