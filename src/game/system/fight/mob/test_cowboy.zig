//! the zombie cowboy played: ridden down, roped, his rope cut, the bike sent home over him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_cowboy = @import("../../../entity/mob/cowboy.zig");
const fight_mob_cowboy = @import("cowboy.zig");
const test_util = @import("../../test_util.zig");
const game_overworld = @import("../../../overworld.zig");

const t = std.testing;
const Phase = entity_mob_cowboy.Phase;

fn arena() Game {
    var game = Game.init();
    test_util.arena(&game, &.{game_overworld.built.mob_homes[0]}, &.{.cowboy});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    game.player.pos += game.mobs.feet(0) + fixed.from_px(.{ -90, 0 }) - game.player.feet_middle();
    return game;
}

fn until(game: *Game, phase: Phase) !void {
    for (0..3000) |_| {
        if (entity_mob_cowboy.phase_of(&game.mobs, 0) == phase) return;
        game.step(.{});
    }
    return error.NeverComes;
}

fn bike(game: *const Game) ?usize {
    const kinds = game.loose.kind[0..game.loose.n];
    return for (kinds, 0..) |kind, k| {
        if (fight_mob_cowboy.is_bike(kind)) break k;
    } else null;
}

test "who stands is ridden down, then roped, slowed, dragged and torn off his feet" {
    var game = arena();
    const whole = game.vitals.health;
    try until(&game, .skids);
    const ridden = game.vitals.health;
    try t.expect(ridden < whole);
    try until(&game, .slack);
    try t.expectEqual(1, game.statuses.stacks(.player, .slow));
    try until(&game, .taut);
    const at = game.player.feet_middle();
    try until(&game, .skids);
    try t.expect(fixed.distance(at, game.player.feet_middle()) > fixed.sub(20));
    try t.expect(game.vitals.health < ridden);
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "a blade on the taut rope cracks him from any side, one swung in the hanging loop does not" {
    for ([_][2]i32{ .{ 80, 0 }, .{ -80, 0 }, .{ 10, 80 }, .{ -10, -80 } }) |off| {
        for ([_]bool{ false, true }) |hacks| {
            var game = arena();
            game.mobs.pos[0] += game.player.feet_middle() + fixed.from_px(off) - game.mobs.feet(0);
            entity_mob_cowboy.lands(&game.mobs, 0, true, 1);
            for (0..16) |_| game.step(.{});
            if (hacks) game.player.set_mode(.attack);
            game.step(.{});
            try t.expectEqual(hacks, entity_mob_cowboy.tangled(&game.mobs, 0));
            try until(&game, .taut);
            const hand = game.player.feet_middle() + fixed.from_px(.{ @divTrunc(off[0], 6), 0 });
            const lifted = @divTrunc(off[1], 5) - 10;
            const blade = fixed.box_about(hand + fixed.from_px(.{ 0, lifted }), .{ 24, 20 });
            fight_mob_cowboy.cut_back(game.make_scene(), blade);
            try t.expectEqual(@as(u2, @intFromBool(!hacks)), game.mobs.shield[0].cracks);
        }
    }
}

test "a press at the taut rope parts it whatever the arm, one away from him does not" {
    for ([_]bool{ true, false }) |at_him| {
        var game = arena();
        entity_mob_cowboy.lands(&game.mobs, 0, true, 1);
        try until(&game, .taut);
        game.player.dir = if (at_him) .right else .left;
        for (0..18) |_| {
            var scene = game.make_scene();
            scene.held = .initOne(.attack);
            game.player.dir = if (at_him) .right else .left;
            if (entity_mob_cowboy.phase_of(&game.mobs, 0) != .taut) break;
            fight_mob_cowboy.turned(scene, 0, null);
        }
        const cracks = game.mobs.shield[0].cracks;
        try t.expectEqual(@as(u2, @intFromBool(at_him)), cracks);
    }
}

test "off his bike it comes back when he calls; a blow sends it over him, else he rides again" {
    for ([_]bool{ true, false }) |strikes| {
        var game = arena();
        for (0..2) |_| game.mobs.shield[0].crack();
        entity_mob_cowboy.lands(&game.mobs, 0, true, 1);
        try until(&game, .taut);
        try t.expect(entity_mob_cowboy.cut(&game.mobs, 0));
        try until(&game, .crawls);
        while (game.loose.kind[bike(&game).?] != .bike_waits) game.step(.{});
        const k = bike(&game).?;
        try t.expect(fixed.distance(game.loose.at[k], game.mobs.feet(0)) > fixed.sub(30));
        if (!strikes) {
            try until(&game, .rides);
            try t.expectEqual(2, game.mobs.shield[0].cracks);
            game.step(.{});
            try t.expectEqual(null, bike(&game));
            continue;
        }
        const box = fixed.box_about(game.loose.at[k] - fixed.from_px(.{ 0, 8 }), .{ 16, 16 });
        fight_mob_cowboy.cut_back(game.make_scene(), box);
        for (0..60) |_| if (game.mobs.alive(0)) game.step(.{});
        try t.expect(!game.mobs.alive(0));
        for (0..3) |_| game.step(.{});
        var bits: usize = 0;
        for (game.loose.kind[0..game.loose.n]) |kind| bits += @intFromBool(kind == .ride_bit);
        try t.expectEqual(6, bits);
    }
}

test "a full field takes no bike: he is in the saddle again and nothing hangs" {
    var game = arena();
    for (0..2) |_| game.mobs.shield[0].crack();
    entity_mob_cowboy.lands(&game.mobs, 0, true, 1);
    try until(&game, .taut);
    for (0..Loose.max) |_| game.loose.add(.{ .kind = .relic, .at = .{ 0, 0 }, .by = 0 });
    try t.expect(entity_mob_cowboy.cut(&game.mobs, 0));
    try until(&game, .rides);
}
