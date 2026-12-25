//! tests: the vultures in play: the stoop at who moves, over who stands still, the meal, the end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob_vultures = @import("../../../entity/mob/vultures.zig");
const input_control = @import("../../../input/control.zig");
const fight_hit = @import("../hit.zig");
const world_grid = @import("../../../world/grid.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const birds = 3;

fn field() Game {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    const homes = [birds][2]i32{
        home, .{ home[0] + 40, home[1] }, .{ home[0] + 20, home[1] + 40 },
    };
    test_util.arena(&game, &homes, &.{ .vultures, .vultures, .vultures });
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 20, 20 }));
    return game;
}

fn step(game: *Game, held: input_control.Actions) void {
    game.vitals.health = 100;
    game.step(held);
}

// up and down in turns: he never stands still and stays where he is
fn stirs(game: *Game, tick: usize) void {
    step(game, if (tick / 8 % 2 == 0) .initOne(.left) else .initOne(.right));
}

// he stands there and is hit
fn comes_down(game: *Game) !void {
    for (0..600) |_| {
        step(game, .empty);
        if (game.vitals.health == 100) continue;
        game.statuses.clear(.player);
        return;
    }
    return error.NeverCame;
}

fn heat(game: *Game) void {
    for (game.mobs.shield[0..birds]) |*shield| shield.heat();
}

test "who moves is stooped at, hurt and poisoned, and never cracks them" {
    var game = field();
    var hurt = false;
    for (0..1200) |tick| {
        stirs(&game, tick);
        hurt = hurt or game.vitals.health < 100;
    }
    try t.expect(hurt and game.statuses.stacks(.player, .poison) > 0);
    for (game.mobs.shield[0..birds]) |shield| try t.expectEqual(0, shield.cracks);
}

test "the first comes in earnest; then over one who stands still each pulls up, three cracks" {
    var game = field();
    try comes_down(&game);
    for (0..900) |_| {
        step(&game, .empty);
        if (game.mobs.shield[0].hot()) break;
        try t.expectEqual(100, game.vitals.health);
    } else return error.NeverHot;
    for (game.mobs.shield[0..birds]) |shield| try t.expect(shield.hot());
}

test "who freezes only as one tears loose is hit" {
    var game = field();
    for (0..600) |tick| {
        if (for (0..birds) |i| {
            if (entity_mob_vultures.stoops(&game.mobs, i)) break true;
        } else false) break;
        stirs(&game, tick);
    } else return error.NeverStoops;
    for (0..60) |_| {
        step(&game, .empty);
        if (game.vitals.health < 100) return;
    }
    return error.NotHit;
}

test "who strikes is alive to them: the next comes in earnest again" {
    var game = field();
    try comes_down(&game);
    for (0..60) |tick| {
        if (game.player.mode == .attack) break;
        step(&game, if (tick % 2 == 0) .initOne(.attack) else .empty);
    } else return error.NeverStrikes;
    try comes_down(&game);
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "hot, one lands by a still one and pecks; stir as it comes and it is gone; a blow ends it" {
    var game = field();
    try comes_down(&game);
    heat(&game);
    const mobs = &game.mobs;
    const lands = struct {
        fn one(of: *Game) !usize {
            for (0..900) |_| {
                for (0..birds) |i| if (of.mobs.alive(i)) {
                    if (entity_mob_vultures.does(&of.mobs, i, .lands)) return i;
                };
                step(of, .empty);
            }
            return error.NeverLands;
        }
    }.one;
    const scared = try lands(&game);
    for (0..10) |tick| stirs(&game, tick);
    try t.expect(entity_mob_vultures.does(mobs, scared, .rounds));

    const eats = try lands(&game);
    for (0..300) |_| {
        if (mobs.state[eats] == .windup) break;
        step(&game, .empty);
    } else return error.NeverPecks;
    var down: usize = 0;
    for (0..birds) |i| down += @intFromBool(!mobs.aloft(i));
    try t.expectEqual(1, down);
    var late = game;
    fight_hit.mob_blow(game.make_scene(), eats, 1, game.player.feet_middle(), 1);
    try t.expect(!mobs.alive(eats));
    for (0..60) |_| {
        step(&late, .empty);
        if (late.vitals.health < 100) return;
    }
    return error.NeverPecked;
}

test "a wall where one would come down keeps it up; it never stands in one" {
    var game = field();
    const feet = fixed.px(game.player.feet_middle());
    // a wall down his left side
    for (0..9) |k| {
        const row = @divFloor(feet[1], 16) - 4 + @as(i32, @intCast(k));
        const at = [2]i32{ @divFloor(feet[0], 16) - 3, row };

        game.solid.set(@intCast(at[1] * world_grid.w + at[0]));
    }

    var came: usize = 0;
    var kept_up: usize = 0;
    for (0..1500) |tick| {
        const before = game.mobs.state;
        stirs(&game, tick);
        for (0..birds) |i| {
            if (before[i] != .windup) continue;
            came += @intFromBool(game.mobs.state[i] == .lunge);
            kept_up += @intFromBool(game.mobs.state[i] == .own);
        }
        for (0..birds) |i| {
            if (game.mobs.state[i] != .recover) continue;
            const under = world_grid.Tiles.first_solid_in(&game.solid, game.mobs.base_of(i));
            try t.expectEqual(null, under);
        }
    }
    try t.expect(came > 0 and kept_up > 0);
}
