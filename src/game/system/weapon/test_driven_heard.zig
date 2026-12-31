//! the sword as it is heard: each word on its tick, longer with every blow he takes, nothing lent

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const DrivenDin = @import("Driven/Din.zig");

const arm = "sunk_sword";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.driven, level);
    game.step(.empty);
    return game;
}

fn struck(game: *Game, log: *Log, times: usize) !void {
    const from = game.player.feet_middle() + fixed.from_px(.{ 30, 0 });
    for (0..times) |_| {
        game.vitals = .{};
        try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
        try log.run(game, .empty, 30);
    }
}

test "sunk sword heard: every blow he takes draws it out longer, left alone it sinks back" {
    var game = facing(3, far_off);
    var log: Log = .{};
    try log.run(&game, .empty, 40);
    try log.is(&.{});
    try struck(&game, &log, 4);
    try log.is(&.{ "drive1", "drive2", "drive3", "drive3" });
    log.n = 0;
    try log.run(&game, .empty, driven.sinks_after + 3 * driven.sinks_every);
    try log.is(&.{ "sink", "sink", "sink", "sink" });
}

test "sunk sword heard: who comes into the blow late is no louder" {
    var game = facing(1, 24);
    try test_heard.late_foe(&game, light, arm);
}

test "sunk sword heard: the thrust, whom it meets once, the second goes up; nobody there, no cut" {
    var near = facing(2, 24);
    var log: Log = .{};
    try log.run(&near, light, 1);
    try log.run(&near, .empty, 14);
    try log.run(&near, light, 1);
    try log.run(&near, .empty, 70);
    try log.is(&.{ "thrust", "hit1", "rip", "hit2" });
    var alone = facing(1, far_off);
    var silent: Log = .{};
    try silent.run(&alone, light, 1);
    try silent.run(&alone, .empty, 70);
    try silent.is(&.{"thrust"});
}

test "sunk sword heard: he hauls it through himself, at the last levels on up through them" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        var log: Log = .{};
        // let go as late as it is still a tap
        for ([_]usize{ 1, driven.hauls_at - 1 }) |held| {
            try log.run(&game, heavy, held);
            try log.run(&game, .empty, 120);
            if (level == 1) {
                try log.is(&.{ "grab", "haul_great", "hit2" });
            } else try log.is(&.{ "grab", "haul_great", "hit2", "rip" });
            log.n = 0;
        }
    }
}

test "sunk sword heard: it bends a stage at a time, he falls, it is buried and not heard to sink" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 24);
        var log: Log = .{};
        try struck(&game, &log, 2);
        log.n = 0;
        try log.run(&game, heavy, 120);
        try log.run(&game, .empty, 100);
        try log.is(switch (level) {
            1 => &.{ "grab", "bend1", "fall", "bury_great" },
            2 => &.{ "grab", "bend1", "bend2", "fall", "bury_great" },
            else => &.{ "grab", "bend1", "bend2", "bend3", "fall", "bury_great" },
        });
    }
}

test "sunk sword heard: leaning on them is one sound till he throws them off" {
    var game = facing(1, 26);
    var log: Log = .{};
    try log.run(&game, light, 60);
    const loop = @backingInt(recipe.Id.sunk_sword_lean_hold_1);
    try t.expectEqual(loop, game.sounds.held[DrivenDin.slot].loop);
    log.n = 0;
    try log.run(&game, .empty, 60);
    try t.expectEqual(Held.none, game.sounds.held[DrivenDin.slot].loop);
    try log.is(&.{"throw"});
}

test "sunk sword heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), 24);
        // a row of three
        for (0..3) |_| {
            try log.run(&game, light, 1);
            while (game.player.mode_ticks != 24) try log.run(&game, .empty, 1);
        }
        if (level == 3) {
            const row = [_][]const u8{ "thrust", "hit1", "rip", "hit2", "rip", "land_great" };
            try log.is(&row);
        }
        log.n = 0;
        for ([_]usize{ 1, 130 }) |held| {
            try log.run(&game, .empty, 120);
            try log.run(&game, heavy, held);
            try log.run(&game, .empty, 150);
            log.n = 0;
        }
        try log.run(&game, light, 80);
        try log.run(&game, .empty, 100);
        log.n = 0;
        var alone = facing(@intCast(level), far_off);
        try struck(&alone, &log, 3);
        try log.run(&alone, .empty, driven.sinks_after);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // no such blow, no stage so deep at that level
    try test_heard.every_word(all, arm, &.{
        .sunk_sword_rip_1,   .sunk_sword_land_great_1, .sunk_sword_land_great_2,
        .sunk_sword_bend2_1, .sunk_sword_bend3_1,      .sunk_sword_bend3_2,
    });
}
