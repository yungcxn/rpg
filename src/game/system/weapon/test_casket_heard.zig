//! the box as it is heard: it opens, licks, bites, chews, spits out, its belly speaks as it slides

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Input = @import("../../input/control.zig").Actions;
const fight_form_zombie_casket = @import("../../fight/form/zombie/casket.zig");
const test_util = @import("../test_util.zig");
const test_heard = @import("test_heard.zig");
const CasketDin = @import("Casket/Din.zig");

const own = fight_form_zombie_casket;
const arm = "hungry_box";
const Log = test_heard.Log(arm);
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const far_off = 300;

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .zombie;
    game.skilltree.set_blade_level(.casket, level);
    game.player.zombie.held.set = .casket;
    game.step(.empty);
    return game;
}

// who it has goes where it takes him: he is not put back
fn goes(game: *Game, log: *Log, keys: Input, ticks: usize) !void {
    for (0..ticks) |_| {
        game.vitals.health = 200;
        try log.run(game, keys, 1);
    }
}

fn loop_of(game: *const Game) u16 {
    return game.sounds.held[CasketDin.slot].loop;
}

test "hungry box heard: it opens, licks, bites, with nobody there its teeth meet on nothing" {
    for (1..4) |level| for ([_]i32{ far_off, 34 }) |px| {
        for ([_]Input{ light, heavy }) |key| {
            var game = facing(@intCast(level), px);
            var log: Log = .{};
            try goes(&game, &log, key, 1);
            try goes(&game, &log, .empty, 90);
            if (px == far_off) try log.is(&.{ "open", "reach", "shut" });
            const strikes = px != far_off and key.contains(.attack);
            if (strikes) try log.is(&.{ "open", "reach", "claw1", "shut" });
        }
    };
}

test "hungry box heard: whom it takes in it chews, a bite more each level, and can not keep him" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 34);
        var log: Log = .{};
        try goes(&game, &log, heavy, 1);
        try goes(&game, &log, .empty, 260);
        errdefer for (log.said[0..log.n]) |word| std.debug.print("M {s}\n", .{word});
        for ([_][]const u8{ "open", "reach", "grip", "draw" }, log.said[0..4]) |word, said| {
            try t.expectEqualStrings(word, said);
        }
        var bites: usize = 0;
        for ([_][]const u8{ "bite1", "bite2", "bite3", "bite4" }) |word| bites += log.count(word);
        try t.expectEqual(own.bites[level - 1], bites);
        try t.expectEqual(1, log.count("in"));
        try t.expectEqual(1, log.count("spit_great"));
        try t.expectEqualStrings("shut", log.said[log.n - 1]);
    }
}

test "hungry box heard: its belly speaks as long as it slides after him, then it rests" {
    const loops = [_]recipe.Id{
        .hungry_box_drag_hold_1, .hungry_box_drag_hold_2, .hungry_box_drag_hold_3,
    };
    for (1..4) |level| {
        var game = facing(@intCast(level), far_off);
        var log: Log = .{};
        try goes(&game, &log, Input.initOne(.right), 60);
        try t.expectEqual(@backingInt(loops[level - 1]), loop_of(&game));
        try goes(&game, &log, .empty, 60);
        try t.expectEqual(Held.none, loop_of(&game));
        try log.is(&.{"rest"});
    }
}

test "hungry box heard: every sound of it plays" {
    var all: test_heard.Heard = .empty;
    for (1..4) |level| {
        var log: Log = .{};
        var game = facing(@intCast(level), 34);
        game.mobs.n = 4;
        const at = game.mobs.feet(0);
        for (1..4) |i| {
            test_util.still(&game, i);
            game.mobs.kind[i] = game.mobs.kind[0];
            game.mobs.hp[i] = 5000;
            const up: i32 = if (i % 2 == 0) 8 else -8;
            game.mobs.pos[i] += at + fixed.from_px(.{ 2, up }) - game.mobs.feet(i);
        }
        try goes(&game, &log, light, 1);
        try goes(&game, &log, .empty, 100);
        log.n = 0;
        // held it goes on and on
        var other = facing(@intCast(level), 34);
        try goes(&other, &log, heavy, 1);
        try goes(&other, &log, Input.initOne(.heavy), 200);
        try goes(&other, &log, .empty, 100);
        try goes(&other, &log, Input.initOne(.left), 40);
        try goes(&other, &log, .empty, 60);
        try test_heard.only_its_own(log.set, @intCast(level));
        all.setUnion(log.set);
    }
    // it has fewer arms before that
    try test_heard.every_word(all, arm, &.{
        .hungry_box_claw3_1, .hungry_box_claw4_1, .hungry_box_claw4_2,
    });
}
