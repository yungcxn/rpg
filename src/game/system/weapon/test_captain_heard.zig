//! the captain as he is heard, his ship aside: each sound on its tick, what is one, what is cut

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");
const test_captain = @import("test_captain.zig");
const test_heard = @import("test_heard.zig");

const Heard = test_heard.Heard;
const Actions = input_control.Actions;
const Said = struct { at: u32, word: []const u8, nth: usize = 0 };
const arm = "captain";
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const pair = [2][2]f32{ .{ 40, 0 }, .{ 70, 0 } };

// what he plays, in the order he plays it
const Log = struct {
    const most = 256;

    at: [most]u32 = undefined,
    // steps of the game, those a stop of the world takes with them
    step_of: [most]usize = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    steps: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: Actions) !void {
        test_captain.calms(game);
        game.vitals.stamina = (health.Vitals{}).stamina;
        try test_heard.listens(game, keys, arm, &log.set);
        log.steps += 1;
        for (game.sounds.slice()) |entry| {
            // what it was lent until it had its own
            for ([_]recipe.Id{ .swing, .thud, .slam, .clank, .kitty_blast }) |old| {
                try t.expect(entry.sound != old);
            }
            if (!std.mem.startsWith(u8, @tagName(entry.sound), arm ++ "_")) continue;
            log.at[log.n] = game.tick;
            log.step_of[log.n] = log.steps;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    // `ticks` of the game, a stop of the world is none
    fn run(log: *Log, game: *Game, keys: Actions, ticks: u32) !void {
        const until = game.tick + ticks;
        while (game.tick < until) try log.step(game, keys);
    }

    // a light pressed on and on until `move` is at its tick `tick`
    fn taps_to(log: *Log, game: *Game, move: combat.Move, tick: u32) !void {
        for (0..400) |k| {
            const player = &game.player;
            const there = player.mode == .attack and player.move == move;
            if (there and player.mode_ticks >= tick) return;
            try log.step(game, if (k % 6 < 2) light else .empty);
        }
        return error.NeverCame;
    }

    // exactly these of `level`, ticks counted from the first
    fn is(log: *const Log, level: u2, comptime wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {d} {t}\n", .{ level, log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        inline for (wanted, 0..) |one, i| {
            const own = arm_sound.id(arm ++ "_" ++ one.word, level - 1, one.nth);
            try t.expectEqual(own, log.sounds[i]);
            try t.expectEqual(one.at, log.at[i] - log.at[0]);
        }
    }
};

// the three lights and what comes of them, foes put there before the third
fn chained(level: u2, places: []const [2]f32) !Log {
    var game = try before_butt(level, places);
    var log: Log = .{};
    try log.run(&game, .empty, 120);
    return log;
}

fn before_butt(level: u2, places: []const [2]f32) !Game {
    var game = test_captain.captain(level, .right);
    test_captain.stands(&game, .crab, 2, @splat(.{ -120, 0 }));
    for (0..2) |i| game.mobs.hp[i] = 60_000;
    var log: Log = .{};
    try log.taps_to(&game, .light3, 10);
    try log.run(&game, .empty, 1);
    for (places, 0..) |off, i| test_captain.puts(&game, i, off);
    return game;
}

test "captain heard: stab, swing and butt, each with what it calls" {
    inline for (levels) |level| {
        var game = test_captain.captain(level, .right);
        var log: Log = .{};
        try log.taps_to(&game, .light3, 10);
        try log.run(&game, .empty, 110);
        try log.is(level, switch (level) {
            1 => &.{
                .{ .at = 0, .word = "fall" },   .{ .at = 2, .word = "stab" },
                .{ .at = 18, .word = "land" },  .{ .at = 23, .word = "breach" },
                .{ .at = 29, .word = "swing" }, .{ .at = 41, .word = "lash" },
                .{ .at = 58, .word = "butt" },  .{ .at = 80, .word = "slam" },
            },
            2 => &.{
                .{ .at = 0, .word = "fall" },    .{ .at = 2, .word = "stab" },
                .{ .at = 10, .word = "fall2" },  .{ .at = 18, .word = "land" },
                .{ .at = 23, .word = "breach" }, .{ .at = 28, .word = "land2" },
                .{ .at = 29, .word = "swing" },  .{ .at = 41, .word = "lash" },
                .{ .at = 58, .word = "butt" },   .{ .at = 80, .word = "slam" },
            },
            else => &.{
                .{ .at = 0, .word = "fall" },   .{ .at = 2, .word = "stab" },
                .{ .at = 10, .word = "fall2" }, .{ .at = 18, .word = "land" },
                .{ .at = 20, .word = "fall3" }, .{ .at = 23, .word = "breach" },
                .{ .at = 28, .word = "land2" }, .{ .at = 29, .word = "swing" },
                .{ .at = 38, .word = "land3" }, .{ .at = 41, .word = "lash" },
                .{ .at = 58, .word = "butt" },  .{ .at = 84, .word = "comet" },
                .{ .at = 102, .word = "slam" },
            },
        });
    }
}

test "captain heard: two taken by the butt are one grip and one slam" {
    inline for (levels) |level| {
        const log = try chained(level, &pair);
        try log.is(level, switch (level) {
            1, 2 => &.{
                .{ .at = 0, .word = "butt" },  .{ .at = 24, .word = "grip" },
                .{ .at = 50, .word = "slam" },
            },
            else => &.{
                .{ .at = 0, .word = "butt" },   .{ .at = 16, .word = "grip" },
                .{ .at = 26, .word = "comet" }, .{ .at = 44, .word = "slam" },
            },
        });
    }
}

test "captain heard: the comet strikes within its own sound, no stop of the world comes between" {
    var game = try before_butt(3, &pair);
    var log: Log = .{};
    for (0..120) |k| try log.step(&game, if (k % 6 < 2) light else .empty);
    const comet = std.mem.findScalar(recipe.Id, log.sounds[0..log.n], .captain_comet).?;
    const slam = std.mem.findScalar(recipe.Id, log.sounds[0..log.n], .captain_slam_3).?;
    try t.expectEqual(18, log.step_of[slam] - log.step_of[comet]);
}

fn looked(level: u2, ticks: u32) !Log {
    var game = test_captain.captain(level, .right);
    var log: Log = .{};
    try log.run(&game, light, ticks);
    try log.run(&game, .empty, 80);
    return log;
}

test "captain heard: the glass drawn, the order, then the arms and the ball" {
    inline for (levels) |level| {
        const log = try looked(level, 60);
        const orders = [_]Said{ .{ .at = 0, .word = "raise" }, .{ .at = 48, .word = "loose" } };
        const arms = switch (level) {
            1 => [_]Said{},
            2 => [_]Said{.{ .at = 80, .word = "arm" }},
            else => [_]Said{ .{ .at = 80, .word = "arm" }, .{ .at = 80, .word = "arm2" } },
        };
        try log.is(level, &(orders ++ arms ++ [_]Said{.{ .at = 82, .word = "struck" }}));
    }
}

fn tapped_twice(level: u2) !Log {
    var game = test_captain.captain(level, .right);
    var log: Log = .{};
    for (0..90) |k| try log.step(&game, if (k < 2 or (k >= 30 and k < 40)) heavy else .empty);
    try log.run(&game, .empty, 60);
    return log;
}

test "captain heard: her bow tapped twice, the second time another take" {
    inline for (levels) |level| {
        const log = try tapped_twice(level);
        try log.is(level, &.{
            .{ .at = 0, .word = "puff" },            .{ .at = 18, .word = "bow" },
            .{ .at = 32, .word = "shot" },           .{ .at = 37, .word = "puff", .nth = 1 },
            .{ .at = 44, .word = "bite" },           .{ .at = 55, .word = "bow", .nth = 1 },
            .{ .at = 69, .word = "shot", .nth = 1 }, .{ .at = 81, .word = "bite", .nth = 1 },
        });
    }
}

test "captain heard: struck before the pole points no bow comes, no gun is heard" {
    var game = test_captain.captain(2, .right);
    var log: Log = .{};
    try log.run(&game, heavy, 2);
    try log.run(&game, .empty, 13);
    hurt.take(game.make_scene(), 2, game.player.feet_middle() + fixed.from_px(.{ 20, 0 }));
    try log.run(&game, .empty, 60);
    try log.is(2, &.{.{ .at = 0, .word = "puff" }});
}

test "captain heard: his arms hold for the salvo, up and round their foes once each" {
    inline for ([_]u2{ 2, 3 }) |level| {
        var game = test_captain.captain(level, .right);
        test_captain.stands(&game, .crab, 2, .{ .{ 60, 0 }, .{ 74, 0 } });
        for (0..2) |i| game.mobs.hp[i] = 60_000;
        var log: Log = .{};
        for (0..220) |_| {
            game.runs.captain.lit_until[2] = game.tick + 60;
            for (0..2) |i| if (game.runs.captain.arms.of(@intCast(i)) == null) {
                test_captain.puts(&game, i, .{ 60 + 14 * @as(f32, @floatFromInt(i)), 0 });
            };
            try log.step(&game, heavy);
            if (log.n == 2) break;
        }
        try log.run(&game, .empty, 60);
        try log.is(level, &.{ .{ .at = 0, .word = "breach" }, .{ .at = 14, .word = "grip" } });
    }
}

// a level calls no more than its own balls and arms
const never = [_]recipe.Id{ .captain_fall2_1, .captain_land2_1, .captain_arm_1 };

test "captain heard: every sound of the set, a level only its own" {
    var all: Heard = .empty;
    for (levels) |level| {
        var heard: Heard = .empty;
        var game = test_captain.captain(level, .right);
        var log: Log = .{};
        try log.taps_to(&game, .light3, 10);
        heard.setUnion(log.set);
        for ([_]Log{
            try chained(level, &pair), try looked(level, 60), try tapped_twice(level),
        }) |one| heard.setUnion(one.set);
        all.setUnion(heard);
        // its 2 is the second arm's, no level
        try t.expectEqual(level == 3, heard.contains(.captain_arm2));
        heard.remove(.captain_arm2);
        try test_heard.only_its_own(heard, level);
    }
    try test_heard.all_but(all, arm, &never);
}
