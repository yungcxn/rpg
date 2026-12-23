//! tests: the shield in play: blows stop at a sliver, its own way cracks it, hot any blow ends it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const Shield = @import("../../entity/mob/Shield.zig");
const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const fight_hit = @import("hit.zig");
const test_util = @import("../test_util.zig");
const entity_mob = @import("../../entity/mob.zig");
const t = std.testing;

fn lone(kind: entity_mob.Kind) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{kind});
    test_util.still(&game, 0);
    test_util.feet_at(&game, game.mobs.middle(0) + fixed.from_px(.{ 60, 40 }));
    return game;
}

fn blow(game: *Game, damage: u16) bool {
    const from = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
    return fight_hit.hit_mob(game.make_scene(), 0, .light, damage, 0, from, .clank);
}

test "no blow, drain or mob's blow ends any kind before its shield is hot, then the lightest does" {
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var game = lone(kind);
        const whole = game.mobs.hp[0];
        for (0..3) |_| {
            try t.expect(blow(&game, whole));
            try t.expect(!fight_hit.drain(game.make_scene(), 0, whole, .poison));
            fight_hit.mob_blow(game.make_scene(), 0, whole, .{ 0, 0 }, 1);
            try t.expect(game.mobs.alive(0) and game.mobs.hp[0] == 1);
        }
        const cracks = game.mobs.shield[0].cracks;
        try t.expectEqual(0, cracks);
        for (0..Shield.hot_at) |_| {
            try t.expect(game.mobs.alive(0));
            game.mobs.shield[0].crack();
        }
        game.mobs.hp[0] = whole;
        test_util.still(&game, 0);
        try t.expect(blow(&game, 1));
        try t.expect(!game.mobs.alive(0) and game.mobs.hp[0] == 0);
    }
}

test "a crack and the split are heard once each, a poison may end a hot one, rest forgets" {
    var game = lone(.crab);
    const mobs = &game.mobs;
    mobs.shield[0].crack();
    game.step(.empty);
    try t.expect(game.sounds.contains(.plate_crack));
    game.step(.empty);
    try t.expect(!game.sounds.contains(.plate_crack));
    mobs.shield[0].heat();
    try t.expect(!fight_hit.drain(game.make_scene(), 0, mobs.hp[0] - 1, .poison));
    try t.expect(fight_hit.drain(game.make_scene(), 0, 1, .poison));
    game.step(.empty);
    try t.expect(game.sounds.contains(.plate_snap));
    try t.expect(game.statuses.stacks(Status.Carrier.mob(0), .poison) == 0);
    mobs.rest(0);
    try t.expectEqual(Shield{}, mobs.shield[0]);
}

test "a bang wasted on a wall or a mob cracks the banger, one on him or on nothing does not" {
    const Before = enum { nothing, wall, mob, player_and_mob };
    for (std.enums.values(Before)) |before| {
        var game = Game.init_plain();
        const home = game_overworld.built.mob_homes[0];
        test_util.arena(&game, &.{ home, home }, &.{ .banger, .crab });
        game.solid = .empty;
        game.mobs.blasters.set_quarter(0, 0);
        const middle = game.mobs.middle(0);
        const by = fixed.from_px(.{ 0, 30 });
        const away = fixed.from_px(.{ 200, 0 });
        const with_mob = before == .mob or before == .player_and_mob;
        game.mobs.pos[1] += if (with_mob) by else away;
        test_util.feet_at(&game, middle + if (before == .player_and_mob) by else -away);
        if (before == .wall) test_util.wall_by(&game, .{ 0, 1 }, 3);
        @import("mob_turn.zig").blast(game.make_scene(), 0, false);
        const cracked = before == .wall or before == .mob;
        try t.expectEqual(@intFromBool(cracked), game.mobs.shield[0].cracks);
    }
}

test "a tripod's burst that found nobody cracks it, one that struck does not" {
    for ([_]bool{ false, true }) |struck| {
        var game = lone(.tripod);
        game.mobs.state[0] = .burst;
        game.mobs.timer[0] = 1;
        game.mobs.tripods.at(0).spent = struck;
        const at = game.mobs.middle(0) + fixed.from_px(.{ 60, 0 });
        const event = game.mobs.update(0, at, 0, &game.solid, &game.solid);
        try t.expectEqual(entity_mob.Event.cool, event);
        try t.expectEqual(@intFromBool(!struck), game.mobs.shield[0].cracks);
    }
}

test "a collie's shield cracks as a grazer of its herd falls, hot once none is left" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    const beside = [2]i32{ home[0] + 40, home[1] };
    test_util.arena(&game, &.{ home, beside, beside }, &.{ .collie, .grazer, .grazer });
    const mobs = &game.mobs;
    test_util.feet_at(&game, mobs.middle(0) + fixed.from_px(.{ 60, 40 }));
    game.step(.empty);
    try t.expectEqual(0, mobs.shield[0].cracks);
    for (1..3) |i| {
        mobs.shield[i].heat();
        _ = mobs.hit(i, .{ 0, 0 }, 1, 0);
        try t.expectEqual(i, mobs.shield[0].cracks);
    }
    game.step(.empty);
    try t.expect(mobs.shield[0].hot());
}

test "a banger hurt at night still hisses: it can be led to waste its bang" {
    var game = lone(.banger);
    game.mobs.quiet = true;
    game.mobs.hp[0] -= 1;
    game.mobs.state[0] = .brace;
    game.mobs.timer[0] = 1;
    const at = game.mobs.middle(0) + fixed.from_px(.{ 90, 0 });
    const event = game.mobs.update(0, at, 0, &game.solid, &game.solid);
    try t.expectEqual(entity_mob.Event.hiss, event);
}

// how far he carries a thing to a pigeonhole, tiles
const carry_most = 12;

test "where the map places them a banger has a wall to waste its bang on, a pigeonhole a throw" {
    const game = Game.init_plain();
    const built = &game_overworld.built;
    for (built.mob_kinds, 0..) |kind, i| {
        if (i >= game.mobs.n) break;
        const middle = game.mobs.middle(i);
        const has_way = switch (kind) {
            .banger => for ([_][2]i32{ .{ 0, 1 }, .{ 0, -1 }, .{ 1, 0 }, .{ -1, 0 } }) |way| {
                const by = fixed.scale(fixed.from_px(way), game.mobs.row(i).blast.?.depth);
                const from = game.mobs.feet(i);
                if (!world_grid.Sight.clear(&game.solid, fixed.px(from), fixed.px(from + by)))
                    break true;
            } else false,
            .pigeonhole => for (built.obj_pos) |spot| {
                const reach = fixed.sub(16 * carry_most);
                if (fixed.within(fixed.from_px(spot), middle, reach)) break true;
            } else false,
            .grazer, .crab, .collie, .tripod, .kite, .ogre => true,
        };
        if (!has_way) std.debug.print("{t} {d} at {any}\n", .{ kind, i, built.mob_homes[i] });
        try t.expect(has_way);
    }
}
