//! tests: the butcher in play: the hook hauls who stands, misses who rolls, his horns toss

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob_butcher = @import("../../../entity/mob/butcher.zig");
const fight_mob_butcher = @import("butcher.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

fn room(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.butcher});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(off));
    return game;
}

fn until(game: *Game, phase: entity_mob_butcher.Phase) !void {
    for (0..200) |_| {
        if (entity_mob_butcher.phase_of(&game.mobs, 0) == phase) return;
        game.step(.empty);
    }
    return error.NeverCame;
}

test "who stands is hauled before him from every side, free again as he rears, tossed if he waits" {
    for ([_][2]i32{ .{ 90, 0 }, .{ -90, 0 }, .{ 0, 90 }, .{ 0, -90 } }) |off| {
        var game = room(off);
        const whole = game.vitals.health;
        try until(&game, .hauls);
        const caught = game.vitals.health;
        try t.expect(caught < whole and game.player.grip != null);
        try until(&game, .rears);
        game.step(.empty);
        try t.expectEqual(null, game.player.grip);
        const near = game.player.feet_middle();
        try t.expect(fixed.within(near, game.mobs.feet(0), fixed.sub(44)));
        for (0..entity_mob_butcher.gather_ticks + entity_mob_butcher.gapes_ticks + 12) |_| {
            game.step(.empty);
        }
        try t.expect(game.vitals.health < caught);
        const flown = fixed.distance(game.player.feet_middle(), near);
        try t.expect(flown > fixed.sub(20));
    }
}

test "a cut into the belly as he rears is a crack, and he does not gore" {
    var game = room(.{ 80, 0 });
    try until(&game, .hauls);
    const caught = game.vitals.health;
    try until(&game, .rears);
    while (!entity_mob_butcher.gapes(&game.mobs, 0)) game.step(.empty);
    _ = game.mobs.hit(0, game.player.feet_middle(), 10, 1);
    try t.expectEqual(1, game.mobs.shield[0].cracks);
    for (0..entity_mob_butcher.reel_ticks) |_| game.step(.empty);
    try t.expectEqual(caught, game.vitals.health);
}

test "the hook flies past who rolls through it and rings off a wall" {
    var game = room(.{ 80, 0 });
    try until(&game, .throws);
    const whole = game.vitals.health;
    game.player.set_mode(.roll);
    for (0..entity_mob_butcher.flies_ticks) |_| {
        game.player.mode_ticks = 8;
        game.step(.empty);
    }
    try t.expect(entity_mob_butcher.phase_of(&game.mobs, 0) != .hauls);
    try t.expectEqual(whole, game.vitals.health);

    var walled = room(.{ 100, 0 });
    try until(&walled, .throws);
    const between = fixed.px(walled.mobs.feet(0) + fixed.from_px(.{ 60, 0 }));
    walled.solid.set(@import("../../../entity/Mobs.zig").tile_index(.{
        @divFloor(between[0], 16), @divFloor(between[1], 16),
    }));
    try until(&walled, .returns);
    try t.expectEqual(whole, walled.vitals.health);
}

test "a guard takes the hook: no harm, he is pushed a step, it goes home; from behind it sits" {
    for ([_]bool{ true, false }) |faced| {
        var game = room(.{ 80, 0 });
        try until(&game, .throws);
        const whole = game.vitals.health;
        game.mobs.own.at(0).place = game.player.feet_middle();
        game.player.dir = if (faced) .left else .right;
        game.player.arms.guard = .{ .answer = .blocks, .front = true };
        fight_mob_butcher.turned(game.make_scene(), 0, null);
        const phase: entity_mob_butcher.Phase = if (faced) .returns else .hauls;
        try t.expectEqual(phase, entity_mob_butcher.phase_of(&game.mobs, 0));
        try t.expectEqual(faced, game.vitals.health == whole);
        try t.expectEqual(faced, game.player.grip == null);
        if (faced) try t.expect(game.player.knock[0] > 0);
    }
}

test "a player gone from the hook, dead or elsewhere, is let go" {
    var game = room(.{ 90, 0 });
    try until(&game, .hauls);
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ 0, 150 }));
    game.juice.hit_stop = 0;
    game.step(.empty);
    try t.expect(entity_mob_butcher.phase_of(&game.mobs, 0) != .hauls);
    game.step(.empty);
    try t.expectEqual(null, game.player.grip);
}
