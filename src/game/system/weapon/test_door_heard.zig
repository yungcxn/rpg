//! the door as it is heard: each word on its tick, more knocks back a blow, nothing lent

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const fight_form_zombie_door = @import("../../fight/form/zombie/door.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const DoorDin = @import("Door/Din.zig");

const Heard = test_heard.Heard;
const arm = "rotten_door";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.door, level);
    game.player.zombie.held.set = .door;
    game.player.zombie.door.stands = fight_form_zombie_door.takes;
    game.player.zombie.door.calm = 0;
    game.step(.empty);
    return game;
}

test "rotten door heard: the gap, the fist, whom it meets, shut again; nobody there, no blow" {
    var near = facing(1, 24);
    var log: Log = .{};
    try log.run(&near, light, 1);
    try log.run(&near, .empty, 70);
    try log.is(&.{ "open", "fist", "hit", "shut" });
    var far = facing(1, 90);
    var alone: Log = .{};
    try alone.run(&far, light, 1);
    try alone.run(&far, .empty, 70);
    try alone.is(&.{ "open", "fist", "shut" });
}

test "rotten door heard: who comes into the blow late is no louder" {
    var game = facing(1, 24);
    try test_heard.late_foe(&game, light, arm);
}

test "rotten door heard: it falls once however many it meets, he hauls it up" {
    var game = facing(2, 34);
    var log: Log = .{};
    try log.run(&game, heavy, 1);
    try log.run(&game, .empty, 120);
    try log.is(&.{ "lean", "slam_great", "lift" });
}

test "rotten door heard: every blow it keeps is answered by one knock more, till they are out" {
    var game = facing(3, 60);
    var log: Log = .{};
    const from = game.player.feet_middle() + fixed.from_px(.{ 30, 0 });
    for (0..4) |_| {
        game.vitals = .{};
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        try log.run(&game, .empty, 30);
    }
    try log.is(&.{ "knock1", "knock2", "knock3", "knock3" });
    log.n = 0;
    try log.run(&game, heavy, 130);
    try log.run(&game, .empty, 200);
    try log.is(&.{
        "lean", "press1", "press2", "press3", "jump", "slam_great", "burst_great", "lift",
    });
    game.vitals = .{};
    log.n = 0;
    try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
    try log.run(&game, .empty, 30);
    try log.is(&.{"knock1"});
}

test "rotten door heard: taken out of his hands before its dents burst it stays silent later" {
    var game = facing(1, 60);
    var log: Log = .{};
    try log.run(&game, heavy, 130);
    try log.run(&game, .empty, fight_form_zombie_door.leap_at + 2);
    try t.expect(game.runs.door.din.bursts_at != null);
    game.player.set_mode(.idle);
    game.player.zombie.held.set = .sword;
    try log.run(&game, .empty, 60);
    game.player.zombie.held.set = .door;
    log.n = 0;
    try log.run(&game, .empty, 60);
    try log.is(&.{});
    try t.expectEqual(null, game.runs.door.din.bursts_at);
}

test "rotten door heard: he pushes, one sound that ends as he lets go" {
    var game = facing(1, 26);
    var log: Log = .{};
    try log.run(&game, light, 100);
    const loop = @backingInt(recipe.Id.rotten_door_push_hold_1);
    try t.expectEqual(loop, game.sounds.held[DoorDin.slot].loop);
    log.n = 0;
    try log.run(&game, .empty, 40);
    try t.expectEqual(Held.none, game.sounds.held[DoorDin.slot].loop);
    try log.is(&.{"shove"});
}

test "rotten door heard: a heavy blow knocks it over onto him; every sound of it plays" {
    var all: Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        for ([_]input_control.Actions{ light, heavy }) |key| for ([_]usize{ 1, 130 }) |held| {
            var game = facing(@intCast(level), 26);
            try log.run(&game, key, held);
            try log.run(&game, .empty, 200);
            try log.run(&game, key, 1);
            try log.run(&game, .empty, 150);
            log.n = 0;
        };
        // two blows in a row are two takes
        var game = facing(@intCast(level), 24);
        for (0..3) |_| {
            try log.run(&game, light, 1);
            try log.run(&game, .empty, 80);
        }
        log.n = 0;
        const from = game.player.feet_middle() + fixed.from_px(.{ 30, 0 });
        for ([_]u16{ 5, 5, 5, 5, 30 }) |harm| {
            game.vitals = .{};
            try t.expect(hurt.by_mob(game.make_scene(), harm, from, .claw));
            try log.run(&game, .empty, if (harm > 5) 130 else 30);
        }
        try log.is(&.{
            "knock1", "knock2", "knock3", "knock3", "blow_great", "crush_great", "lift",
        });
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // no stage so deep at that level
    try test_heard.every_word(all, arm, &.{
        .rotten_door_press2_1, .rotten_door_press3_1, .rotten_door_press3_2,
    });
}
