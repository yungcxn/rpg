//! tests: who sees the werewolf fell a foe is afraid, who can not is not

const std = @import("std");
const t = std.testing;
const Game = @import("../../../Game.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const world_grid = @import("../../../world/grid.zig");
const test_util = @import("../../test_util.zig");
const test_wheel = @import("../../weapon/test_wheel.zig");

const cover = &game_overworld.grids.cover;

fn wolf_among(level: u2) Game {
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.skilltree.owned.setPresent(.scariness_2, level >= 2);
    game.skilltree.owned.setPresent(.scariness_3, level >= 3);
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    test_wheel.placed(&game, .crab, 4, .{ .{ 40, 0 }, .{ 70, 20 }, .{ -20, 0 }, .{ 126, -40 } });
    game.step(.empty);
    game.step(.empty);
    return game;
}

fn fear(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(.mob(i), .fearshock);
}

test "at his last level who saw him fell one is stiff with fear, once more with the next" {
    for (1..4) |level| {
        var game = wolf_among(@intCast(level));
        const knows = @intFromBool(level == wolf_pack.levels);
        game.mobs.fall(0);
        game.step(.empty);
        for (1..4) |i| try t.expectEqual(@as(u3, knows), fear(&game, i));
        game.step(.empty);
        try t.expectEqual(@as(u3, knows), fear(&game, 1));
        game.mobs.fall(1);
        game.step(.empty);
        try t.expectEqual(@as(u3, 2) * knows, fear(&game, 2));
        try t.expectEqual(0, fear(&game, 0));
    }
}

fn feet_on(game: *Game, i: usize, tile: @Vector(2, i32)) void {
    const middle = fixed.from_px(tile * tile_px + tile_px / @as(@Vector(2, i32), @splat(2)));
    game.mobs.pos[i] += middle - game.mobs.feet(i);
}

const tile_px: @Vector(2, i32) = @splat(16);

// a tile that hides what is behind it, both its sides open to the eye
fn hides() @Vector(2, i32) {
    var y: i32 = 40;
    while (y < world_grid.h - 40) : (y += 1) {
        var x: i32 = 40;
        while (x < world_grid.w - 40) : (x += 1) {
            const open = for ([_]i32{ -2, -1, 1, 2 }) |aside| {
                if (cover.isSet(Mobs.tile_index(.{ x + aside, y }))) break false;
            } else true;
            if (open and cover.isSet(Mobs.tile_index(.{ x, y }))) return .{ x, y };
        }
    }
    unreachable;
}

test "no word of one the flood took, from behind a wall or far off" {
    var game = wolf_among(3);
    game.mobs.drown(0);
    game.step(.empty);
    try t.expectEqual(0, fear(&game, 1));

    const wall = hides();
    for ([_]i32{ -1, 1 }) |side| {
        game = wolf_among(3);
        test_util.feet_at(&game, fixed.from_px(wall * tile_px));
        feet_on(&game, 0, wall + @Vector(2, i32){ -2, 0 });
        feet_on(&game, 1, wall + @Vector(2, i32){ 2 * side, 0 });
        feet_on(&game, 2, wall + @Vector(2, i32){ -12, 0 });
        game.word.step(game.make_scene());
        game.mobs.fall(0);
        game.word.step(game.make_scene());
        try t.expectEqual(@as(u3, if (side < 0) 1 else 0), fear(&game, 1));
        try t.expectEqual(0, fear(&game, 2));
    }
}
