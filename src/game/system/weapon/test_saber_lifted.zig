//! whom the saber throws, lifts and heaves: past his side, off his face, at the blade's point

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const entity_mob = @import("../../entity/mob.zig");
const fight_form_cyborg_saber = @import("../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../art/form/cyborg/saber/bite_ticks.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const test_saber = @import("test_saber.zig");
const foe = @import("foe.zig");

const none = test_saber.none;
const light = test_util.press(.attack);
const rises = test_saber.heavies[1];
const upright = [_]SheetStrip.Dir{ .up, .down };
const levels = [_]u2{ 1, 2, 3 };

fn runs(game: *const Game, move: combat.Move) bool {
    return game.player.mode == .attack and game.player.move == move;
}

// px from his feet to the foe's: to his right on the screen, along his way
fn off(game: *const Game, i: usize) @Vector(2, i32) {
    const from = fixed.px(game.mobs.feet(i) - game.player.feet_middle());
    return .{ from[0], @reduce(.Add, from * game.player.dir.way()) };
}

// a small one a hand holds and a blow throws
fn is_thrown(kind: entity_mob.Kind) bool {
    var game = test_saber.faced(1, .right, rises, kind, 24);
    return foe.light(&game.mobs, 0) and foe.takes(game.make_scene(), 0);
}

test "saber: facing up and down whom the lance throws goes past his side, down a tile behind" {
    var kinds: usize = 0;
    for (std.enums.values(entity_mob.Kind)) |kind| {
        if (!is_thrown(kind)) continue;
        var flew = false;
        for (upright) |dir| for (levels) |level| for ([_]i32{ -8, 0, 8 }) |aside| {
            var game = test_saber.armed(level, dir);
            test_wheel.placed(&game, kind, 1, .{.{ 24, aside }});
            game.player.since_roll = 0;
            game.step(light);
            try t.expect(runs(&game, .light3));
            const own = bite_ticks.lance[level - 1];
            while (game.player.mode_ticks <= own[own.len - 1]) game.step(none);
            errdefer std.debug.print("{t} {t} level {d} aside {d}: {any}\n", .{
                kind, dir, level, aside, off(&game, 0),
            });
            // one with a will of its own (the collie) keeps its feet
            if (!game.runs.saber.tosses.list[0].live) continue;
            flew = true;
            var beside: usize = 0;
            for (0..24) |_| {
                game.step(none);
                const at = off(&game, 0);
                if (@abs(at[1]) > 4) continue;
                beside += 1;
                // from his left it has the whole way to go
                if (aside >= 0) try t.expect(at[0] >= 7);
            }
            try t.expect(beside > 0);
            try t.expect(off(&game, 0)[1] <= -14 and off(&game, 0)[0] >= 15);
        };
        kinds += @intFromBool(flew);
    }
    try t.expect(kinds > 1);
}

test "saber: lifted facing up and down it hangs to his left, off his face, then lies before him" {
    const holds = [_]usize{ 1, test_saber.long_hold };
    for (upright) |dir| for ([_]u2{ 2, 3 }) |level| for (holds) |held| {
        var game = test_saber.faced(level, dir, rises, .crab, 22);
        errdefer std.debug.print("{t} level {d} held {d}: {any}\n", .{
            dir, level, held, off(&game, 0),
        });
        try test_saber.calls(&game, rises, held);
        try test_saber.until(&game, none, rises);
        var hung: usize = 0;
        while (runs(&game, rises)) {
            game.step(none);
            if (game.runs.saber.nth < 4 or !runs(&game, rises)) continue;
            hung += 1;
            try t.expect(off(&game, 0)[0] <= -8);
        }
        try t.expect(hung > 0);
        while (game.player.mode_ticks < bite_ticks.Fall.lands) game.step(none);
        try t.expectEqual(@as(?u8, 0), game.runs.saber.leap.carried);
        try t.expect(@abs(off(&game, 0)[0]) <= 2 and @abs(off(&game, 0)[1]) <= 4);
    };
}

test "saber: heaved a foe hangs at the blade's point, no jump on its way there" {
    const deep = bite_ticks.blades[2] * bite_ticks.grown(2, 1.1, bite_ticks.full_notch);
    const point: i32 = @intFromFloat(deep);
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = test_saber.faced(3, dir, rises, .crab, 22);
        try test_saber.calls(&game, rises, test_saber.long_hold);
        try test_saber.until(&game, none, fight_form_cyborg_saber.hammers);
        const side = dir == .right or dir == .left;
        var was = game.mobs.feet(0);
        while (game.player.mode_ticks < bite_ticks.slam) {
            const ticks = game.player.mode_ticks;
            const at = off(&game, 0);
            const high = game.runs.saber.height(0, game.tick);
            errdefer std.debug.print("{t} tick {d}: {any} {d}\n", .{ dir, ticks, at, high });
            try t.expect(fixed.distance(was, game.mobs.feet(0)) <= 21 * fixed.one);
            was = game.mobs.feet(0);
            if (ticks >= 9 and ticks < 14) {
                if (side) {
                    try t.expect(@abs(at[1]) <= 6);
                    try t.expect(high > deep and high < deep + 16);
                } else {
                    try t.expect(@abs(at[1]) <= 6);
                    try t.expect(at[0] < 10 - point and at[0] >= -point);
                }
            }
            game.step(none);
        }
        try t.expectEqual(null, game.runs.saber.leap.carried);
    }
}

test "saber: with nobody on the blade he falls where he stands, over somebody he goes on to it" {
    for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]bool{ false, true }) |carries| {
        var game = test_saber.faced(2, dir, rises, .crab, 22);
        if (!carries) game.mobs.n = 0;
        errdefer std.debug.print("{t} carries {}\n", .{ dir, carries });
        try test_saber.calls(&game, rises, 1);
        try test_saber.until(&game, none, fight_form_cyborg_saber.falls);
        const from = game.player.feet_middle();
        while (game.player.mode_ticks < bite_ticks.Fall.lands) game.step(none);
        const lands = game.player.feet_middle();
        try test_saber.done(&game);
        const ends = game.player.feet_middle();
        try t.expectEqual(!carries, std.meta.eql(from, lands));
        try t.expectEqual(!carries, std.meta.eql(lands, ends));
    };
}

// the longest the world stands while `move` runs
fn stop_in(game: *Game, move: combat.Move) u8 {
    var stop: u8 = 0;
    while (game.player.mode == .attack and game.player.move == move) {
        game.step(none);
        stop = @max(stop, game.juice.hit_stop);
    }
    return stop;
}

test "saber: a big one that throws the wheel off holds the world no longer than a cleave does" {
    const cleaves = test_saber.heavies[0];
    for ([_]usize{ 1, test_saber.long_hold }) |held| {
        var cleave = test_saber.faced(3, .right, cleaves, test_util.big, 24);
        try test_saber.calls(&cleave, cleaves, held);
        try test_saber.until(&cleave, none, cleaves);
        const longest = stop_in(&cleave, cleaves);
        var wheel = test_saber.faced(3, .right, test_saber.heavies[2], test_util.big, 24);
        try test_saber.calls(&wheel, test_saber.heavies[2], held);
        try test_saber.until(&wheel, none, fight_form_cyborg_saber.rolls);
        errdefer std.debug.print("held {d}: {d}\n", .{ held, longest });
        const stop = stop_in(&wheel, fight_form_cyborg_saber.rolls);
        try t.expect(stop <= longest and stop + 1 >= longest);
    }
}

test "saber: in a crowd the rise lifts the one before him, not the one at his heels" {
    for (std.enums.values(SheetStrip.Dir)) |dir| {
        var game = test_saber.armed(2, dir);
        test_wheel.placed(&game, .crab, 3, .{ .{ -4, 0 }, .{ 22, 0 }, .{ 46, 0 } });
        errdefer std.debug.print("{t}\n", .{dir});
        // the lance ended just before: the rise straight away
        game.player.mode = .attack;
        game.player.follow(rises);
        try test_saber.until(&game, none, fight_form_cyborg_saber.falls);
        try t.expectEqual(@as(?u8, 1), game.runs.saber.leap.carried);
    }
}

test "saber: whom he heaves as he is hurt drops where the blade had it, it is not flung" {
    const hurt = @import("../fight/hurt.zig");
    for (std.enums.values(SheetStrip.Dir)) |dir| for ([_]u32{ 4, 10, 15, 17 }) |tick| {
        var game = test_saber.faced(3, dir, rises, .crab, 22);
        try test_saber.calls(&game, rises, test_saber.long_hold);
        try test_saber.until(&game, none, fight_form_cyborg_saber.hammers);
        while (game.player.mode_ticks < tick) game.step(none);
        const back = dir.way() * @as(@Vector(2, i32), @splat(12));
        const from = game.player.feet_middle() - fixed.from_px(back);
        hurt.take(game.make_scene(), 1, from);
        const at = game.mobs.feet(0);
        for (0..30) |_| game.step(none);
        const gone = fixed.distance(at, game.mobs.feet(0));
        errdefer std.debug.print("{t} tick {d}: {d}\n", .{ dir, tick, gone });
        try t.expect(gone < 24 * fixed.one);
        try t.expectEqual(null, game.runs.saber.leap.carried);
    };
}

test "saber: the rise that turns to the thrown one finds it as far aside as it was thrown" {
    for (upright) |dir| {
        var game = test_saber.armed(2, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ -20, 24 }});
        errdefer std.debug.print("{t}: {any}\n", .{ dir, off(&game, 0) });
        // the lance ended just before, it threw this one
        game.runs.saber.struck.set(0);
        game.player.mode = .attack;
        game.player.follow(rises);
        try test_saber.until(&game, none, fight_form_cyborg_saber.falls);
        try t.expectEqual(@as(?u8, 0), game.runs.saber.leap.carried);
    }
}
