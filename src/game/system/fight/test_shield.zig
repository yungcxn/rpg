//! tests: the shield in play: blows stop at a sliver, its own way cracks it, hot any blow ends it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../world/grid.zig");
const world_ground = @import("../../world/ground.zig");
const game_overworld = @import("../../overworld.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Shield = @import("../../entity/mob/Shield.zig");
const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const fight_hit = @import("hit.zig");
const test_util = @import("../test_util.zig");
const entity_mob = @import("../../entity/mob.zig");
const entity_mob_beekeeper = @import("../../entity/mob/beekeeper.zig");
const entity_mob_mecha = @import("../../entity/mob/mecha.zig");
const entity_mob_cowboy = @import("../../entity/mob/cowboy.zig");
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
        // his back: a butcher's skull turns what comes from before him
        if (kind == .butcher) game.mobs.face[0] = .{ 0, -fixed.one };
        // steel: a lumberjack takes them torn open alone
        if (kind == .lumberjack) game.mobs.state[0] = .open;
        // an imp's empty hands turn all aside, a hound whose necks all bear a head, a shut coat, a
        // swarm on its hive, a rider's steel
        const goes_in = kind != .imp and kind != .hellhound and kind != .gunslinger and
            kind != .beekeeper and kind != .cowboy;
        const whole = game.mobs.hp[0];
        for (0..3) |_| {
            // a heap takes none: he is up again
            if (kind == .skeleton) test_util.still(&game, 0);
            // his crossed blades take the next one
            if (kind == .mecha) game.mobs.rest(0);
            try t.expectEqual(goes_in, blow(&game, whole));
            try t.expect(!fight_hit.drain(game.make_scene(), 0, whole, .poison));
            const below = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
            fight_hit.mob_blow(game.make_scene(), 0, whole, below, 1);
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
        if (kind == .beekeeper) entity_mob_beekeeper.leaves(&game.mobs, 0);
        // his open back, the blow comes from below
        if (kind == .mecha) {
            entity_mob_mecha.opens(&game.mobs, 0);
            game.mobs.face[0] = .{ 0, -fixed.one };
        }
        if (kind == .cowboy) entity_mob_cowboy.is_met(&game.mobs, 0);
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

// tiles to each side and up and down that a fight took on its film
const fight_reach = [2]i32{ 6, 3 };

// whether the ground about mob i is free of walls and of others who would join in, all of it
// `surface` where one is asked for
fn fight_room(mobs: *const Mobs, i: usize, surface: ?world_ground.Surface) bool {
    if (!fights_alone(mobs, i)) return false;
    const feet = fixed.px(mobs.feet(i));
    const grids = game_overworld.grids;
    const middle = [2]i32{ @divFloor(feet[0], 16), @divFloor(feet[1], 16) };
    var y = middle[1] - fight_reach[1];
    while (y <= middle[1] + fight_reach[1]) : (y += 1) {
        var x = middle[0] - fight_reach[0];
        while (x <= middle[0] + fight_reach[0]) : (x += 1) {
            if (grids.is_solid(x, y)) {
                std.debug.print("something stands at {d},{d}\n", .{ x, y });
                return false;
            }
            const tile: usize = @intCast(y * world_grid.w + x);
            if (surface) |wanted| if (grids.surface[tile] != wanted) return false;
        }
    }
    return true;
}

// whether no other mob with a fight of its own spots a player on this one's ground
fn fights_alone(mobs: *const Mobs, i: usize) bool {
    for (0..mobs.n) |other| {
        const packs = std.EnumSet(entity_mob.Kind).initMany(&.{ .imp, .wolves, .vultures });
        const mate = packs.contains(mobs.kind[i]) and
            mobs.same_pack(i, other);
        if (other == i or mate) continue;
        const spot = spot: switch (mobs.kind[other]) {
            .ogre, .cobra, .suit, .demon => mobs.row(other).senses.spot,
            .berserker, .butcher, .sackman, .lumberjack, .headless => {
                break :spot mobs.row(other).senses.spot;
            },
            .imp, .hellhound, .gunslinger, .wolves, .vultures, .beekeeper, .hag => {
                break :spot mobs.row(other).senses.spot;
            },
            .skeleton => {
                break :spot mobs.row(other).senses.spot;
            },
            .cursed => mobs.row(other).senses.spot,
            .mecha => mobs.row(other).senses.spot,
            .cowboy, .gargoyle => mobs.row(other).senses.spot,
            .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => continue,
        };
        const apart = @abs(mobs.feet(other) - mobs.feet(i));
        const seen_x = apart[0] < spot + fixed.sub(16 * fight_reach[0]);
        const seen_y = apart[1] < spot + fixed.sub(16 * fight_reach[1]);
        if (seen_x and seen_y) return false;
    }
    return true;
}

test "where the map places them each has what its way needs: a wall, a throw, open ground" {
    const game = Game.init_plain();
    const built = &game_overworld.built;
    var wrong = false;
    for (built.mob_kinds, 0..) |kind, i| {
        if (i >= game.mobs.n) break;
        const middle = game.mobs.middle(i);
        const has_way = has: switch (kind) {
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
            // the club breaks turf, no road
            .ogre => fight_room(&game.mobs, i, .grass),
            .cobra, .suit, .demon, .berserker, .butcher => fight_room(&game.mobs, i, null),
            .sackman, .lumberjack, .headless, .imp, .hellhound, .gunslinger => {
                break :has fight_room(&game.mobs, i, null);
            },
            .wolves, .vultures, .beekeeper, .skeleton, .hag => fight_room(&game.mobs, i, null),
            .cursed => fight_room(&game.mobs, i, null),
            .mecha => fight_room(&game.mobs, i, null),
            .cowboy => fight_room(&game.mobs, i, null),
            // his statues are the room (mob/gargoyle.zig)
            .gargoyle => fights_alone(&game.mobs, i),
            .grazer, .crab, .collie, .tripod, .kite => true,
        };
        if (has_way) continue;
        std.debug.print("{t} {d} at {any}\n", .{ kind, i, built.mob_homes[i] });
        wrong = true;
    }
    try t.expect(!wrong);
}
