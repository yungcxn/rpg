//! the cyborg's fork played: keys in, foes on the ground

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Fork = @import("Fork.zig");
const entity_mob = @import("../../entity/mob.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const t = std.testing;

const Foe = struct { ahead: i32, kind: entity_mob.Kind = .crab };

// him on open ground with the fork at `level`, still foes that far ahead of him
fn start(level: u2, comptime foes: []const Foe) Game {
    var game: Game = Game.init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(.fork, level);
    game.player.arms.held = .fork;
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    game.player.dir = .right;
    var homes: [foes.len][2]i32 = undefined;
    var kinds: [foes.len]entity_mob.Kind = undefined;
    for (foes, &homes, &kinds) |one, *home, *kind| {
        const px = fixed.px(at);
        home.* = .{ px[0] + one.ahead - 8, px[1] - 12 };
        kind.* = one.kind;
    }
    test_util.arena(&game, &homes, &kinds);
    for (foes, 0..) |one, i| {
        const stands: @Vector(2, i32) = .{ game.mobs.middle(i)[0], game.mobs.foot_y(i) };
        game.mobs.pos[i] += game.player.feet_middle() + fixed.from_px(.{ one.ahead, 0 }) - stands;
        test_util.still(&game, i);
    }
    return game;
}

fn run(game: *Game, action: ?input_control.Action, ticks: usize) void {
    for (0..ticks) |_| {
        // a foe that lives on strikes nothing: the blows are what is measured
        for (0..game.mobs.n) |i| {
            const state = game.mobs.state[i];
            if (state != .down and state != .stagger and state != .open) test_util.still(game, i);
        }
        game.step(if (action) |own| .initOne(own) else .empty);
    }
}

fn waves(game: *const Game) u2 {
    return game.runs.fork.tone.waves;
}

fn swing(game: *Game) void {
    run(game, .attack, 1);
    run(game, null, 50);
}

test "every blow is a wave more, at three the next takes a hot crab apart and one wave, any level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = start(level, &.{.{ .ahead = 24 }});
        const whole = game.mobs.hp[0];
        for (1..4) |n| {
            swing(&game);
            try t.expectEqual(@as(u2, @intCast(n)), waves(&game));
            try t.expect(game.mobs.alive(0));
        }
        try t.expectEqual(@as(f32, 1), game.runs.fork.ringing(0));
        game.mobs.hp[0] = whole;
        game.mobs.shield[0].heat();
        swing(&game);
        try t.expect(!game.mobs.alive(0));
        try t.expect(game.runs.fork.torn[0].live);
        try t.expectEqual(@as(u2, 2), waves(&game));
    }
}

test "a big one is never taken apart: a plate costs two waves, it stands" {
    var game = start(1, &.{.{ .ahead = 24, .kind = test_util.big }});
    for (0..4) |_| swing(&game);
    try t.expect(game.mobs.alive(0));
    try t.expectEqual(@as(u2, 1), waves(&game));
    try t.expect(!game.runs.fork.torn[0].live);
}

test "two quiet seconds take a wave; the string held on a foe climbs by itself, faster by level" {
    var game = start(1, &.{.{ .ahead = 24 }});
    swing(&game);
    run(&game, null, Fork.fall_ticks);
    try t.expectEqual(@as(u2, 0), waves(&game));
    var before: usize = 1000;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var held = start(level, &.{.{ .ahead = 50 }});
        var ticks: usize = 0;
        while (waves(&held) < 3 and ticks < 400) : (ticks += 1) run(&held, .attack, 1);
        try t.expect(ticks < before);
        before = ticks;
        run(&held, .attack, Fork.fall_ticks * 2);
        try t.expectEqual(@as(u2, 3), waves(&held));
    }
}

test "level 3: the string let go runs through the row, a wave a foe; level 1 only lets go" {
    const row = [_]Foe{ .{ .ahead = 40 }, .{ .ahead = 66 }, .{ .ahead = 92 } };
    for ([_]u2{ 1, 3 }) |level| {
        var game = start(level, &row);
        run(&game, .attack, 200);
        try t.expectEqual(@as(u2, 3), waves(&game));
        for (0..3) |i| game.mobs.shield[i].heat();
        run(&game, null, 70);
        for (0..3) |i| try t.expectEqual(level == 1, game.mobs.alive(i));
        try t.expectEqual(@as(u2, if (level == 1) 3 else 0), waves(&game));
    }
}

test "level 2: the next blow bats the hanging parts into the foe behind" {
    var game = start(2, &.{ .{ .ahead = 24 }, .{ .ahead = 70 } });
    game.runs.fork.awake = true;
    game.runs.fork.tone.waves = 3;
    game.mobs.shield[0].heat();
    run(&game, .attack, 1);
    run(&game, null, 20);
    try t.expect(!game.mobs.alive(0));
    const whole = game.mobs.hp[1];
    run(&game, .attack, 1);
    run(&game, null, 40);
    try t.expect(game.runs.fork.torn[0].to != null);
    try t.expect(game.mobs.hp[1] < whole);
    try t.expectEqual(@as(u2, 3), waves(&game));
}

test "the heavy spends all waves; more waves and levels throw harder and wider, none only pushes" {
    var least: u16 = 0;
    for ([_]u2{ 0, 1, 2, 3 }) |n| {
        var game = start(1, &.{.{ .ahead = 24, .kind = test_util.big }});
        const whole = game.mobs.hp[0];
        game.runs.fork.awake = true;
        game.runs.fork.tone.waves = n;
        run(&game, .heavy, 1);
        run(&game, null, 90);
        const harm = whole - game.mobs.hp[0];
        try t.expect(harm > least);
        least = harm;
        try t.expectEqual(@as(u2, 0), waves(&game));
    }
}

test "held he walks the pattern on, it holds who stands on it; let go it throws, a roll loses it" {
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]bool{ false, true }) |rolls| {
        var game = start(level, &.{.{ .ahead = 30 }});
        game.runs.fork.awake = true;
        game.runs.fork.tone.waves = 3;
        const whole = game.mobs.hp[0];
        run(&game, .heavy, 70);
        try t.expect(game.runs.fork.pattern.state == .open);
        try t.expect(game.mobs.state[0] == .stagger);
        const x = game.player.pos[0];
        for (0..20) |_| game.step(.initMany(&.{ .heavy, .right }));
        try t.expect(game.player.pos[0] > x);
        if (rolls) game.step(.initMany(&.{ .heavy, .roll }));
        run(&game, null, 20);
        try t.expectEqual(rolls, game.mobs.hp[0] == whole);
    };
}

test "a silent fork stamped on strikes who stands close, a foe far over the land is left alone" {
    var game = start(1, &.{ .{ .ahead = 20 }, .{ .ahead = 9000 } });
    const whole = [2]u16{ game.mobs.hp[0], game.mobs.hp[1] };
    run(&game, .heavy, 1);
    run(&game, null, 40);
    try t.expect(game.mobs.hp[0] < whole[0]);
    try t.expectEqual(whole[1], game.mobs.hp[1]);
}
