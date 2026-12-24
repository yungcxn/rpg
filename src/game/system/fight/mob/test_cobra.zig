//! tests: the cobra's things in play: her pools eat who stands in them and her, a skin each

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const entity_mob_cobra = @import("../../../entity/mob/cobra.zig");
const Loose = @import("../../../entity/Loose.zig");
const Game = @import("../../../Game.zig");
const fight_mob_cobra = @import("cobra.zig");
const fight_mob_loose = @import("loose.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const home = game_overworld.built.mob_homes[0];

// a cobra on her feet in open ground, the player `off` px from hers
fn hunting(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{home}, &.{.cobra});
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(off));
    game.mobs.state[0] = .chase;
    // no spit for as long as a test runs
    game.mobs.own.at(0).rest = std.math.maxInt(u16);
    return game;
}

fn pool_at(game: *Game, at: @Vector(2, i32)) void {
    game.loose.add(.{ .kind = .pool, .at = at, .by = 0 });
}

fn things_run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| fight_mob_loose.step(game.make_scene());
}

fn count(game: *const Game, kind: Loose.Kind) usize {
    return std.mem.count(Loose.Kind, game.loose.kind[0..game.loose.n], &.{kind});
}

fn poisoned(game: *const Game, i: ?usize) u3 {
    return game.statuses.stacks(if (i) |mob| .mob(mob) else .player, .poison);
}

test "the glob comes down where the player stood: it hurts who stayed, a pool stays 20 s" {
    for ([_]bool{ true, false }) |stays| {
        var game = hunting(.{ 100, 10 });
        const whole = game.vitals.health;
        game.mobs.pick[0] = 1;
        game.mobs.state[0] = .lunge;
        game.mobs.aim[0] = .{ fixed.one, 0 };
        const stood = game.player.feet_middle();
        fight_mob_cobra.turned(game.make_scene(), 0, .lunge, game.player.feet_middle());
        try t.expectEqual(1, count(&game, .glob));
        if (!stays) test_util.feet_at(&game, stood + fixed.from_px(.{ 0, 40 }));
        things_run(&game, Loose.life.get(.glob));
        try t.expectEqual(stays, game.vitals.health < whole);
        try t.expectEqual(@intFromBool(stays), poisoned(&game, null));
        try t.expectEqual(1, count(&game, .pool));
        try t.expect(fixed.within(game.loose.at[0], stood, fixed.one));
        test_util.feet_at(&game, stood + fixed.from_px(.{ 0, 40 }));
        things_run(&game, Loose.life.get(.pool) - 1);
        try t.expectEqual(1, count(&game, .pool));
        things_run(&game, 1);
        try t.expectEqual(0, game.loose.n);
    }
}

test "her strike leaves a stack on whom it hurts, none on whom it misses" {
    for ([_]bool{ true, false }) |near| {
        var game = hunting(.{ if (near) 12 else 60, 0 });
        const whole = game.vitals.health;
        game.mobs.pick[0] = 0;
        game.mobs.state[0] = .lunge;
        game.mobs.timer[0] = 2;
        game.mobs.aim[0] = .{ fixed.one, 0 };
        game.step(.empty);
        try t.expectEqual(near, game.vitals.health < whole);
        try t.expectEqual(@intFromBool(near), poisoned(&game, null));
    }
}

test "who stands in a pool takes a stack a beat, he and another mob alike; beside it none" {
    for ([_]bool{ true, false }) |in| {
        var game = Game.init_plain();
        test_util.arena(&game, &.{ home, .{ home[0] + 90, home[1] } }, &.{ .cobra, .ogre });
        const at = game.mobs.feet(1);
        const aside = fixed.from_px(.{ 0, if (in) 0 else 12 });
        pool_at(&game, at + aside);
        test_util.feet_at(&game, at);
        things_run(&game, fight_mob_cobra.beat - 1);
        try t.expectEqual(0, poisoned(&game, null));
        things_run(&game, 1);
        try t.expectEqual(@intFromBool(in), poisoned(&game, null));
        try t.expectEqual(@intFromBool(in), poisoned(&game, 1));
        things_run(&game, fight_mob_cobra.beat);
        try t.expectEqual(@as(u3, if (in) 2 else 0), poisoned(&game, null));
        try t.expectEqual(0, poisoned(&game, 0));
    }
}

test "she comes straight through a pool: held, a crack, a stack; that pool never has her again" {
    var game = hunting(.{ 100, 0 });
    const mobs = &game.mobs;
    const between = mobs.feet(0) + fixed.from_px(.{ 50, 0 });
    pool_at(&game, between);
    const him = game.player.feet_middle();
    var held: usize = 0;
    var stacks: u3 = 0;
    for (0..160) |_| {
        test_util.feet_at(&game, him);
        game.step(.empty);
        held += @intFromBool(mobs.state[0] == .own);
        stacks = @max(stacks, poisoned(&game, 0));
    }
    try t.expectEqual(entity_mob_cobra.eaten_ticks, held);
    try t.expectEqual(1, mobs.shield[0].cracks);
    try t.expectEqual(1, stacks);
    const shrunk = @backingInt(fight_mob_cobra.Pool.shrunk);
    try t.expect(game.loose.kind[0] == .pool and game.loose.look[0] == shrunk);
    for (0..60) |_| {
        test_util.feet_at(&game, him);
        mobs.pos[0] += between - mobs.feet(0);
        mobs.state[0] = .chase;
        game.step(.empty);
    }
    try t.expectEqual(1, mobs.shield[0].cracks);
}

test "without a pool between them she never cracks, a wall before one keeps her off it" {
    var game = hunting(.{ 100, 0 });
    const mobs = &game.mobs;
    pool_at(&game, mobs.feet(0) + fixed.from_px(.{ 50, 0 }));
    game.solid = .full;
    const him = game.player.feet_middle();
    for (0..200) |_| {
        test_util.feet_at(&game, him);
        game.step(.empty);
        try t.expect(mobs.state[0] != .own);
    }
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "three pools bare her, a blow then ends her: her own pool stays under her bones" {
    var game = hunting(.{ 100, 0 });
    const mobs = &game.mobs;
    for (1..4) |cracks| {
        game.loose = .{};
        game.statuses.clear(.mob(0));
        pool_at(&game, mobs.feet(0));
        for (0..entity_mob_cobra.eaten_ticks + 2) |_| game.step(.empty);
        try t.expectEqual(cracks, mobs.shield[0].cracks);
        // bare she is his to end: no stack that could drain her
        try t.expectEqual(@intFromBool(cracks < 3), poisoned(&game, 0));
    }
    try t.expect(entity_mob_cobra.phase_of(mobs, 0) == .bare);
    _ = mobs.hit(0, mobs.middle(0), 1, 0);
    try t.expect(!mobs.alive(0));
    for (0..entity_mob_cobra.row.death + 1) |_| game.step(.empty);
    const before = poisoned(&game, null);
    game.statuses.clear(.player);
    for (0..fight_mob_cobra.beat) |_| {
        test_util.feet_at(&game, mobs.feet(0));
        game.step(.empty);
    }
    try t.expect(before == 0 and poisoned(&game, null) > 0);
}
