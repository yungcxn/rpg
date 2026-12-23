//! the staff in the real game: presses summed into leaps, the slam, the bent staff, big foes

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");

fn armed(level: u2) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.arms.set(.staff, level);
    game.player.form = .cyborg;
    game.player.arms.held = .staff;
    game.player.dir = .right;
    game.step(.empty);
    return game;
}

/// `presses` of heavy 14 ticks apart, then nothing; the most leaps seen in the staff
fn leaps(game: *Game, presses: usize) u8 {
    var most: u8 = 0;
    for (0..240) |tick| {
        const down = tick % 14 < 3 and tick / 14 < presses;
        game.step(if (down) test_util.press(.heavy) else .empty);
        most = @max(most, game.runs.staff.sum);
    }
    return most;
}

test "staff: each press a leap more up to the level's most, his facing kept, he lands ahead" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 4, 5 }) |level, most| {
        var last: i32 = 0;
        for ([_]usize{ 1, 2, 8 }, [_]u8{ 1, 2, most }) |presses, seen| {
            var game = armed(level);
            const from = game.player.pos[0];
            try t.expectEqual(seen, leaps(&game, presses));
            try t.expectEqual(seen, game.runs.staff.slam.count);
            try t.expect(game.player.dir == .right and game.player.mode != .attack);
            const went = game.player.pos[0] - from;
            try t.expect(went > last);
            last = went;
        }
    }
}

test "staff: held it bends, let go he leaps once and the slam pays the level's full count" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 4, 5 }) |level, most| {
        var game = armed(level);
        const from = game.player.pos[0];
        for (0..70) |_| game.step(test_util.press(.heavy));
        try t.expectEqual(most, game.runs.staff.sum);
        for (0..120) |_| game.step(.empty);
        try t.expectEqual(most, game.runs.staff.slam.count);
        try t.expect(game.player.pos[0] > from);
        try t.expect(game.player.arms.lift == 0 and game.player.mode != .attack);
    }
}

// a foe that far ahead of him on open ground, it stands
fn facing(level: u2, kind: entity_mob.Kind, ahead: i32) Game {
    var game = armed(level);
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    const px = fixed.px(at);
    test_util.arena(&game, &.{.{ px[0] + ahead - 8, px[1] - 12 }}, &.{kind});
    test_util.still(&game, 0);
    return game;
}

test "staff: over a small foe he lands behind it, a big one he never passes and strikes harder" {
    var game = facing(2, .crab, 22);
    const full = game.mobs.hp[0];
    _ = leaps(&game, 3);
    try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
    try t.expect(game.mobs.hp[0] < full);
    var taken: [3]u16 = undefined;
    for (&taken, 1..) |*one, presses| {
        var big = facing(2, .banger, 60);
        big.mobs.hp[0] = 500;
        for (0..260) |tick| {
            const down = tick % 24 < 3 and tick / 24 < presses;
            big.step(if (down) test_util.press(.heavy) else .empty);
            try t.expect(big.player.feet_middle()[0] < big.mobs.middle(0)[0]);
        }
        one.* = 500 - big.mobs.hp[0];
    }
    try t.expect(taken[0] > 0 and taken[1] > taken[0] and taken[2] > taken[1]);
}

test "staff: in the air nothing reaches him, planted on the ground it does" {
    var game = armed(1);
    var met = [2]bool{ false, false };
    for (0..90) |tick| {
        game.step(if (tick < 3) test_util.press(.heavy) else .empty);
        const high = game.player.arms.lift >= 10 * fixed.one;
        const open = game.player.arms.guard.answer == .open;
        try t.expect(high != open);
        met[@intFromBool(high)] = true;
    }
    try t.expect(met[0] and met[1]);
}
