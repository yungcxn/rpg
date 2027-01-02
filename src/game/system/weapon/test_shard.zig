//! tests: the Shard in the running game: what he learns, strikes with, holds, every end of it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_alien_shard = @import("../../fight/form/alien/shard.zig");
const shapes = fight_form_alien_shard.shapes;
const input_control = @import("../../input/control.zig");
const entity_mob = @import("../../entity/mob.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");
const lessons = @import("Shard/lessons.zig");

const t = std.testing;
const lots = 1000;

/// a foe of `kind` `px` before him that takes a lot
fn against(kind: entity_mob.Kind, level: u2, px: i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{kind});
    test_util.still(&game, 0);
    test_util.feet_at(&game, game.mobs.feet(0) - fixed.from_px(.{ px, 0 }));
    game.player.dir = .right;
    game.mobs.hp[0] = lots;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.shard, level);
    game.player.alien.held = .{ .set = .shard, .levels = game.skilltree.alien };
    waits(&game, 2);
    return game;
}

fn holding(shape: fight_form_alien_shard.Shape, level: u2, px: i32) Game {
    var game = against(.crab, level, px);
    game.player.alien.shard.takes(shape, level);
    waits(&game, 2);
    return game;
}

fn waits(game: *Game, ticks: usize) void {
    for (0..ticks) |_| {
        // nothing of it strikes back: these are about what he does
        game.statuses.breath.take(.mob(0), 4);
        game.step(.empty);
    }
}
fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| {
        game.statuses.breath.take(.mob(0), 4);
        game.step(test_util.press(key));
    }
}
fn lost(game: *const Game) u16 {
    return lots - game.mobs.hp[0];
}

fn expect_home(game: *const Game) !void {
    const run = &game.runs.shard;
    try t.expect(!run.ball.live and run.hound.phase == .none);
    try t.expectEqual(null, run.caught);
    try t.expectEqual(null, run.teacher);
    try t.expectEqual(null, game.player.alien.shard.drives);
}

test "shard: light held on a foe learns its shape at every level, without harm, of every kind" {
    for (std.enums.values(entity_mob.Kind)) |kind| for (1..4) |level| {
        errdefer std.debug.print("{t} level {d}\n", .{ kind, level });
        var game = against(kind, @intCast(level), 34);
        // below the most any of them has; some mend themselves
        const before = 50;
        game.mobs.hp[0] = before;
        hold(&game, .attack, 90);
        waits(&game, 40);
        const own = &game.player.alien.shard;
        if (lessons.shape_of(kind)) |shape| {
            try t.expectEqual(1, own.count);
            try t.expectEqual(shape, own.known[0]);
            try t.expect(game.mobs.hp[0] >= before);
        } else try t.expectEqual(0, own.count);
        try expect_home(&game);
    };
}

test "shard: the crab's claw throws a small foe far ahead, the grazer's blades toss it" {
    const Case = struct { shape: fight_form_alien_shard.Shape, key: input_control.Action, px: i32 };
    for ([_]Case{
        .{ .shape = .crab, .key = .attack, .px = 30 },
        .{ .shape = .grazer, .key = .heavy, .px = 10 },
    }) |case| {
        errdefer std.debug.print("{t}\n", .{case.shape});
        var game = holding(case.shape, 2, 30);
        const before = game.mobs.feet(0)[0];
        hold(&game, case.key, 1);
        waits(&game, 110);
        try t.expect(lost(&game) > 0);
        try t.expect(fixed.px(.{ game.mobs.feet(0)[0] - before, 0 })[0] >= case.px);
    }
}

/// he holds `count` shapes, a foe before him and one 34 px behind
fn between_two(level: u2, count: usize) Game {
    var game = against(.crab, level, 26);
    const known = [_]fight_form_alien_shard.Shape{ .skeleton, .ogre, .cobra };
    for (known[0..count]) |shape| game.player.alien.shard.takes(shape, level);
    game.mobs.n = 2;
    test_util.become(&game, 1, .skeleton);
    test_util.still(&game, 1);
    game.mobs.hp[1] = lots;
    const there = game.player.feet_middle() - fixed.from_px(.{ 34, 0 });
    game.mobs.pos[1] += there - game.mobs.feet(1);
    waits(&game, 2);
    return game;
}

test "shard: with three shapes held a light strikes behind him too, with the oldest of them" {
    for ([_]usize{ 2, 3 }) |count| {
        var game = between_two(3, count);
        hold(&game, .attack, 1);
        waits(&game, 12);
        const blow = &game.runs.shard.tail_blow;
        try t.expectEqual(count == 3, blow.live);
        if (count == 3) try t.expectEqual(.skeleton, blow.shape);
        waits(&game, 60);
        try t.expect(lost(&game) > 0);
        try t.expectEqual(count == 3, game.mobs.hp[1] < lots);
        try t.expect(!blow.live);
    }
}

test "shard: nobody behind him, the oldest stays; struck in the middle of it, it is back at once" {
    var alone = between_two(3, 3);
    alone.mobs.n = 1;
    hold(&alone, .attack, 1);
    waits(&alone, 12);
    try t.expect(!alone.runs.shard.tail_blow.live);
    var game = between_two(3, 3);
    hold(&game, .attack, 1);
    waits(&game, 8);
    try t.expect(game.runs.shard.tail_blow.live);
    test_util.strike_him(&game);
    waits(&game, 1);
    try t.expect(!game.runs.shard.tail_blow.live);
}

test "shard: with nobody before him a held light is the cut it began as" {
    var game = against(.crab, 1, 200);
    hold(&game, .attack, 30);
    try t.expectEqual(.light1, game.player.move);
}

test "shard: a blow in the middle of learning ends it, the foe is free" {
    var game = against(.ogre, 2, 34);
    hold(&game, .attack, 30);
    try t.expect(game.runs.shard.teacher != null);
    test_util.strike_him(&game);
    waits(&game, 20);
    try t.expectEqual(0, game.player.alien.shard.count);
    try expect_home(&game);
}

test "shard: every shape's light strikes the foe before him from every side at every level" {
    for (std.enums.values(fight_form_alien_shard.Shape)) |shape| for (1..4) |level| {
        errdefer std.debug.print("{t} level {d}\n", .{ shape, level });
        var game = holding(shape, @intCast(level), 26);
        hold(&game, .attack, 1);
        waits(&game, 75);
        try t.expect(lost(&game) > 0);
        try expect_home(&game);
    };
}

test "shard: with nothing learnt three cuts follow each other and the hew is his hardest" {
    var game = against(.ogre, 1, 30);
    for (0..3) |_| {
        hold(&game, .attack, 1);
        waits(&game, 27);
    }
    try t.expect(lost(&game) >= 3 * 10);
    waits(&game, 60);
    const before = lost(&game);
    hold(&game, .heavy, 1);
    waits(&game, 60);
    try t.expect(lost(&game) - before >= 20);
}

test "shard: the grazer snips one foe twice, mows through each once and goes ahead" {
    var game = holding(.grazer, 1, 24);
    hold(&game, .attack, 1);
    waits(&game, 22);
    const once = lost(&game);
    try t.expect(once > 0);
    waits(&game, 50);
    try t.expect(lost(&game) > once);
    const at = game.player.pos;
    const before = lost(&game);
    hold(&game, .heavy, 1);
    waits(&game, 80);
    try t.expect(fixed.len(game.player.pos - at) > 30 * fixed.one);
    try t.expect(lost(&game) > before);
}

test "shard: the crab's claw throws a small foe, only cuts a big one" {
    var game = holding(.crab, 1, 26);
    hold(&game, .attack, 1);
    waits(&game, 30);
    try t.expect(game.runs.shard.caught != null);
    waits(&game, 60);
    try expect_home(&game);
    var big = against(.ogre, 1, 30);
    big.player.alien.shard.takes(.crab, 1);
    waits(&big, 2);
    hold(&big, .attack, 1);
    waits(&big, 30);
    try t.expectEqual(null, big.runs.shard.caught);
    try t.expect(lost(&big) > 0);
}

test "shard: the crab's shell rolls, rebounds from who it hits and lets him out" {
    var game = holding(.crab, 2, 60);
    game.player.alien.shard.small_near = false;
    hold(&game, .heavy, 1);
    var most: u8 = 0;
    for (0..200) |_| {
        waits(&game, 1);
        most = @max(most, game.runs.shard.ball.bounces);
    }
    try t.expect(most > 0);
    try t.expect(lost(&game) > 0);
    try expect_home(&game);
    try t.expect(game.player.mode != .attack);
}

test "shard: struck in the shell he is out of it and keeps what he has learnt" {
    var game = holding(.crab, 2, 120);
    hold(&game, .heavy, 1);
    waits(&game, 50);
    try t.expect(game.runs.shard.ball.live);
    test_util.strike_him(&game);
    waits(&game, 2);
    try expect_home(&game);
    try t.expectEqual(.crab, game.player.alien.shard.newest());
}

test "shard: heavy held calls all he holds, let go they fall one after another" {
    var game = holding(.ogre, 3, 40);
    game.player.alien.shard.takes(.grazer, 3);
    game.player.alien.shard.takes(.crab, 3);
    hold(&game, .heavy, 70);
    try t.expectEqual(fight_form_alien_shard.calls, game.player.move);
    var seen: [3]bool = @splat(false);
    for (0..420) |_| {
        waits(&game, 1);
        if (game.player.mode != .attack or game.player.move != fight_form_alien_shard.all) continue;
        const own = &game.player.alien.shard;
        const all = fight_form_alien_shard.all;
        const now = fight_form_alien_shard.now(own, all, game.player.mode_ticks, .right).?;
        seen[now.nth] = true;
    }
    try t.expectEqual([_]bool{ true, true, true }, seen);
    try expect_home(&game);
    try t.expectEqual(3, game.player.alien.shard.count);
}

test "shard: another weapon in his hands brings all home, what he knows stays" {
    var game = holding(.crab, 2, 120);
    hold(&game, .heavy, 1);
    waits(&game, 50);
    game.player.alien.held.set = .mantis;
    waits(&game, 3);
    try expect_home(&game);
    game.player.form = .human;
    waits(&game, 3);
    game.player.form = .alien;
    game.player.alien.held.set = .shard;
    waits(&game, 3);
    try t.expectEqual(.crab, game.player.alien.shard.newest());
}

test "shard: with the thing out of his hand he strikes with his own claws" {
    var own: fight_form_alien_shard.Carried = .{};
    own.takes(.ogre, 1);
    own.out = true;
    const bare = fight_form_alien_shard.now(&own, .light1, 0, .right).?;
    try t.expectEqual(&shapes.plain.lights[0], bare.deed);
    own.out = false;
    const again = fight_form_alien_shard.now(&own, .light1, 0, .right).?;
    try t.expect(&shapes.plain.lights[0] != again.deed);
}

test "shard: the cowboy's wheel spins till heavy comes again, then he shoots through them" {
    var game = holding(.cowboy, 2, 50);
    const from = game.player.pos[0];
    hold(&game, .heavy, 1);
    waits(&game, 70);
    try t.expectEqual(.heavy, game.player.move);
    try t.expectEqual(1, game.player.alien.shard.part.nth);
    try t.expectEqual(0, lost(&game));
    try t.expect(@abs(game.player.pos[0] - from) < fixed.from_px(.{ 26, 0 })[0]);
    hold(&game, .heavy, 1);
    waits(&game, 1);
    try t.expectEqual(2, game.player.alien.shard.part.nth);
    waits(&game, 110);
    try t.expect(lost(&game) > 0);
    try t.expectEqual(.idle, game.player.mode);
    // with no press it gets away from him, and struck in it he has it in his hand again
    hold(&game, .heavy, 1);
    const part = &game.player.alien.shard.part;
    for (0..320) |_| {
        if (part.nth == 2) break;
        waits(&game, 1);
    }
    try t.expectEqual(2, part.nth);
    test_util.strike_him(&game);
    waits(&game, 2);
    try expect_home(&game);
    try t.expectEqual(0, game.player.alien.shard.part.nth);
}
