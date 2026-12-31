//! tests: Driven Through is driven out by blows, reaches by it, takes foes along, falls and spends

const std = @import("std");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const driven = @import("../../fight/form/zombie/driven.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.driven, level);
    game.step(.empty);
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him
fn waits(game: *Game, ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.step(.empty);
    }
}

fn press(game: *Game, key: input_control.Action, ticks: usize) void {
    game.step(test_util.press(key));
    waits(game, ticks);
}

fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

fn drive(game: *Game, steps: usize) void {
    for (0..steps) |_| game.player.zombie.struck();
    waits(game, 24);
}

test "every blow drives it a step further out, no further than its level lets it" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 300);
        drive(&game, 1);
        try t.expectEqual(1, game.player.zombie.steps);
        try t.expectApproxEqAbs(@as(f32, 1), game.player.zombie.out, 0.05);
        drive(&game, 9);
        try t.expectEqual(driven.steps_most[level - 1], game.player.zombie.steps);
    }
}

test "left alone it sinks back into him a step at a time" {
    var game = facing(1, 300);
    drive(&game, 3);
    waits(&game, driven.sinks_after - 30);
    try t.expectEqual(3, game.player.zombie.steps);
    waits(&game, 40);
    try t.expectEqual(2, game.player.zombie.steps);
    waits(&game, 2 * driven.sinks_every);
    try t.expectEqual(0, game.player.zombie.steps);
}

test "a row of lights ends with all his weight at the last level alone" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 300);
        for ([_]combat.Move{ .light1, .light2, if (level == 3) .light3 else .light1 }) |move| {
            game.step(test_util.press(.attack));
            while (game.player.mode_ticks != 24) game.step(.empty);
            try t.expectEqual(move, game.player.move);
        }
    }
}

test "a thrust that falls short reaches once blows have driven it out" {
    for (1..4) |level| {
        const gain = level - 1;
        const far = driven.reach(gain, @floatFromInt(driven.steps_most[gain])) + 6;
        var short = facing(@intCast(level), far);
        press(&short, .attack, 40);
        try t.expectEqual(1000, short.mobs.hp[0]);
        var game = facing(@intCast(level), far);
        drive(&game, driven.steps_most[gain]);
        press(&game, .attack, 40);
        try t.expect(game.mobs.hp[0] < 1000);
    }
}

test "light held: a small foe hangs on it and goes along; let go, it is thrown on ahead" {
    var game = facing(2, 24);
    drive(&game, 2);
    const him = game.player.pos[0];
    hold(&game, .attack, 90);
    try t.expectEqual(driven.leans, game.player.move);
    try t.expectEqual(0, game.runs.driven.hung[0].?.mob);
    try t.expect(game.player.pos[0] > him);
    const at = game.mobs.pos[0][0];
    try t.expect(at > game.player.pos[0]);
    const hp = game.mobs.hp[0];
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(null, game.runs.driven.hung[0]);
    try t.expect(game.mobs.hp[0] < hp);
    try t.expect(game.mobs.pos[0][0] > at);
}

test "a heavy hauls it far out for a moment and leaves it one step longer" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 300);
        drive(&game, 1);
        press(&game, .heavy, driven.hauls_at + 1);
        try t.expect(game.player.zombie.out > 3);
        waits(&game, 60);
        try t.expectEqual(2, game.player.zombie.steps);
    }
}

test "heavy held: he falls on it, harder a stage and a barb, and it is spent" {
    var least: u16 = 0;
    for ([_]usize{ 0, 4 }) |steps| {
        var game = facing(3, 30);
        drive(&game, steps);
        const at = game.mobs.pos[0];
        for (0..driven.hauls_at + 90) |_| {
            game.mobs.pos[0] = at;
            game.step(test_util.press(.heavy));
        }
        try t.expectEqual(driven.props, game.player.move);
        try t.expectEqual(3, game.runs.driven.stage);
        const before = game.mobs.hp[0];
        waits(&game, 40);
        const taken = before - game.mobs.hp[0];
        try t.expect(taken > least);
        least = taken;
        try t.expectEqual(0, game.player.zombie.steps);
    }
}

test "the last level's cut runs on past the point, the first's does not" {
    for ([_]u2{ 1, 3 }) |level| {
        const far = driven.reach(level - 1, 1) + driven.cut_past + 24;
        var game = facing(level, far);
        drive(&game, 1);
        hold(&game, .heavy, driven.hauls_at + 90);
        const before = game.mobs.hp[0];
        waits(&game, 40);
        try t.expectEqual(level == 3, game.mobs.hp[0] < before);
    }
}
