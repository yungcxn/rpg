//! the candelabra as it is heard: it ticks as he pushes it, a blow is iron, a silence, then a nail

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_zombie_candelabra = @import("../../fight/form/zombie/candelabra.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const CandelabraDin = @import("Candelabra/Din.zig");

const own = fight_form_zombie_candelabra;
const arm = "nail_candelabra";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.candelabra, level);
    game.player.zombie.held.set = .candelabra;
    game.step(.empty);
    return game;
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[CandelabraDin.slot].loop;
}

test "nail candelabra heard: iron as it falls, wax on whom it met, he hauls it up again" {
    for (1..4) |level| for ([_]i32{ far_off, 40 }) |px| {
        var game = facing(@intCast(level), px);
        var log: Log = .{};
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 170);
        const met = px != far_off;
        if (level < 3) try log.is(if (met)
            &.{ "lean", "fall", "fell_great", "wax", "raise", "stand" }
        else
            &.{ "lean", "fall", "fell_great", "raise", "stand" });
        // the last one's wheel leaves its trunk and comes home
        if (level == 3) try log.is(if (met)
            &.{ "lean", "fall", "roll", "fell_great", "wax", "rolled", "raise", "stand" }
        else
            &.{ "lean", "fall", "roll", "fell_great", "rolled", "raise", "stand" });
    };
}

test "nail candelabra heard: light again it goes round low, once more it is torn up" {
    var game = facing(2, far_off);
    var log: Log = .{};
    for (0..3) |_| {
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 54);
    }
    try log.run(&game, .empty, 100);
    try t.expectEqual(1, log.count("fell_great"));
    try t.expectEqual(1, log.count("sweep"));
    try t.expectEqual(1, log.count("lies"));
    try t.expectEqual(1, log.count("blaze_great"));
    try t.expectEqualStrings("stand", log.said[log.n - 1]);
}

test "nail candelabra heard: it ticks as long as he pushes it, a stroke for each row of fires" {
    const loops = [_]recipe.Id{
        .nail_candelabra_push_hold_1, .nail_candelabra_push_hold_2, .nail_candelabra_push_hold_3,
    };
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try log.run(&game, light, 90);
        try t.expectEqual(own.pushes, game.player.move);
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        try log.run(&game, .empty, 60);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(&.{ "lean", "run", "run", "stop" });
    }
}

test "nail candelabra heard: rammed down and up again, its nails drawn back, the hour is struck" {
    var game = facing(1, far_off);
    var log: Log = .{};
    try log.run(&game, heavy, 1);
    try log.run(&game, .empty, 100);
    try log.is(&.{ "lift", "ram_great", "raise", "stand" });
    log.n = 0;
    try log.run(&game, heavy, 90);
    try log.run(&game, .empty, 60);
    try log.is(&.{ "lift", "draw", "lit" });
}

test "nail candelabra heard: it falls on a big one, light again its foot turns on him" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 46);
        test_util.become(&game, 0, .ogre);
        test_util.still(&game, 0);
        game.mobs.hp[0] = 5000;
        game.mobs.pos[0] += game.player.feet_middle() + fixed.from_px(.{ 46, 0 }) -
            game.mobs.feet(0);
        for (0..2) |_| game.step(.empty);
        var log: Log = .{};
        try log.run(&game, light, 1);
        try t.expectEqual(own.fells_big, game.player.move);
        try log.run(&game, .empty, 44);
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 50);
        try t.expectEqual(own.grinds, game.player.move);
        try t.expectEqual(1, log.count("fell_great"));
        try t.expectEqual(1, log.count("hit"));
        try t.expectEqual(1, log.count("roll"));
        try t.expect(log.count("wax") > 1);
    }
}

test "nail candelabra heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        for ([_]i32{ far_off, 40 }) |px| {
            var game = facing(@intCast(level), px);
            for (0..3) |nth| {
                try log.run(&game, light, 1);
                // the last one's wheel comes home first
                const rolls = level == 3 and nth == 0;
                try log.run(&game, .empty, if (rolls) 92 else 54);
            }
            try log.run(&game, .empty, 100);
            log.n = 0;
        }
        var game = facing(@intCast(level), far_off);
        try log.run(&game, light, 90);
        try log.run(&game, .empty, 60);
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 100);
        try log.run(&game, heavy, 90);
        try log.run(&game, .empty, 60);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // the lesser ones have no wheel, their foot turns on a big one alone
    try test_heard.every_word(all, arm, &.{ .nail_candelabra_roll_1, .nail_candelabra_roll_2 });
}
