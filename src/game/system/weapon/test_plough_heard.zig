//! the plough as it is heard: torn open root by root, one crack of wheat, its rattle in no wind

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_plough = @import("../../fight/form/zombie/plough.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const PloughDin = @import("Plough/Din.zig");

const own = fight_form_zombie_plough;
const arm = "root_plough";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

// mob 0 stands `px` ahead of him, below 0 behind
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.plough, level);
    game.player.zombie.held.set = .plough;
    game.step(.empty);
    return game;
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[PloughDin.slot].loop;
}

test "root plough heard: roots tear up to him, who stood there falls, his heel brings the wheat" {
    for (1..4) |level| for ([_]i32{ far_off, -30 }) |px| {
        var game = facing(@intCast(level), px);
        var log: Log = .{};
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 60);
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 60);
        try log.is(if (px == far_off)
            &.{ "taut", "tear", "stop", "heel", "stamp", "wheat_great" }
        else
            &.{ "taut", "tear", "hit", "stop", "heel", "stamp", "wheat_great" });
    };
}

test "root plough heard: no furrow, no wheat: only his heel, only the rope" {
    var game = facing(1, far_off);
    var log: Log = .{};
    try log.run(&game, heavy, 1);
    try log.run(&game, .empty, 60);
    try log.is(&.{ "heel", "stamp" });
    log.n = 0;
    try log.run(&game, heavy, 90);
    try log.run(&game, .empty, 60);
    try log.is(&.{ "heel", "taut", "stamp" });
}

test "root plough heard: it tears on as long as he goes, held the ears press up a stage at a time" {
    const loops = [_]recipe.Id{
        .root_plough_pull_hold_1, .root_plough_pull_hold_2, .root_plough_pull_hold_3,
    };
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try log.run(&game, light, 90);
        try t.expectEqual(own.pulls, game.player.move);
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        try log.run(&game, .empty, 30);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(&.{ "taut", "stop" });
        log.n = 0;
        try log.run(&game, heavy, 90);
        try log.run(&game, .empty, 60);
        try log.is(if (level == 3)
            &.{ "heel", "press1", "press2", "press3", "burst_great" }
        else
            &.{ "heel", "press1", "press2", "burst_great" });
    }
}

test "root plough heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), -30);
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 60);
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 60);
        // as if he had just walked into what stands there
        for (&game.runs.plough.fields.all) |*field| field.met = .empty;
        try log.run(&game, .empty, 2);
        try log.run(&game, light, 90);
        try log.run(&game, .empty, 30);
        try log.run(&game, heavy, 90);
        try log.run(&game, .empty, 60);
        log.n = 0;
        // he turns round with it, all of it withers
        try log.run(&game, Input.initOne(.left), 1);
        try log.run(&game, .empty, 740);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // the third stage is the last one's
    try test_heard.every_word(all, arm, &.{ .root_plough_press3_1, .root_plough_press3_2 });
}
