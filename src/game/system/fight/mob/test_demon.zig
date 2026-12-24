//! tests: the demon in play: what cuts and scrolls light, what his fires do to whom, his cracks

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const world_ground = @import("../../../world/ground.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_demon = @import("../../../entity/mob/demon.zig");
const burn = @import("../burn.zig");
const fight_hit = @import("../hit.zig");
const fight_mob_demon = @import("demon.zig");
const fight_mob_loose = @import("loose.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const far = [2]i32{ 80, 20 };
const beside = [2]i32{ 24, 0 };

// a demon awake in open ground, the player `off` px from his feet
fn met(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.demon});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    stand(&game, off);
    return game;
}

fn stand(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
}

fn cut(game: *Game, times: usize) void {
    for (0..times) |_| {
        fight_hit.mob_blow(game.make_scene(), 0, 5, game.mobs.feet(0), 0);
        game.step(.empty);
    }
}

fn flames(game: *const Game) usize {
    return game.statuses.stacks(.mob(0), .burn);
}

fn count(game: *const Game, kind: Loose.Kind) usize {
    return std.mem.count(Loose.Kind, game.loose.kind[0..game.loose.n], &.{kind});
}

// ticks go by, the player kept `off` px from him and whole, until a fire flies
fn until_thrown(game: *Game, off: [2]i32) !void {
    for (0..600) |_| {
        stand(game, off);
        game.step(.empty);
        if (count(game, .fire) > 0) return;
    }
    return error.NeverThrew;
}

fn things_run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| fight_mob_loose.step(game.make_scene());
}

test "every cut lights a flame that stays and costs him no hp, a fire scroll's stacks count too" {
    var game = met(far);
    cut(&game, 2);
    try t.expectEqual(2, flames(&game));
    const hp = game.mobs.hp[0];
    burn.ignite(game.make_scene(), 0, 1);
    game.step(.empty);
    try t.expectEqual(3, flames(&game));
    try t.expectEqual(3, game.mobs.own.of(0).count);
    test_util.still(&game, 0);
    for (0..400) |_| game.step(.empty);
    try t.expectEqual(3, flames(&game));
    try t.expectEqual(hp, game.mobs.hp[0]);
}

test "a fire that finds path or sand leaves a scorch and burns no longer, a crack all the same" {
    for ([_]world_ground.Surface{ .grass, .path, .sand }) |surface| {
        var game = met(far);
        const at = test_util.ground_run(&game, .{ .surface = surface }, 2);
        test_util.feet_at(&game, at + fixed.from_px(.{ 0, 90 }));
        game.loose.add(.{ .kind = .fire, .at = at, .by = 0 });
        things_run(&game, Loose.life.get(.fire));
        try t.expectEqual(@intFromBool(surface == .grass), count(&game, .blaze));
        try t.expectEqual(1, count(&game, .scorch));
        try t.expectEqual(1, game.mobs.shield[0].cracks);
    }
}

test "light three, let him spend them: a crack for each that finds turf, then he is cold and open" {
    var game = met(far);
    cut(&game, 3);
    for ([_]usize{ 2, 1, 0 }, 0..) |left, cracks| {
        try until_thrown(&game, far);
        try t.expectEqual(left, flames(&game));
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        stand(&game, .{ 80, -40 });
        for (0..Loose.life.get(.fire)) |_| game.step(.empty);
        try t.expectEqual(cracks + 1, game.mobs.shield[0].cracks);
        try t.expectEqual(1, count(&game, .blaze));
    }
    game.step(.empty);
    try t.expect(entity_mob_demon.does(&game.mobs, 0, .spent));
    burn.ignite(game.make_scene(), 0, 2);
    game.step(.empty);
    try t.expectEqual(0, flames(&game));
    fight_hit.mob_blow(game.make_scene(), 0, 1, game.mobs.feet(0), 0);
    try t.expect(!game.mobs.alive(0));
}

// a fire of his comes down on a spot 80 px off
fn thrown(from: fight_mob_demon.From) Game {
    var game = met(far);
    test_util.still(&game, 0);
    game.loose.add(.{
        .kind = .fire,
        .at = game.player.feet_middle(),
        .by = 0,
        .look = @backingInt(from),
    });
    return game;
}

test "a fire that hurts burns him who stood there and is no crack, nor one he is spared by luck" {
    var game = thrown(.side);
    const whole = game.vitals.health;
    things_run(&game, Loose.life.get(.fire) - 1);
    try t.expectEqual(whole, game.vitals.health);
    things_run(&game, 1);
    try t.expect(game.vitals.health < whole);
    try t.expectEqual(1, game.statuses.stacks(.player, .burn));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
    try t.expectEqual(0, game.loose.n);
    // hurt a moment ago he stands in it unhurt
    game = thrown(.side);
    game.vitals.hurt_cool = 60;
    things_run(&game, Loose.life.get(.fire));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "a guard, another mob or a wall in its way: no crack, no turf burns" {
    for ([_]enum { guard, mob, wall }{ .guard, .mob, .wall }) |by| {
        var game = thrown(.side);
        const whole = game.vitals.health;
        const at = game.loose.at[0];
        switch (by) {
            .guard => {
                game.player.arms.guard.answer = .blocks;
                game.player.arms.guard.front = false;
            },
            .mob => {
                test_util.feet_at(&game, at + fixed.from_px(.{ 0, 60 }));
                const home = game_overworld.built.mob_homes[0];
                test_util.arena(&game, &.{ home, home }, &.{ .demon, .crab });
                game.mobs.pos[1] += at - game.mobs.feet(1);
            },
            .wall => game.solid = .full,
        }
        things_run(&game, Loose.life.get(.fire));
        try t.expectEqual(whole, game.vitals.health);
        try t.expectEqual(0, game.mobs.shield[0].cracks);
        try t.expectEqual(0, game.loose.n);
        if (by == .mob) try t.expect(game.mobs.hp[1] < game.mobs.row(1).hp);
    }
}

test "the turf burns whoever steps in once, a moment long, then a scorch that greens over" {
    var game = thrown(.side);
    const at = game.player.feet_middle();
    const away = at + fixed.from_px(.{ 0, 50 });
    test_util.feet_at(&game, away);
    things_run(&game, Loose.life.get(.fire) + 1);
    try t.expectEqual(1, game.mobs.shield[0].cracks);
    const whole = game.vitals.health;
    test_util.feet_at(&game, at);
    things_run(&game, 20);
    try t.expect(game.vitals.health < whole);
    try t.expectEqual(1, game.statuses.stacks(.player, .burn));
    const hurt = game.vitals.health;
    game.vitals.hurt_cool = 0;
    things_run(&game, Loose.life.get(.blaze));
    try t.expectEqual(hurt, game.vitals.health);
    try t.expectEqual(0, count(&game, .blaze));
    try t.expectEqual(1, count(&game, .scorch));
    things_run(&game, Loose.life.get(.scorch));
    try t.expectEqual(0, game.loose.n);
}

test "a fire put out with its thrower down cracks nothing" {
    var game = thrown(.side);
    stand(&game, .{ 0, 90 });
    game.mobs.fall(0);
    things_run(&game, Loose.life.get(.fire));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "five burning: told, then all fly out in a ring, the first at the player; never a crack" {
    var game = met(beside);
    cut(&game, entity_mob_demon.flames_most);
    try t.expect(entity_mob_demon.does(&game.mobs, 0, .bursts));
    const whole = game.vitals.health;
    var told: usize = 0;
    while (count(&game, .fire) == 0) : (told += 1) {
        try t.expectEqual(entity_mob_demon.flames_most, flames(&game));
        try t.expectEqual(whole, game.vitals.health);
        game.step(.empty);
    }
    try t.expect(told >= entity_mob_demon.burst_told - 2);
    try t.expectEqual(0, flames(&game));
    for (0..Loose.life.get(.fire)) |_| game.step(.empty);
    try t.expect(game.vitals.health < whole);
    // the four that met nobody burn the turf round him
    try t.expectEqual(entity_mob_demon.flames_most - 1, count(&game, .blaze));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "hitting alone never cracks him nor ends him, and he never stays in a move of his own" {
    var game = met(beside);
    const whole = game.vitals.health;
    var held: u32 = 0;
    for (0..3000) |tick| {
        game.vitals.health = whole;
        stand(&game, beside);
        if (tick % 25 == 0) {
            fight_hit.mob_blow(game.make_scene(), 0, 40, game.mobs.feet(0), 1);
        }
        game.step(.empty);
        held = if (game.mobs.state[0] == .own) held + 1 else 0;
        try t.expect(held <= entity_mob_demon.burst_told + entity_mob_demon.burst_after);
        try t.expect(game.mobs.alive(0));
        try t.expectEqual(0, game.mobs.shield[0].cracks);
    }
}
