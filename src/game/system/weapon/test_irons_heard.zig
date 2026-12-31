//! the irons as they are heard: a bolt a throw, a cell door a blow, somebody walks behind him

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_irons = @import("../../fight/form/zombie/irons.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const test_irons = @import("test_irons.zig");
const IronsDin = @import("Irons/Din.zig");

const arm = "wall_irons";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.irons, level);
    game.player.zombie.held.set = .irons;
    game.step(.empty);
    return game;
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[IronsDin.slot].loop;
}

fn blow(game: *Game, log: *Log, key: Input) !void {
    try log.run(game, key, 1);
    try log.run(game, .empty, 40);
}

test "wall irons heard: a bolt as it leaves, a door on whom it meets, harder the hotter it is" {
    var game = facing(1, 34);
    var log: Log = .{};
    for (1..4) |_| {
        try blow(&game, &log, light);
        game.runs.irons.hung.load.heat = @floatFromInt(@min(2, log.count("jerk1") * 2));
    }
    try t.expectEqualStrings("jerk1", log.said[0]);
    try t.expectEqualStrings("hit1", log.said[1]);
    try t.expect(log.count("jerk3") > 0);
    var alone = facing(1, far_off);
    var silent: Log = .{};
    try blow(&alone, &silent, light);
    try silent.is(&.{"jerk1"});
}

test "wall irons heard: a wall in their way rings" {
    var game = facing(1, far_off);
    test_irons.walled(&game);
    var log: Log = .{};
    try blow(&game, &log, light);
    try log.is(&.{ "jerk1", "drop" });
}

test "wall irons heard: somebody walks behind him as he runs and stops as he does" {
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try log.run(&game, light, 60);
        try t.expectEqual(fight_form_zombie_irons.hauls, game.player.move);
        const loops = [_]recipe.Id{
            .wall_irons_run_hold_1, .wall_irons_run_hold_2, .wall_irons_run_hold_3,
        };
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        // hot through and through
        try log.run(&game, light, 40);
        log.n = 0;
        try log.run(&game, .empty, 60);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(if (level == 3) &.{ "stop", "along" } else &.{"stop"});
    }
}

test "wall irons heard: down with it every door falls shut, turned with it flies and lands" {
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 90);
        try log.is(&.{ "heave", "slam_great" });
        log.n = 0;
        try log.run(&game, heavy, 100);
        try t.expectEqual(fight_form_zombie_irons.whirls, game.player.move);
        const loops = [_]recipe.Id{
            .wall_irons_whirl_hold_1, .wall_irons_whirl_hold_2, .wall_irons_whirl_hold_3,
        };
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        log.n = 0;
        try log.run(&game, .empty, 120);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(if (level == 3)
            &.{ "fly", "land_great", "along" }
        else
            &.{ "fly", "land_great" });
    }
}

test "wall irons heard: cut short as he turns they fall and are bolted" {
    var game = facing(1, far_off);
    var log: Log = .{};
    try log.run(&game, heavy, 80);
    try t.expectEqual(fight_form_zombie_irons.whirls, game.player.move);
    log.n = 0;
    game.player.set_mode(.idle);
    try log.run(&game, .empty, 40);
    try t.expectEqualStrings("calm", log.said[0]);
    try t.expectEqual(0, log.count("fly"));
}

test "wall irons heard: every sound of them plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        for (0..4) |heat| {
            var game = facing(@intCast(level), 34);
            game.runs.irons.hung.load.heat = @floatFromInt(heat);
            for (0..2) |_| try blow(&game, &log, light);
            log.n = 0;
        }
        var near_wall = facing(@intCast(level), far_off);
        test_irons.walled(&near_wall);
        try blow(&near_wall, &log, light);
        var game = facing(@intCast(level), 44);
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 90);
        try log.run(&game, heavy, 100);
        try log.run(&game, .empty, 160);
        try log.run(&game, light, 100);
        try log.run(&game, .empty, 160);
        try log.run(&game, heavy, 80);
        game.player.set_mode(.idle);
        try log.run(&game, .empty, 60);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // only the last level takes him along
    try test_heard.every_word(all, arm, &.{ .wall_irons_along_1, .wall_irons_along_2 });
}
