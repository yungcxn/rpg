//! tests: the suit's cloud in play: it fills and mends him, poisons who else stands in it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_suit = @import("../../../entity/mob/suit.zig");
const Loose = @import("../../../entity/Loose.zig");
const Game = @import("../../../Game.zig");
const fight_mob_loose = @import("loose.zig");
const fight_mob_suit = @import("suit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const breath = entity_mob_suit.breath;

// a suit in open ground just past his case, the player `off` px from his feet
fn opened(off: [2]i32, others: []const [2]i32, kinds: []const entity_mob.Kind) Game {
    var game = Game.init_plain();
    var homes: [3][2]i32 = @splat(game_overworld.built.mob_homes[0]);
    for (others, homes[1..][0..others.len]) |by, *home| {
        home.* = .{ home[0] + by[0], home[1] + by[1] };
    }
    test_util.arena(&game, homes[0..kinds.len], kinds);
    game.solid = .empty;
    const mobs = &game.mobs;
    for (0..mobs.n) |i| test_util.still(&game, i);
    mobs.own.at(0).phase = @backingInt(entity_mob_suit.Phase.breathes);
    mobs.own.at(0).clock = 1;
    mobs.face[0] = .{ fixed.one, 0 };
    test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(off));
    fight_mob_suit.turned(game.make_scene(), 0, .vent);
    return game;
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| {
        game.tick += 1;
        fight_mob_suit.turned(game.make_scene(), 0, null);
        fight_mob_loose.step(game.make_scene());
    }
}

test "in his own cloud his breath is full and his hp climbs, out of it neither" {
    for ([_]i32{ 0, 40 }) |away| {
        var game = opened(.{ 100, 0 }, &.{}, &.{.suit});
        const mobs = &game.mobs;
        mobs.hp[0] = 50;
        mobs.pos[0] += fixed.from_px(.{ away, 0 });
        run(&game, 100);
        try t.expectEqual(away == 0, mobs.own.of(0).clock == breath);
        try t.expectEqual(away == 0, mobs.hp[0] > 90);
        try t.expectEqual(away != 0, mobs.hp[0] == 50);
        try t.expectEqual(away == 0, entity_mob_suit.breathing(mobs, 0));
    }
}

test "another suit's cloud is no air to him, it poisons him" {
    var game = opened(.{ 200, 0 }, &.{.{ 20, 0 }}, &.{ .suit, .suit });
    const mobs = &game.mobs;
    game.loose.by[0] = 1;
    run(&game, 100);
    try t.expectEqual(1, mobs.own.of(0).clock);
    try t.expect(game.statuses.stacks(.mob(0), .poison) > 0);
    try t.expectEqual(0, game.statuses.stacks(.mob(1), .poison));
}

test "a stack a beat for the player and a mob in the cloud, none beside it, none for him" {
    for ([_]bool{ true, false }) |inside| {
        const off: i32 = if (inside) 16 else 60;
        var game = opened(.{ -off, 0 }, &.{.{ off, 0 }}, &.{ .suit, .ogre });
        const whole = game.vitals.health;
        run(&game, 1);
        try t.expectEqual(0, game.statuses.stacks(.player, .poison));
        run(&game, 58);
        try t.expectEqual(@intFromBool(inside), game.statuses.stacks(.player, .poison));
        try t.expectEqual(@intFromBool(inside), game.statuses.stacks(.mob(1), .poison));
        run(&game, 60);
        const two: u3 = if (inside) 2 else 0;
        try t.expectEqual(two, game.statuses.stacks(.player, .poison));
        try t.expectEqual(0, game.statuses.stacks(.mob(0), .poison));
        try t.expectEqual(whole, game.vitals.health);
    }
}

test "one cloud a suit: the old one thins as the new one comes, each is gone in its time" {
    var game = opened(.{ 100, 0 }, &.{}, &.{.suit});
    run(&game, 200);
    const from = game.loose.at[0];
    try t.expect(from[0] < game.mobs.feet(0)[0]);
    fight_mob_suit.turned(game.make_scene(), 0, .vent);
    run(&game, fight_mob_suit.thin_ticks);
    try t.expectEqual(1, game.loose.n);
    run(&game, Loose.life.get(.cloud));
    try t.expectEqual(0, game.loose.n);
}

test "a whole fight kept away from: his air runs out three times, then one blow ends him" {
    var game = opened(.{ 80, 0 }, &.{}, &.{.suit});
    const mobs = &game.mobs;
    game.loose = .{};
    mobs.own.at(0).* = .{};
    mobs.state[0] = .chase;
    var clouds: u32 = 0;
    for (0..3000) |_| {
        if (mobs.shield[0].hot()) break;
        test_util.feet_at(&game, mobs.feet(0) + fixed.from_px(.{ 80, 0 }));
        const had = game.loose.n;
        game.vitals.health = 100;
        game.step(.empty);
        clouds += @intFromBool(game.loose.n > had);
    } else return error.NeverHot;
    try t.expectEqual(3, clouds);
    try t.expectEqual(entity_mob.Hit.down, mobs.hit(0, mobs.feet(0), 1, 0));
    for (0..entity_mob_suit.End.ticks + fight_mob_suit.wisp_ticks) |_| game.step(.empty);
    try t.expectEqual(0, game.loose.n);
}

test "a wall behind him: he throws himself the other way" {
    for ([_]bool{ false, true }) |walled| {
        var game = opened(.{ 60, 0 }, &.{}, &.{.suit});
        const mobs = &game.mobs;
        if (walled) for ([_]i32{ 0, 1 }) |row| {
            const by = fixed.px(mobs.feet(0)) + @Vector(2, i32){ -50, row * 8 - 4 };
            game.solid.set(game_overworld.tile_index(by));
        };
        mobs.fall(0);
        mobs.timer[0] -= 1;
        fight_mob_suit.turned(game.make_scene(), 0, null);
        const side: i32 = if (walled) 1 else -1;
        try t.expectEqual(side, fight_mob_suit.back_of(mobs, 0));
    }
}
