//! tests: the berserker in play: who stays is cut, who is through has an arm of his, blows quicken

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_berserker = @import("../../../entity/mob/berserker.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const before = [2]i32{ 28, 0 };
const through = [2]i32{ -26, 0 };

fn room() Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.berserker});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    return game;
}

fn stand(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
}

// the player before him until the axe is as good as down, then `then`; the ticks his wind up took
fn chopped(game: *Game, then: [2]i32) !usize {
    var ticks: usize = 0;
    for (0..600) |_| {
        const winds = game.mobs.state[0] == .windup;
        if (winds) ticks += 1;
        const falls = winds and game.mobs.timer[0] <= 2;
        stand(game, if (falls) then else before);
        game.step(.empty);
        if (ticks > 0 and game.mobs.state[0] != .windup) return ticks;
    }
    return error.NeverStruck;
}

fn until_chase(game: *Game) !void {
    for (0..entity_mob_berserker.longest * 2) |_| {
        if (game.mobs.state[0] == .chase) return;
        stand(game, .{ 100, 0 });
        game.step(.empty);
    }
    return error.StuckInHisMove;
}

test "who stays before him is cut, he keeps his arms; who is through is whole, an arm lies there" {
    for ([_]bool{ true, false }) |stays| {
        var game = room();
        const whole = game.vitals.health;
        _ = try chopped(&game, if (stays) before else through);
        for (0..entity_mob_berserker.chop.active) |_| game.step(.empty);
        try t.expectEqual(stays, game.vitals.health < whole);
        try t.expectEqual(@as(u2, if (stays) 0 else 1), game.mobs.shield[0].cracks);
        try t.expectEqual(@as(usize, if (stays) 0 else 1), std.mem.count(
            Loose.Kind,
            game.loose.kind[0..game.loose.n],
            &.{.arm},
        ));
    }
}

test "each arm less he strikes sooner; three gone the axe pulls him over, any blow ends him" {
    var game = room();
    var before_took: usize = std.math.maxInt(usize);
    for (0..entity_mob_berserker.arms_most) |_| {
        const took = try chopped(&game, through);
        try t.expect(took < before_took);
        before_took = took;
        try until_chase(&game);
    }
    try t.expect(game.mobs.shield[0].hot());
    for (0..600) |_| {
        stand(&game, before);
        game.step(.empty);
        if (entity_mob_berserker.phase_of(&game.mobs, 0) == .lies) break;
    } else return error.NeverFell;
    try t.expectEqual(entity_mob.Hit.down, game.mobs.hit(0, game.mobs.feet(0), 1, 0));
}

test "a blow quickens him: he winds up in fewer ticks, and hitting alone never ends him" {
    var calm = room();
    const plain = try chopped(&calm, before);
    var game = room();
    for (0..60) |_| {
        fight_hit.mob_blow(game.make_scene(), 0, 50, game.player.feet_middle(), 1);
        stand(&game, .{ 100, 0 });
        game.step(.empty);
    }
    try t.expect(game.mobs.alive(0) and game.mobs.shield[0].cracks == 0);
    try t.expect(game.statuses.stacks(.mob(0), .agility) > 0);
    try until_chase(&game);
    try t.expect(try chopped(&game, before) < plain);
}
