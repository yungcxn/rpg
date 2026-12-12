//! tests: the ground under the player: ledges, shallow water, rain soak

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const lighting = @import("../../world/lighting.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const grid = @import("../../world/overworld/grid.zig");

test "a ledge: walking south hops down it, from below it is a wall" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const li = std.mem.indexOfScalar(bool, &g.overworld.ledge, true).?;
    const lx: f32 = @floatFromInt(li % grid.w * engine.layout.tile_px);
    const ly: f32 = @floatFromInt(li / grid.w * engine.layout.tile_px);
    g.player.place(.{ lx + 16, ly - 32 });
    var hopped = false;
    for (0..40) |_| {
        g.step(test_util.press(.down));
        if (g.sounds.contains(.hop)) hopped = true;
    }
    try t.expect(hopped and g.player.pos[1] > ly);
    for (0..80) |_| g.step(test_util.press(.up));
    try t.expect(g.player.feet()[1] >= ly + engine.layout.tile_px - 0.01);
}

test "shallow water slows the player down" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    const si = std.mem.indexOfScalar(bool, &g.overworld.shallow, true).?;
    const sx: f32 = @floatFromInt(si % grid.w * engine.layout.tile_px);
    const sy: f32 = @floatFromInt(si / grid.w * engine.layout.tile_px);
    g.player.place(.{ sx + 16, sy + 16 - 28 });
    const x0 = g.player.pos[0];
    for (0..10) |_| g.step(test_util.press(.right));
    const in_water = g.player.pos[0] - x0;
    g.player.place(g.overworld.spawn);
    const x1 = g.player.pos[0];
    for (0..10) |_| g.step(test_util.press(.right));
    try t.expect(in_water < g.player.pos[0] - x1);
}

test "the ground soaks up in rain and dries slowly after" {
    const t = std.testing;
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    for (0..700) |_| g.step(.empty);
    try t.expect(g.vitals.wetness > 0.95);
    g.weather_forced = .{};
    for (0..lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expect(g.vitals.wetness > 0.3 and g.vitals.wetness < 0.7);
    for (0..2 * lighting.ticks_per_hour) |_| g.step(.empty);
    try t.expectEqual(@as(f32, 0), g.vitals.wetness);
}
