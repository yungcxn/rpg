//! tests: Plumb in the running game: what each key does to who floats, every end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_alien_plumb = @import("../../fight/form/alien/plumb.zig");
const input_control = @import("../../input/control.zig");
const Status = @import("../../entity/Status.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const foe: Status.Carrier = .mob(0);

// a foe `px` before him that takes a lot
fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 1000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.plumb, level);
    game.player.alien.held = .{ .set = .plumb, .levels = game.skilltree.alien };
    return game;
}

// it hangs there already, `stacks` of its weight gone
fn floating(level: u2, px: i32, stacks: u8) Game {
    var game = facing(level, px);
    game.statuses.lift.take(foe, .small, stacks);
    waits(&game, 60);
    return game;
}

fn waits(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}
fn hold(game: *Game, key: input_control.Action, ticks: usize) void {
    for (0..ticks) |_| game.step(test_util.press(key));
}

fn lost(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}
fn stacks_of(game: *const Game) u8 {
    return game.statuses.lift.count(foe);
}
fn hung(game: *const Game) usize {
    return game.runs.plumb.foes.all.count();
}

fn expect_free(game: *const Game) !void {
    try t.expectEqual(0, hung(game));
    try t.expect(!game.mobs.in_hand.isSet(0));
}

test "plumb: each light takes a weight, three at most, and it comes down when they run out" {
    for (1..4) |level| {
        errdefer std.debug.print("level {d}\n", .{level});
        var game = facing(@intCast(level), 32);
        const at = game.mobs.pos[0];
        for (1..5) |n| {
            game.mobs.pos[0] = at;
            hold(&game, .attack, 1);
            waits(&game, 70);
            try t.expectEqual(@min(n, Status.Lift.most), stacks_of(&game));
            try t.expect(game.statuses.lift.height(foe) > 4);
        }
        try t.expect(lost(&game) > 0);
        waits(&game, Status.Lift.lasts + 4 * Status.Lift.apart + 60);
        try t.expectEqual(0, stacks_of(&game));
        try t.expectEqual(0, game.statuses.lift.height(foe));
    }
}

test "plumb: light held who floats circles the stone, let go it hangs where it is" {
    for (1..4) |level| {
        errdefer std.debug.print("level {d}\n", .{level});
        var game = floating(@intCast(level), 50, 2);
        hold(&game, .attack, 90);
        try t.expectEqual(fight_form_alien_plumb.circles, game.player.move);
        try t.expectEqual(.circles, game.runs.plumb.foes.mode[0]);
        const down = game.runs.plumb.down(&game.player);
        const off = fixed.to_float(game.mobs.feet(0))[0] - down.at[0];
        try t.expect(@abs(off) < 44);
        waits(&game, 4);
        try expect_free(&game);
        try t.expectEqual(2, stacks_of(&game));
    }
}

test "plumb: heavy, who floats falls sideways into the stone and has its weight back; else nobody" {
    for (1..4) |level| {
        errdefer std.debug.print("level {d}\n", .{level});
        var game = floating(@intCast(level), 96, 2);
        hold(&game, .heavy, 1);
        var hit_at: ?[2]f32 = null;
        for (0..200) |_| {
            game.step(.empty);
            if (hit_at == null and lost(&game) > 0) hit_at = fixed.to_float(game.mobs.feet(0));
        }
        try t.expect(hit_at != null);
        try expect_free(&game);
        try t.expectEqual(0, stacks_of(&game));
        try t.expectEqual(0, game.statuses.lift.height(foe));
        // with all its weight it stays where it stands
        var heavy = facing(@intCast(level), 130);
        hold(&heavy, .heavy, 1);
        waits(&heavy, 60);
        try t.expectEqual(0, hung(&heavy));
        try t.expectEqual(0, lost(&heavy));
    }
}

test "plumb: heavy held draws who floats into a ring, let go it is flung out, each stage harder" {
    var before: u16 = 0;
    for (1..4) |stages| {
        errdefer std.debug.print("stages {d}\n", .{stages});
        var game = floating(3, 60, 1);
        var ticks: usize = 0;
        while (fight_form_alien_plumb.stage_of(@intCast(ticks), 2) < stages) ticks += 1;
        hold(&game, .heavy, ticks + 30);
        try t.expectEqual(.drawn, game.runs.plumb.foes.mode[0]);
        const from = fixed.to_float(game.mobs.feet(0));
        waits(&game, 120);
        try t.expect(lost(&game) > before);
        before = lost(&game);
        const to = fixed.to_float(game.mobs.feet(0));
        try t.expect(@abs(to[0] - from[0]) + @abs(to[1] - from[1]) > 20);
        try expect_free(&game);
        try t.expectEqual(0, stacks_of(&game));
    }
}

test "plumb: struck, swapped, changed back or the foe dead in the middle: nothing hangs on" {
    const End = enum { struck, swapped, back, dead };
    for ([_]input_control.Action{ .attack, .heavy }) |key| for ([_]usize{ 1, 70 }) |held| {
        for (std.enums.values(End)) |end| {
            errdefer std.debug.print("{t} {d} {t}\n", .{ key, held, end });
            var game = floating(3, 50, 2);
            hold(&game, key, held);
            if (held == 1) waits(&game, 40);
            switch (end) {
                .struck => test_util.strike_him(&game),
                .swapped => game.player.alien.held.set = .mantis,
                .back => game.player.form = .human,
                .dead => game.mobs.state[0] = .down,
            }
            waits(&game, if (end == .dead) 200 else 20);
            try expect_free(&game);
            waits(&game, Status.Lift.lasts + 4 * Status.Lift.apart + 60);
            try t.expectEqual(0, game.statuses.lift.height(foe));
        }
    };
}

test "plumb: a big foe keeps its feet, slides and still strikes" {
    var game = Game.init_plain();
    const home = game_overworld.built.mob_homes[0];
    test_util.arena(&game, &.{home}, &.{.ogre});
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ -40, 0 }));
    game.player.form = .alien;
    game.player.alien.held.set = .plumb;
    game.mobs.hp[0] = 1000;
    game.statuses.lift.take(foe, .big, 3);
    const before = game.vitals.health;
    for (0..900) |_| {
        game.statuses.lift.take(foe, .big, 3);
        game.step(.empty);
        try t.expect(!game.statuses.lift.afloat(foe));
        try t.expect(game.statuses.lift.height(foe) < 4);
        if (game.vitals.health < before) return;
    }
    return error.NeverStruck;
}
