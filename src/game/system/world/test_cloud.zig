//! tests: the clouds in play: who smells, who is smoked, chaff on a lock, the sources

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../../input/control.zig");
const t = std.testing;
const game_overworld = @import("../../overworld.zig");
const Clouds = @import("../../world/Clouds.zig");
const Game = @import("../../Game.zig");
const system_world_cloud = @import("cloud.zig");
const test_util = @import("../test_util.zig");
const world_grid = @import("../../world/grid.zig");
const wind = @import("engine:shader/wind.zig");
// a tile of tall plants with open ground round it
fn tall_tile() @Vector(2, f32) {
    const grids = game_overworld.grids;
    for (grids.tall, 0..) |plant, i| if (plant != .none and !grids.cover.isSet(i)) {
        const tx: f32 = @floatFromInt(i % world_grid.w);
        const ty: f32 = @floatFromInt(i / world_grid.w);
        return .{ tx * 16 + 8, ty * 16 + 8 };
    };
    unreachable;
}

test "the Hedgecutter through tall plants throws chaff and a whisk; other blades do not" {
    const at = tall_tile();
    const corner: @Vector(2, i32) = @intFromFloat(at);
    const box = [4]i32{ corner[0] - 4, corner[1] - 4, 8, 8 };
    var game = Game.init_plain();
    game.clouds.follow(at);
    game.player.weapon = .bridgebreaker;
    system_world_cloud.cut(game.make_scene(), box);
    try t.expectEqual(@as(u4, 0), game.clouds.density_at(.chaff, at));
    game.player.weapon = .hedgecutter;
    system_world_cloud.cut(game.make_scene(), box);
    try t.expect(game.clouds.density_at(.chaff, at) >= Clouds.chaffed_at);
    try t.expect(game.sounds.contains(.chaff_whisk));
}

test "every body breathes: scent under the player, musk under a nose, none under a mob" {
    var game = Game.init_plain();
    game.weather_forced = .{};
    // in the herd's window, too far off for a fight
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 0, 14 * layout.tile_px }));
    for (0..wind.wind_ticks * 4) |_| game.step(.empty);
    const feet = fixed.to_float(game.player.feet_middle());
    try t.expect(game.clouds.density_at(.scent, feet) > 0);
    var nosed: usize = 0;
    for (0..game.mobs.n) |i| {
        const nose = game.mobs.row(i).senses.nose;
        const musk = game.clouds.density_at(.musk, fixed.to_float(game.mobs.feet(i)));
        if (nose) nosed += @intFromBool(musk > 0) else try t.expectEqual(@as(u4, 0), musk);
    }
    try t.expect(nosed > 0);
}

const Step = struct { reach: f32, mist: u4 };

// how far a vampire's mist step carries it with the stick `dir` in a windy spell, the mist
// it leaves
fn mist_step(dir: input_control.Action, start: u32) Step {
    var game = Game.init_plain();
    game.weather_forced = .{ .kind = .windy, .strength = 1 };
    game.player.form = .vampire;
    game.tick = start;
    game.player.place(fixed.from_floats(open_spot()));
    const was = fixed.to_float(game.player.feet_middle());
    var acts = test_util.press(.roll);
    acts.insert(dir);
    game.step(acts);
    var mist: u4 = 0;
    while (game.player.mode == .roll) {
        const feet = fixed.to_float(game.player.feet_middle());
        mist = @max(mist, game.clouds.density_at(.mist, feet));
        game.step(test_util.press(dir));
    }
    const feet = fixed.to_float(game.player.feet_middle());
    return .{ .reach = @abs(feet[0] - was[0]), .mist = mist };
}

// the middle of a run of 16 open tiles in a row
fn open_spot() @Vector(2, f32) {
    const grids = game_overworld.grids;
    for (8..world_grid.h - 8) |tile_y| {
        var run: usize = 0;
        for (8..world_grid.w - 8) |tile_x| {
            run = if (grids.solid.isSet(tile_y * world_grid.w + tile_x)) 0 else run + 1;
            if (run == 16) return .{ @floatFromInt((tile_x - 8) * 16), @floatFromInt(tile_y * 16) };
        }
    }
    unreachable;
}

test "the mist step rides the wind: far downwind (west), short upwind, and leaves mist" {
    var west: f32 = 0;
    var east: f32 = 0;
    for (0..12) |k| {
        const start: u32 = @intCast(k * 641);
        const to_west = mist_step(.left, start);
        const to_east = mist_step(.right, start);
        try t.expect(to_west.mist > 0 and to_east.mist > 0);
        west += to_west.reach;
        east += to_east.reach;
    }
    try t.expect(west > east * 1.15);
}

test "the bang blows its cone clear and leaves a dust front at its far edge" {
    var game = Game.init_plain();
    const i = for (0..game.mobs.n) |k| {
        if (game.mobs.kind[k] == .banger) break k;
    } else return error.NoBanger;
    const middle = fixed.to_float(game.mobs.middle(i));
    const cone = fixed.to_float(game.mobs.blasters.cone(i));
    const inside = @Vector(2, f32){ middle[0] + cone[0] * 32, middle[1] + cone[1] * 32 };
    game.clouds.follow(inside);
    system_world_cloud.puff(&game.clouds, .smoke, inside, Clouds.most);
    try t.expect(game.clouds.density_at(.smoke, inside) > 0);
    system_world_cloud.bang(game.make_scene(), i);
    try t.expectEqual(@as(u4, 0), game.clouds.density_at(.smoke, inside));
    const depth = fixed.float_of(game.mobs.row(i).blast.?.depth);
    const front = @Vector(2, f32){
        middle[0] + cone[0] * (depth + 8),
        middle[1] + cone[1] * (depth + 8),
    };
    try t.expect(game.clouds.density_at(.dust, front) > 0);
}
