//! tests: the headless man in play: deaf to a walk, his head and his axe go where he heard one

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_headless = @import("../../../entity/mob/headless.zig");
const fight_mob_headless = @import("headless.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

fn room(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.headless});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    stand(&game, off);
    return game;
}

fn stand(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
}

fn count(game: *const Game, kind: Loose.Kind) usize {
    return std.mem.count(Loose.Kind, game.loose.kind[0..game.loose.n], &.{kind});
}

// a run of a few steps at him, then silence
fn runs(game: *Game) void {
    for (0..10) |_| game.step(.initMany(&.{ .right, .run }));
}

fn until_thrown(game: *Game) !void {
    for (0..200) |_| {
        if (count(game, .head) > 0) return;
        game.step(.empty);
    }
    return error.NeverThrown;
}

test "a walk past him is never heard, a run is: a ring in the turf and his head comes" {
    var game = room(.{ -100, 0 });
    for (0..300) |tick| {
        game.step(.initMany(&.{if (tick / 50 % 2 == 0) .right else .left}));
        try t.expect(game.mobs.state[0] != .windup);
        try t.expectEqual(0, count(&game, .noise));
    }
    runs(&game);
    try t.expect(count(&game, .noise) > 0);
    try until_thrown(&game);
}

test "who stays where he ran to is bitten and slowed, who walks away is not: a crack" {
    for ([_]bool{ true, false }) |stays| {
        var game = room(.{ -110, 0 });
        const health = game.vitals.health;
        runs(&game);
        for (0..200) |_| {
            game.step(if (stays) .empty else .initMany(&.{.down}));
            if (count(&game, .head_lies) > 0) break;
        } else return error.NeverLanded;
        try t.expectEqual(stays, game.vitals.health < health);
        try t.expectEqual(stays, game.statuses.stacks(.player, .slow) > 0);
        try t.expectEqual(@as(u2, if (stays) 0 else 1), game.mobs.shield[0].cracks);
    }
}

test "his head always comes home to his hand" {
    var game = room(.{ -110, 0 });
    runs(&game);
    try until_thrown(&game);
    try t.expect(entity_mob_headless.head_off(&game.mobs, 0));
    for (0..Loose.life.get(.head) + Loose.life.get(.head_lies) + Loose.life.get(.head_hops)) |_| {
        game.step(.empty);
    }
    try t.expect(!entity_mob_headless.head_off(&game.mobs, 0));
    try t.expectEqual(0, count(&game, .head_hops));
}

test "a blade in the way of his head sends it back: he is stunned, a crack; hot it ends him" {
    for ([_]bool{ false, true }) |hot| {
        var game = room(.{ -110, 0 });
        runs(&game);
        try until_thrown(&game);
        if (hot) game.mobs.shield[0].heat();
        for (0..60) |_| {
            if (count(&game, .head) > 0) {
                const at = fixed.px(game.loose.at[0]);
                fight_mob_headless.cut_back(
                    game.make_scene(),
                    .{ at[0] - 8, at[1] - 16, 16, 16 },
                );
            }
            game.step(.empty);
            if (game.statuses.is_stunned(.mob(0)) or !game.mobs.alive(0)) break;
        } else return error.NeverStruck;
        try t.expectEqual(!hot, game.mobs.alive(0));
        if (!hot) try t.expectEqual(@as(u2, 1), game.mobs.shield[0].cracks);
        for (0..120) |_| game.step(.empty);
        try t.expectEqual(@as(usize, @intFromBool(hot)), count(&game, .head_rid));
    }
}

test "hitting alone never ends him; hot he finds even who stands still" {
    var game = room(.{ -30, 0 });
    for (0..40) |_| {
        fight_hit.mob_blow(game.make_scene(), 0, 50, game.player.feet_middle(), 1);
        game.vitals.health = 100;
        game.step(.empty);
    }
    try t.expect(game.mobs.alive(0) and !game.mobs.shield[0].hot());
    stand(&game, .{ -110, 0 });
    game.mobs.shield[0].heat();
    for (0..400) |_| {
        game.step(.empty);
        if (count(&game, .head) > 0) break;
    } else return error.NeverThrown;
    try t.expectEqual(entity_mob.Hit.down, game.mobs.hit(0, game.mobs.feet(0), 1, 0));
    for (0..3) |_| game.step(.empty);
    try t.expectEqual(1, count(&game, .head_rid));
    try t.expectEqual(0, count(&game, .head));
}
