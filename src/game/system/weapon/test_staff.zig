//! the staff in the real game: presses summed into leaps, the slam, the bent staff, big foes

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const entity_mob = @import("../../entity/mob.zig");
const hurt = @import("../fight/hurt.zig");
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

/// tapped on into the wheel
fn wheel(game: *Game) void {
    for (0..200) |tick| {
        if (game.player.mode == .attack and game.player.move == .light4) return;
        game.step(if (tick % 6 < 3) test_util.press(.attack) else .empty);
    }
    unreachable;
}

fn shoot_at_him(game: *Game, from: i32) void {
    const at = game.player.feet_middle() + fixed.from_px(.{ from, -6 });
    game.shots.spawn(.bullet, .mob, at, .{ if (from > 0) -fixed.one else fixed.one, 0 }, 20);
}

test "staff: the wheel knocks a shot down, throws it back at who shot, or keeps all to the end" {
    var taken: [3]u16 = undefined;
    for (&taken, [_]u2{ 1, 2, 3 }) |*one, level| {
        var game = facing(level, .banger, 130);
        game.mobs.hp[0] = 500;
        const health = game.vitals.health;
        wheel(&game);
        const shots = &game.runs.staff.caught.shots;
        var most: usize = 0;
        for (0..130) |tick| {
            if (tick == 2 or tick == 20 or tick == 36) shoot_at_him(&game, 60);
            game.step(.empty);
            var ride: usize = 0;
            for (shots) |*shot| ride += @intFromBool(shot.phase == .rides);
            most = @max(most, ride);
        }
        try t.expectEqual(health, game.vitals.health);
        try t.expectEqual(([3]usize{ 0, 2, 3 })[level - 1], most);
        for (shots) |*shot| try t.expect(shot.phase == .none);
        one.* = 500 - game.mobs.hp[0];
    }
    // at level three the last stab reaches him too
    try t.expectEqual([3]u16{ 0, 3 * 14, 3 * 10 + 16 }, taken);
}

test "staff: a shot from behind and a claw pass the wheel, and one left early drops its shots" {
    for ([_]bool{ true, false }) |behind| {
        var game = armed(2);
        const health = game.vitals.health;
        wheel(&game);
        if (behind) {
            shoot_at_him(&game, -40);
        } else {
            const from = game.player.feet_middle() + fixed.from_px(.{ 20, 0 });
            game.step(.empty);
            _ = hurt.by_mob(game.make_scene(), 20, from, .claw);
        }
        for (0..20) |_| game.step(.empty);
        try t.expect(game.vitals.health < health);
    }
    var game = armed(3);
    wheel(&game);
    shoot_at_him(&game, 60);
    for (0..14) |_| game.step(.empty);
    const shot = &game.runs.staff.caught.shots[0];
    try t.expect(shot.phase == .rides);
    game.player.set_mode(.idle);
    game.step(.empty);
    game.step(.empty);
    try t.expect(shot.phase == .lies);
}

test "staff: at level three the fire leaps from the foe it strikes to one beside the line" {
    var game = armed(3);
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    const px = fixed.px(at) - @Vector(2, i32){ 8, 12 };
    const homes = [_][2]i32{
        .{ px[0] + 40, px[1] }, .{ px[0] + 70, px[1] + 34 }, .{ px[0] + 70, px[1] - 120 },
    };
    test_util.arena(&game, &homes, &@as([3]entity_mob.Kind, @splat(.crab)));
    for (0..3) |i| test_util.still(&game, i);
    const beside = 1;
    const far = 2;
    const full = game.mobs.hp[beside];
    game.runs.staff.awake = true;
    game.runs.staff.fire = 60;
    for (0..40) |tick| game.step(if (tick < 3) test_util.press(.attack) else .empty);
    try t.expect(game.runs.staff.bolt != null);
    try t.expect(game.mobs.hp[beside] < full and game.mobs.hp[far] == full);
}
