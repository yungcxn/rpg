//! tests: nooses take small foes till there is no room, they are swung, thrown; the dead one's runs

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_gallows = @import("../../fight/form/zombie/gallows.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const plenty = 1000;
const own = fight_form_zombie_gallows;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = plenty;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.gallows, level);
    game.player.zombie.held.set = .gallows;
    waits(&game, .empty, 4);
    return game;
}

fn waits(game: *Game, input: Input, ticks: usize) void {
    for (0..ticks) |_| {
        // he lives through whatever they do meanwhile, and is never out of breath
        game.vitals.health = 200;
        game.vitals.stamina = 200;
        game.step(input);
    }
}

test "gallows: a noose takes him up off the ground, he hangs there and strikes nobody" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 48);
        const run = &game.runs.gallows;
        game.step(test_util.press(.attack));
        waits(&game, .empty, 110);
        try t.expect(game.mobs.hp[0] < plenty);
        try t.expectEqual(1, run.count());
        try t.expect(run.height(0, game.tick) > 4);
        try t.expect(run.turn_of(0) != null);
        try t.expectEqual(level == 1, game.player.zombie.gallows.full);
        const off = fixed.len(game.mobs.feet(0) - game.player.feet_middle());
        try t.expect(off < fixed.sub(60));
        try t.expect(game.mobs.reeling(0));
    }
}

test "gallows: light held he swings, a step a swing; let go only at the end of one" {
    var game = facing(2, 200);
    const from = game.player.feet_middle();
    game.step(test_util.press(.attack));
    waits(&game, Input.initOne(.attack), 40);
    try t.expectEqual(own.sways, game.player.move);
    waits(&game, .empty, 4);
    try t.expectEqual(own.sways, game.player.move);
    waits(&game, .empty, 20);
    try t.expectEqual(own.steadies, game.player.move);
    const went = fixed.len(game.player.feet_middle() - from);
    errdefer std.debug.print("M he went {d}\n", .{fixed.float_of(went)});
    // back as he winds up, then on
    try t.expect(went > fixed.one);
    waits(&game, .empty, 40);
    try t.expect(game.player.mode == .idle);
}

test "gallows: who stands before him as he swings is struck, not every tick" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 34);
        game.player.zombie.gallows.full = true;
        game.step(test_util.press(.attack));
        waits(&game, Input.initOne(.attack), 90);
        const harm = own.swing_damage(level - 1, 0);
        const lost = plenty - game.mobs.hp[0];
        errdefer std.debug.print("M level {d}: lost {d}\n", .{ level, lost });
        try t.expect(lost >= harm and lost <= 6 * harm);
    }
}

test "gallows: heavy: once round, who hung there flies ahead and is hurt as he lands" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 48);
        const run = &game.runs.gallows;
        game.step(test_util.press(.attack));
        waits(&game, .empty, 110);
        try t.expectEqual(1, run.count());
        const before = game.mobs.hp[0];
        game.step(test_util.press(.heavy));
        waits(&game, .empty, own.lets_at + 6);
        try t.expectEqual(0, run.count());
        try t.expect(run.height(0, game.tick) > 2);
        waits(&game, .empty, 60);
        const thrown = own.thrown_harm[level - 1];
        try t.expect(before - game.mobs.hp[0] >= thrown);
        try t.expect(fixed.len(game.mobs.feet(0) - game.player.feet_middle()) > fixed.sub(50));
        try t.expect(game.player.mode == .idle);
    }
}

test "gallows: heavy held: a run a level, she brings him home, the last one ends by itself" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 80);
        const run = &game.runs.gallows;
        game.step(test_util.press(.heavy));
        var runs: usize = 0;
        var pulled = false;
        var was: u2 = 0;
        waits(&game, Input.initOne(.heavy), own.winds + 2);
        for (0..1500) |_| {
            waits(&game, Input.initOne(.heavy), 1);
            if (game.player.move != own.runs_out) break;
            const now = &game.player.zombie.gallows;
            if (now.phase == .pulls and run.crawl.arms != null) pulled = true;
            if (now.over) runs += 1;
            was = now.run;
        }
        errdefer std.debug.print("M level {d}: {d} runs, {any}\n", .{ level, runs, pulled });
        try t.expectEqual(own.runs_most[level - 1], runs);
        try t.expectEqual(level - 1, was);
        try t.expect(pulled);
        try t.expect(game.mobs.hp[0] < plenty - own.home_damage(level - 1, 0));
        waits(&game, .empty, 60);
        try t.expect(!run.crawl.is_out() and run.corpse.pin == null);
        try t.expect(game.player.mode == .idle);
    }
}

test "gallows: a dash takes him out of it, the dead one comes home, whom it had is free" {
    var game = facing(2, 80);
    const run = &game.runs.gallows;
    game.step(test_util.press(.heavy));
    for (0..300) |_| {
        waits(&game, Input.initOne(.heavy), 1);
        if (run.crawl.arms != null) break;
    }
    try t.expect(run.crawl.arms != null);
    game.step(test_util.press(.roll));
    waits(&game, .empty, 30);
    try t.expect(run.crawl.arms == null and !run.crawl.is_out());
}

test "gallows: a big one stays where it is in the noose, light brings it a step, heavy frees it" {
    var game = facing(2, 60);
    test_util.become(&game, 0, .ogre);
    test_util.still(&game, 0);
    const run = &game.runs.gallows;
    game.step(test_util.press(.attack));
    waits(&game, .empty, 80);
    try t.expectEqual(0, run.count());
    try t.expect(game.player.zombie.gallows.has_big);
    game.step(test_util.press(.attack));
    try t.expectEqual(own.drags, game.player.move);
    waits(&game, .empty, 40);
    game.step(test_util.press(.heavy));
    waits(&game, .empty, own.lets_at + 4);
    try t.expect(!game.player.zombie.gallows.has_big);
}

// more of them, px from the first one
fn crowd(level: u2, px: i32, offs: []const [2]i32) Game {
    var game = facing(level, px);
    const home = fixed.px(game.mobs.pos[0]);
    var homes: [6][2]i32 = undefined;
    for (homes[0..offs.len], offs) |*own_home, off| own_home.* = home + off;
    const kind = game.mobs.kind[0];
    const kinds: [homes.len]@TypeOf(kind) = @splat(kind);
    test_util.arena(&game, homes[0..offs.len], kinds[0..offs.len]);
    for (0..offs.len) |i| {
        test_util.still(&game, i);
        game.mobs.hp[i] = plenty;
    }
    return game;
}

test "gallows: three hang on the last one's, a tap swings them then, heavy throws all of them" {
    var game = crowd(3, 50, &.{ .{ 0, 0 }, .{ 14, -8 }, .{ 16, 9 } });
    const run = &game.runs.gallows;
    for (1..4) |hung| {
        game.step(test_util.press(.attack));
        waits(&game, .empty, 110);
        try t.expectEqual(hung, run.count());
    }
    try t.expect(game.player.zombie.gallows.full);
    game.step(test_util.press(.attack));
    try t.expectEqual(own.sways, game.player.move);
    waits(&game, .empty, 80);
    try t.expectEqual(3, run.count());
    game.step(test_util.press(.heavy));
    waits(&game, .empty, own.lets_at + 4);
    try t.expectEqual(0, run.count());
    for (0..3) |i| {
        const high = run.height(i, game.tick);
        errdefer std.debug.print("M foe {d}: {d} up, {t}\n", .{ i, high, game.mobs.state[i] });
        try t.expect(high > 2);
    }
}

test "gallows: the last run holds two, from the second level on" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = crowd(level, 84, &.{ .{ 0, 0 }, .{ 14, 10 } });
        const crawl = &game.runs.gallows.crawl;
        game.step(test_util.press(.heavy));
        var most: usize = 0;
        for (0..1500) |_| {
            waits(&game, Input.initOne(.heavy), 1);
            var held: usize = 0;
            for (crawl.held()) |mob| held += @intFromBool(mob != null);
            most = @max(most, held);
        }
        errdefer std.debug.print("M level {d}: {d} held\n", .{ level, most });
        try t.expectEqual(2, most);
    }
}

test "gallows: another weapon in his hand lets all of them go" {
    var game = facing(1, 48);
    game.step(test_util.press(.attack));
    waits(&game, .empty, 110);
    try t.expectEqual(1, game.runs.gallows.count());
    game.player.zombie.held.set = .sword;
    waits(&game, .empty, 8);
    try t.expectEqual(0, game.runs.gallows.count());
    try t.expectEqual(0, game.runs.gallows.height(0, game.tick));
}

test "gallows: the dead one wakes now and then while he stands, never in a blow; its post drips" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = facing(level, 200);
        const run = &game.runs.gallows;
        var awake: usize = 0;
        var drops: usize = 0;
        const ticks = 336;
        for (0..ticks) |_| {
            waits(&game, .empty, 1);
            awake += @intFromBool(run.corpse.wild > 0);
            drops = @max(drops, game.parts.count(if (level == 1) .rust_flake else .groove_drip));
        }
        try t.expect(awake > 20 and awake < ticks / 4);
        try t.expect(drops > 0);
        while (run.corpse.wild == 0) waits(&game, .empty, 1);
        game.step(test_util.press(.attack));
        waits(&game, .empty, 1);
        try t.expectEqual(0, run.corpse.wild);
    }
}
