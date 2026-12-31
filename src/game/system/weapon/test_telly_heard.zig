//! the old screen as it is heard: a word more with the cable, somebody comes out a step at a time

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_zombie_telly = @import("../../fight/form/zombie/telly.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const TellyDin = @import("Telly/Din.zig");

const arm = "old_screen";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.telly, level);
    game.player.zombie.held.set = .telly;
    game.step(.empty);
    return game;
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[TellyDin.slot].loop;
}

// px from his feet the set comes round in, by the cable let out
const rings = [3]f32{ 32, 42, 52 };

// three swings, each with more of the cable; `px`: where the foe stands in each
fn row(game: *Game, log: *Log, px: [3]f32) !void {
    for (px, 0..) |ahead, nth| {
        const off = fixed.to_float(game.mobs.feet(0) - game.player.feet_middle());
        game.mobs.pos[0] += fixed.from_floats(.{ ahead - off[0], -off[1] });
        try log.run(game, light, 1);
        try log.run(game, .empty, if (nth == 0) 45 else 42);
    }
}

test "old screen heard: a swing and a word a blow, harder with more of the cable" {
    var near = facing(2, 34);
    var log: Log = .{};
    try row(&near, &log, rings);
    try log.is(&.{ "swing1", "hit1", "swing2", "hit2", "swing3", "hit3" });
    var alone = facing(1, far_off);
    var silent: Log = .{};
    try row(&alone, &silent, @splat(far_off));
    try silent.run(&alone, .empty, 90);
    try silent.is(&.{ "swing1", "swing2", "swing3", "down" });
}

test "old screen heard: who comes into the blow late is no louder" {
    var game = facing(1, 34);
    try test_heard.late_foe(&game, light, arm);
}

test "old screen heard: round him it is one sound and passes once a turn, let go it runs down" {
    var game = facing(2, far_off);
    var log: Log = .{};
    try log.run(&game, light, 170);
    try t.expectEqual(fight_form_zombie_telly.whirls, game.player.move);
    try t.expectEqual(@backingInt(recipe.Id.old_screen_whirl_hold), loop_of(&game));
    const turns = log.count("pass");
    try t.expect(turns >= 3 and turns <= 4);
    log.n = 0;
    while (game.player.move == fight_form_zombie_telly.whirls) try log.run(&game, .empty, 1);
    try log.run(&game, .empty, 1);
    try t.expectEqual(Held.none, loop_of(&game));
    try log.run(&game, .empty, 100);
    try t.expectEqualStrings("slow", log.said[log.n - 2]);
    try t.expectEqualStrings("down", log.said[log.n - 1]);
}

test "old screen heard: the slam, then the face speaks before it strikes" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 44);
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 170);
        const wanted = [_][]const u8{ "heave", "slam_great", "picture", "hit1" };
        for (wanted, log.said[0..wanted.len]) |word, said| {
            try t.expectEqualStrings(word, said);
        }
        try t.expectEqual(level, log.count("hit1"));
        try t.expectEqual(1, log.count("down"));
    }
}

test "old screen heard: held nothing heaves, it comes nearer a stage at a time, then it is out" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 48);
        var log: Log = .{};
        try log.run(&game, heavy, 230);
        try t.expectEqual(0, log.count("heave"));
        try t.expectEqual(1, log.count("set"));
        try t.expectEqual(1, log.count("out1"));
        try t.expectEqual(@intFromBool(level > 1), log.count("out2"));
        try t.expectEqual(@intFromBool(level > 2), log.count("out3"));
        try t.expect(log.count("take") > 0);
        log.n = 0;
        try log.run(&game, .empty, 330);
        try t.expectEqualStrings("go_great", log.said[0]);
        try t.expect(log.count("ran") > 0 and log.count("step") > 1);
        const outs: usize = if (level == 3) 3 else 1;
        try t.expectEqual(outs, log.count("in"));
        // she of the second level runs back into it whole
        try t.expectEqual(if (level == 2) 0 else outs, log.count("apart"));
        try t.expectEqual(log.count("apart"), log.count("home"));
    }
}

test "old screen heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), 34);
        try row(&game, &log, rings);
        try log.run(&game, light, 90);
        try log.run(&game, .empty, 150);
        log.n = 0;
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 170);
        log.n = 0;
        // let go at the first stage, then at the last with a foe to hold, then with none
        for ([_]usize{ 90, 230, 230 }, [_]i32{ 48, 48, far_off }) |held, px| {
            var open = facing(@intCast(level), px);
            try log.run(&open, heavy, held);
            try log.run(&open, .empty, 330);
            log.n = 0;
        }
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // no such stage at that level; the ground is torn from the second stage on
    try test_heard.every_word(all, arm, &.{
        .old_screen_out2_1, .old_screen_out3_1, .old_screen_out3_2, .old_screen_claw_1,
    });
}
