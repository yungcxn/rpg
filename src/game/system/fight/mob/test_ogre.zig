//! tests: the ogre's things in play: the stump and the tear strike who stands in them, once

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const entity_mob_ogre = @import("../../../entity/mob/ogre.zig");
const Loose = @import("../../../entity/Loose.zig");
const Game = @import("../../../Game.zig");
const fight_mob_loose = @import("loose.zig");
const fight_mob_ogre = @import("ogre.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

// an ogre in open ground whose blow `pick` lands this tick, the player `off` px from his feet
fn strikes(pick: u8, off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.ogre});
    game.solid = .empty;
    test_util.still(&game, 0);
    const mobs = &game.mobs;
    const at = mobs.feet(0) + fixed.from_px(off);
    test_util.feet_at(&game, at);
    mobs.pick[0] = pick;
    mobs.state[0] = .lunge;
    mobs.aim[0] = fixed.unit(at - mobs.feet(0));
    fight_mob_ogre.turned(game.make_scene(), 0, .lunge, game.player.feet_middle());
    return game;
}

fn things_run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| fight_mob_loose.step(game.make_scene());
}

fn count(game: *const Game, kind: Loose.Kind) usize {
    return std.mem.count(Loose.Kind, game.loose.kind[0..game.loose.n], &.{kind});
}

test "the stump comes down where the player stood: it hurts who stayed, not who went" {
    for ([_]bool{ true, false }) |stays| {
        var game = strikes(1, .{ 100, 20 });
        const whole = game.vitals.health;
        try t.expectEqual(1, count(&game, .stump));
        if (!stays) test_util.feet_at(&game, game.player.feet_middle() + fixed.from_px(.{ 0, 30 }));
        things_run(&game, Loose.life.get(.stump) - 1);
        try t.expectEqual(whole, game.vitals.health);
        things_run(&game, 1);
        try t.expectEqual(stays, game.vitals.health < whole);
        try t.expectEqual(0, count(&game, .stump));
        try t.expectEqual(4, count(&game, .chip));
        things_run(&game, Loose.life.get(.chip));
        try t.expectEqual(0, game.loose.n);
    }
}

test "angry at another mob he throws at that one, not at the player" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 50, home[1] + 30 } }, &.{ .ogre, .grazer });
    game.solid = .empty;
    test_util.still(&game, 1);
    const mobs = &game.mobs;
    test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(.{ -100, 0 }));
    game.statuses.add(.mob(1), .annoying, 600, 3);
    game.statuses.add(.mob(1), .annoying, 600, 3);
    game.statuses.add(.mob(1), .annoying, 600, 3);
    mobs.state[0] = .chase;
    for (0..200) |_| {
        game.step(.empty);
        if (count(&game, .stump) == 1) break;
    } else return error.NeverThrew;
    try t.expect(game.loose.step[0][0] > 0);
}

test "a thrown blow strikes nobody with the body" {
    var game = strikes(1, .{ 4, 4 });
    const whole = game.vitals.health;
    game.loose = .{};
    game.mobs.timer[0] = entity_mob_ogre.toss.active;
    game.step(.empty);
    try t.expect(game.mobs.state[0] == .lunge);
    try t.expectEqual(whole, game.vitals.health);
}

test "the tear runs on along his blow, hurts once, stays a while; beside it nothing happens" {
    for ([_]bool{ true, false }) |in_line| {
        var game = strikes(0, .{ 90, 0 });
        const whole = game.vitals.health;
        const beside = game.player.feet_middle() + fixed.from_px(.{ 0, 24 });
        if (!in_line) test_util.feet_at(&game, beside);
        things_run(&game, Loose.life.get(.tear));
        const hurt = whole - game.vitals.health;
        try t.expectEqual(in_line, hurt > 0);
        try t.expectEqual(0, count(&game, .tear));
        try t.expectEqual(5, count(&game, .rift));
        things_run(&game, Loose.life.get(.rift));
        try t.expectEqual(0, game.loose.n);
        try t.expectEqual(whole - hurt, game.vitals.health);
    }
}

test "a wall ends the tear before whoever stands behind it" {
    var game = strikes(0, .{ 90, 0 });
    const whole = game.vitals.health;
    game.solid = .full;
    things_run(&game, Loose.life.get(.tear));
    try t.expectEqual(0, count(&game, .tear));
    try t.expectEqual(whole, game.vitals.health);
}

test "another mob in the tear takes its blow once, he himself never" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{ home, .{ home[0] + 70, home[1] + 12 } }, &.{ .ogre, .crab });
    game.solid = .empty;
    const mobs = &game.mobs;
    test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(.{ 0, 100 }));
    const whole = [2]u16{ mobs.hp[0], mobs.hp[1] };
    game.loose.add(.{
        .kind = .tear,
        .at = mobs.feet(1) - fixed.from_px(.{ 20, 0 }),
        .step = fixed.from_px(.{ 2, 0 }),
        .by = 0,
    });
    things_run(&game, Loose.life.get(.tear));
    try t.expectEqual(whole[0], mobs.hp[0]);
    try t.expectEqual(whole[1] - fight_mob_ogre.tear_harm, mobs.hp[1]);
}
