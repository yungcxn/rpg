//! tests: each swing lets out more of the cable, the slam's faces, who is let out runs through them

const std = @import("std");
const Game = @import("../../Game.zig");
const fight_form_zombie_telly = @import("../../fight/form/zombie/telly.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;

// a foe `px` before him that takes a lot, the screen on its cable in his hand
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.telly, level);
    game.player.zombie.held.set = .telly;
    game.step(.empty);
    return game;
}

// the foe is put back each tick: what is counted is the blow, not where it threw him; his crows
// are kept away
fn waits(game: *Game, key: ?input_control.Action, ticks: usize) void {
    const at = game.mobs.pos[0];
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.crows = .{};
        game.step(if (key) |held| test_util.press(held) else .empty);
    }
}

// px from his feet the set of the second level comes round in, by the cable let out
const rings = [3]f32{ 32, 42, 52 };

fn stands(game: *Game, px: f32) void {
    const fixed = @import("engine:fixed.zig");
    const off = fixed.to_float(game.mobs.feet(0) - game.player.feet_middle());
    game.mobs.pos[0] += fixed.from_floats(.{ px - off[0], -off[1] });
}

test "telly: every swing lets out more of the cable and strikes harder, at rest it is wound in" {
    var game = facing(2, 34);
    var last: u32 = 0;
    for (0..3) |nth| {
        stands(&game, rings[nth]);
        const before = game.mobs.hp[0];
        game.step(test_util.press(.attack));
        waits(&game, null, if (nth == 0) 55 else 40);
        try t.expectEqual(@as(u2, @intCast(nth + 1)), game.player.zombie.cable);
        const took = before - game.mobs.hp[0];
        try t.expect(took > last);
        last = took;
    }
    waits(&game, null, 120);
    game.step(test_util.press(.attack));
    waits(&game, null, 4);
    try t.expectEqual(1, game.player.zombie.cable);
}

test "telly: who stands inside the ring is struck by the cable, half as hard as by the set" {
    var took: [2]u32 = undefined;
    for (&took, [_]f32{ rings[2], 20 }) |*own, px| {
        var game = facing(2, 34);
        for (0..2) |_| {
            game.step(test_util.press(.attack));
            waits(&game, null, 50);
        }
        stands(&game, px);
        const before = game.mobs.hp[0];
        game.step(test_util.press(.attack));
        waits(&game, null, 40);
        own.* = before - game.mobs.hp[0];
    }
    try t.expect(took[1] > 0 and took[1] <= took[0] / 2);
}

test "telly: light held: it goes round and round him and strikes each turn, his stamina stays" {
    var game = facing(1, 40);
    stands(&game, 44);
    const before = game.mobs.hp[0];
    // the blow costs, holding on does not
    waits(&game, .attack, 60);
    const breath = game.vitals.stamina;
    waits(&game, .attack, 140);
    try t.expectEqual(fight_form_zombie_telly.whirls, game.player.move);
    try t.expect(before - game.mobs.hp[0] >= 3 * fight_form_zombie_telly.swing_damage(0, 3));
    try t.expect(game.vitals.stamina >= breath);
    waits(&game, null, 120);
    try t.expectEqual(.idle, game.player.mode);
}

test "telly: the slam: under it once, and as many faces as the screen has levels" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 60);
        const before = game.mobs.hp[0];
        game.step(test_util.press(.heavy));
        waits(&game, null, 140);
        const faces = (before - game.mobs.hp[0]) / fight_form_zombie_telly.face_damage(level - 1);
        try t.expect(faces >= level);
    }
}

test "telly: heavy held: it takes hold of who comes near, unhurt; let go it runs through them" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 48);
        const before = game.mobs.hp[0];
        waits(&game, .heavy, 230);
        try t.expectEqual(fight_form_zombie_telly.opens, game.player.move);
        try t.expectEqual(before, game.mobs.hp[0]);
        try t.expectEqual(fight_form_zombie_telly.stages[level - 1], game.runs.telly.stage);
        game.step(.empty);
        waits(&game, null, 60);
        try t.expect(game.mobs.hp[0] < before);
        waits(&game, null, 220);
        try t.expect(!game.runs.telly.is_empty());
        try t.expectEqual(.idle, game.player.mode);
    }
}

test "telly: nothing of the screen jumps: cut short, turned or dodged out of, it glides" {
    var game = facing(3, 200);
    var was = game.runs.telly.foot(&game.player);
    const keys = [_]?input_control.Action{
        .attack,
        null,
        .roll,
        null,
        .up,
        .left,
        .heavy,
        null,
        .down,
    };
    for (keys) |key| for (0..30) |_| {
        game.step(if (key) |held| test_util.press(held) else .empty);
        const now = game.runs.telly.foot(&game.player);
        const off = @abs(now[0] - was[0]) + @abs(now[1] - was[1]);
        try t.expect(off < 24);
        was = now;
    };
}
