//! the shovel as it is heard: the bell answers his digging, the hill has its own words

const std = @import("std");
const t = std.testing;
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_zombie_shovel = @import("../../fight/form/zombie/shovel.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");

const arm = "grave_shovel";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;
// a held heavy that has every stage
const all_round = 190;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.shovel, level);
    game.player.zombie.held.set = .shovel;
    game.step(.empty);
    return game;
}

test "grave shovel heard: the more lies on it the wilder the bell, then all of it flies" {
    var game = facing(1, 30);
    var log: Log = .{};
    for (0..3) |_| {
        try log.run(&game, light, 1);
        try log.run(&game, .empty, 60);
    }
    try log.is(&.{ "dig", "hit1", "dig", "hit2", "dig", "hit3" });
    var alone = facing(1, far_off);
    var silent: Log = .{};
    try silent.run(&alone, light, 1);
    try silent.run(&alone, .empty, 60);
    try silent.run(&alone, heavy, 1);
    try silent.run(&alone, .empty, 80);
    try silent.is(&.{ "dig", "swing", "fling_great" });
}

test "grave shovel heard: who comes into the blow late is no louder" {
    var game = facing(1, 30);
    try test_heard.late_foe(&game, light, arm);
}

test "grave shovel heard: light held, a scoop and a toss a round" {
    var game = facing(2, far_off);
    var log: Log = .{};
    try log.run(&game, light, 80);
    try log.run(&game, .empty, 40);
    try t.expect(log.n >= 8);
    for (log.said[1..log.n], log.said[0 .. log.n - 1]) |now, before| {
        try t.expect(!std.mem.eql(u8, now, before));
    }
}

test "grave shovel heard: a bell a round, then the hill: it swells, breaks out, sinks" {
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try log.run(&game, heavy, all_round);
        const held = log.n;
        // he takes it back first, a tap or not
        for ([_][]const u8{ "swing", "round1", "round2" }, log.said[0..3]) |word, said| {
            try t.expectEqualStrings(word, said);
        }
        for (log.said[3..held]) |said| {
            try t.expectEqualStrings(if (level == 1) "round2" else "round3", said);
        }
        // he goes round to the end of the round he is in
        while (game.player.move != fight_form_zombie_shovel.drives) {
            try log.run(&game, .empty, 1);
        }
        log.n = 0;
        // the first tick of it was heard already
        try log.run(&game, .empty, 600);
        const wanted: []const []const u8 = switch (level) {
            1 => &.{ "plant_great", "swell", "hill_great", "sink" },
            2 => &.{ "plant_great", "swell", "hill_great", "boards_great", "sink" },
            else => &.{ "plant_great", "swell", "hill_great", "skulls_great", "sink" },
        };
        try log.is(wanted);
    }
}

test "grave shovel heard: what flies into the hill rings the bell once, a new round sinks it" {
    var game = facing(3, far_off);
    var log: Log = .{};
    try log.run(&game, heavy, all_round);
    while (game.shots.mound == null) try log.run(&game, .empty, 1);
    try log.run(&game, .empty, 60);
    log.n = 0;
    const from = game.shots.mound.?.at + fixed.from_px(.{ 60, -8 });
    game.shots.spawn(.arrow, .mob, from, .{ -fixed.one, 0 }, 5);
    try log.run(&game, .empty, 40);
    try log.is(&.{"block"});
    log.n = 0;
    try log.run(&game, heavy, fight_form_zombie_shovel.flings_at);
    try log.is(&.{ "swing", "sink" });
}

test "grave shovel heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), 30);
        for (0..3) |_| {
            try log.run(&game, light, 1);
            try log.run(&game, .empty, 60);
        }
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 90);
        try log.run(&game, light, 60);
        try log.run(&game, .empty, 60);
        log.n = 0;
        try log.run(&game, heavy, all_round);
        while (game.shots.mound == null) try log.run(&game, .empty, 1);
        const from = game.shots.mound.?.at + fixed.from_px(.{ 60, -8 });
        game.shots.spawn(.arrow, .mob, from, .{ -fixed.one, 0 }, 5);
        try log.run(&game, .empty, 500);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // a round a stage and one more
    try test_heard.every_word(all, arm, &.{.grave_shovel_round3_1});
}
