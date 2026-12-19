//! tests: the moon sword's mist and crescent

const EntityShots = @import("../../entity/Shots.zig");
const engine_fixed = @import("engine:fixed.zig");
const EntityStatus = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const fight_shot = @import("../fight/shot.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");

const t = std.testing;

fn swing(game: *Game) void {
    game.step(test_util.press(.attack));
    for (0..90) |_| game.step(.empty);
}

fn slowed(game: *const Game) u3 {
    return game.statuses.stacks(EntityStatus.Carrier.mob(0), .slow);
}

test "moon: a level 1 swing leaves thin mist: one stack, once a swing, however long it hangs" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 22);
    game.player.weapon = .moon;
    game.step(test_util.press(.attack));
    var most: u3 = 0;
    var clouds: usize = 0;
    for (0..60) |_| {
        game.step(.empty);
        most = @max(most, slowed(&game));
        clouds += count(&game, .mist_thin);
    }
    try t.expect(clouds > 0);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: from level 2 the mist stacks twice, a swing each" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 22);
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 2);
    game.mobs.hp[0] = 1000;
    swing(&game);
    try t.expectEqual(@as(u3, 1), slowed(&game));
    swing(&game);
    try t.expectEqual(@as(u3, 2), slowed(&game));
}

test "moon: at level 3 the heavy shoots the crescent, a light does not" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    var crescents: usize = 0;
    game.step(test_util.press(.attack));
    for (0..90) |_| {
        game.step(.empty);
        crescents += count(&game, .moon);
    }
    try t.expectEqual(@as(usize, 0), crescents);
    const hp = game.mobs.hp[0];
    game.step(test_util.press(.heavy));
    for (0..90) |_| {
        game.step(.empty);
        crescents += count(&game, .moon);
    }
    try t.expect(crescents > 0);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expect(slowed(&game) > 0);
}

test "moon: the mist harms nothing, drifts forward slowing down and fades out" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 22);
    const hp = game.mobs.hp[0];
    const from = game.mobs.middle(0) - engine_fixed.from_px(.{ 20, 0 });
    game.shots.spawn(.mist, .player, from, .{ engine_fixed.one, 0 }, 9);
    const life = EntityShots.specs.get(.mist).speeds.len;
    var x = game.shots.pos[0][0];
    var step_before: i32 = std.math.maxInt(i32);
    for (0..life / 2) |_| {
        fight_shot.step(game.make_scene());
        const moved = game.shots.pos[0][0] - x;
        try t.expect(moved > 0 and moved <= step_before);
        step_before = moved;
        x = game.shots.pos[0][0];
    }
    for (0..life) |_| fight_shot.step(game.make_scene());
    try t.expectEqual(hp, game.mobs.hp[0]);
    try t.expectEqual(@as(u3, 2), EntityStatus.max_of(game.mobs.kind[0], .slow, 2));
    try t.expectEqual(@as(u3, 1), slowed(&game));
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

fn count(game: *const Game, kind: EntityShots.Kind) usize {
    var total: usize = 0;
    for (game.shots.kind[0..game.shots.n]) |shot_kind| total += @intFromBool(shot_kind == kind);
    return total;
}

test "moon: the crescent heavy leaves no swing mist; its wake slows only what it missed" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 100);
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.hp[0] = 1000;
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    game.step(test_util.press(.heavy));
    var wakes: usize = 0;
    var most: u3 = 0;
    for (0..150) |_| {
        game.step(.empty);
        try t.expectEqual(@as(usize, 0), count(&game, .mist) + count(&game, .mist_thin));
        wakes = @max(wakes, count(&game, .wake));
        most = @max(most, slowed(&game));
    }
    try t.expect(wakes >= 4);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: a mob stepping into a crescent's wake is slowed" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    const home = game.mobs.pos[0];
    game.mobs.pos[0] = home + engine_fixed.from_px(.{ 0, 200 });
    game.player.weapon = .moon;
    game.skilltree.set_blade_level(.moon, 3);
    game.step(test_util.press(.heavy));
    for (0..90) |_| game.step(.empty);
    try t.expect(count(&game, .wake) > 0);
    try t.expectEqual(@as(u3, 0), slowed(&game));

    game.mobs.pos[0] = home;
    game.step(.empty);
    try t.expectEqual(@as(u3, 1), slowed(&game));
}

test "moon: the crescent leaves from the middle of the swing, past the body, every facing" {
    for ([_]EngineSheetStrip.Dir{ .right, .left, .down, .up }) |facing| {
        var game = Game.init_plain();
        game.solid = @splat(false);
        game.progress.gone = .full;
        game.mobs.n = 0;
        game.player.weapon = .moon;
        game.skilltree.set_blade_level(.moon, 3);
        game.player.dir = facing;
        game.step(test_util.press(.heavy));
        while (count(&game, .moon) == 0) game.step(.empty);
        // the body stands 16 px wide and 32 tall over the feet; the crescent's middle leaves it
        // (going up it leaves from behind the head), and stays within the swing's reach
        const out = engine_fixed.to_float(game.shots.pos[0] - game.player.feet_middle());
        const past: f32 = switch (facing) {
            .right => out[0] - 8,
            .left => -out[0] - 8,
            .down => out[1],
            .up => -out[1] - 16,
        };
        try t.expect(past > 8 and past < 22);
    }
}
