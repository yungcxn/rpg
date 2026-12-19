//! tests: the ground under the player: ledges, shallow water, rain soak

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../overworld.zig");
const lighting = @import("../../world/lighting.zig");
const weather = @import("../../world/weather.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");

test "a ledge: walking south hops down it, from below it is a wall" {
    const t = std.testing;
    var game = Game.init_plain();
    const ledge_index = std.mem.indexOfScalar(bool, &game_overworld.built.ledge, true).?;
    const lx: f32 = @floatFromInt(ledge_index % world_grid.w * layout.tile_px);
    const ly: f32 = @floatFromInt(ledge_index / world_grid.w * layout.tile_px);
    game.player.place(fixed.from_floats(.{ lx + 16, ly - 32 }));
    var hopped = false;
    for (0..40) |_| {
        game.step(test_util.press(.down));
        if (game.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and fixed.to_float(game.player.pos)[1] > ly);
    for (0..80) |_| game.step(test_util.press(.up));
    const feet_y: f32 = @floatFromInt(game.player.feet()[1]);
    try t.expect(feet_y >= ly + layout.tile_px);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var game = Game.init_plain();
    const shallow_index = std.mem.indexOfScalar(bool, &game_overworld.built.shallow, true).?;
    const sx: f32 = @floatFromInt(shallow_index % world_grid.w * layout.tile_px);
    const sy: f32 = @floatFromInt(shallow_index / world_grid.w * layout.tile_px);
    game.player.place(fixed.from_floats(.{ sx + 16, sy + 16 - 28 }));
    const start_x = fixed.to_float(game.player.pos)[0];
    for (0..10) |_| game.step(test_util.press(.right));
    const in_water = fixed.to_float(game.player.pos)[0] - start_x;
    game.player.place(fixed.from_px(game_overworld.built.spawn));
    const end_x = fixed.to_float(game.player.pos)[0];
    for (0..10) |_| game.step(test_util.press(.right));
    try t.expect(in_water < fixed.to_float(game.player.pos)[0] - end_x);
}

test "the ground soaks up in rain and dries slowly after" {
    const t = std.testing;
    var game = Game.init_plain();
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..700) |_| game.step(.empty);
    try t.expect(game.vitals.wetness > weather.wet_full * 95 / 100);
    game.weather_forced = .{};
    for (0..lighting.ticks_per_hour) |_| game.step(.empty);
    const wetness = game.vitals.wetness;
    try t.expect(wetness > weather.wet_full * 3 / 10 and wetness < weather.wet_full * 7 / 10);
    for (0..2 * lighting.ticks_per_hour) |_| game.step(.empty);
    try t.expectEqual(0, game.vitals.wetness);
}
