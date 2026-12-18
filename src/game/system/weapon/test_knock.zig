//! tests: knock slams into walls, rocks and mobs

const Game = @import("../../Game.zig");
const engine_fixed = @import("engine:fixed.zig");
const fight_class = @import("../../fight/class.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");

const t = std.testing;

// mob 0 `dx` px right of the player on open ground, at 2000 hp
fn mob_ahead(game: *Game, dx: f32) void {
    game.solid = @splat(false);
    _ = test_util.mob_target(game, dx);
    game.mobs.hp[0] = 2000;
}

test "knocks: a mob thrown into another: both take the slam, at speed only" {
    const speeds = [_]i32{ engine_fixed.sub(6), engine_fixed.sub(0.5) };
    for (speeds, [_]bool{ true, false }) |speed, slams| {
        var game = Game.init_plain();
        mob_ahead(&game, 60);
        game.mobs.n = 2;
        game.mobs.kind[1] = game.mobs.kind[0];
        game.mobs.pos[1] = game.mobs.pos[0] - engine_fixed.from_px(.{ 0, 20 });
        test_util.still(&game, 1);
        game.mobs.hp[1] = 2000;
        game.runs.knocks.hurl(game.make_scene(), 0, .{ 0, -engine_fixed.one }, speed, 70);
        for (0..20) |_| game.step(.empty);
        const want: u16 = if (slams) 2000 - 70 else 2000;
        try t.expectEqual(want, game.mobs.hp[0]);
        try t.expectEqual(want, game.mobs.hp[1]);
    }
}

test "knocks: a plain stagger push into a wall never slams" {
    var game = Game.init_plain();
    mob_ahead(&game, 18);
    game.player.weapon = .hedgecutter;
    test_util.wall_by(&game, .{ 1, 0 }, 1);
    game.step(test_util.press(.attack));
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(2000 - fight_class.spec(.hedgecutter, .light1).damage, game.mobs.hp[0]);
    try t.expectEqual(0, game.runs.knocks.flying.count());
}
