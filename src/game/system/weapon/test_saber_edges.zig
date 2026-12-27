//! the saber where the world meddles: slowness, pots, menus, the dummy, far foes, long saws

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const Dummy = @import("../../entity/Dummy.zig");
const entity_mob = @import("../../entity/mob.zig");

const fight_form_cyborg_saber = @import("../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../art/form/cyborg/saber/bite_ticks.zig");
const game_overworld = @import("../../overworld.zig");
const interact = @import("../world/interact.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const test_saber = @import("test_saber.zig");
const fight_hit = @import("../fight/hit.zig");
const Saber = @import("Saber.zig");
const foe = @import("foe.zig");

const none = test_saber.none;
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const holds = [_]usize{ 1, test_saber.long_hold };

fn runs(game: *const Game, move: combat.Move) bool {
    return game.player.mode == .attack and game.player.move == move;
}

fn slowed(game: *Game) void {
    for (0..2) |_| game.statuses.add(.player, .slow, 9000, 3);
}

fn before_dummy(level: u2, move: combat.Move) Game {
    var game = test_saber.armed(level, .right);
    if (move == fight_form_cyborg_saber.winds) test_saber.dashes(&game);
    const at = Dummy.feet(game_overworld.built.dummy);
    test_util.feet_at(&game, at - fixed.from_px(.{ 24, 0 }));
    return game;
}

// px from his feet to the nearest edge of the first foe's body
fn gap(game: *const Game) i32 {
    return game.mobs.body_of(0)[0] - fixed.px(game.player.feet_middle())[0];
}

test "saber: he saws through three hundred bites, no count of them runs over" {
    var game = before_dummy(3, .light1);
    try test_saber.until(&game, light, fight_form_cyborg_saber.saws);
    const full = game.vitals.stamina;
    for (0..300 * (bite_ticks.saw_beat + bite_ticks.stop)) |_| {
        game.vitals.stamina = full;
        game.step(light);
        try t.expect(runs(&game, fight_form_cyborg_saber.saws));
    }
    try t.expect(game.dummy.hits >= 300);
}

test "saber: slowed he is as high and as safe in the ticks left out as in the ones before them" {
    var game = test_saber.faced(3, .right, test_saber.heavies[1], .crab, 22);
    try test_saber.calls(&game, test_saber.heavies[1], 1);
    slowed(&game);
    var lagged: usize = 0;
    var high: usize = 0;
    while (game.player.mode == .attack) {
        const lift = game.player.arms.lift;
        const answer = game.player.arms.guard.answer;
        game.step(none);
        if (!game.player.lags) continue;
        lagged += 1;
        high += @intFromBool(answer == .catches);
        try t.expectEqual(lift, game.player.arms.lift);
        try t.expectEqual(answer, game.player.arms.guard.answer);
    }
    try t.expect(lagged > 20 and high > 10);
}

test "saber: thrown off the rise a foe comes down from where the blade had it" {
    for (holds) |held| {
        var game = test_saber.faced(1, .right, test_saber.heavies[1], .crab, 22);
        try test_saber.calls(&game, test_saber.heavies[1], held);
        var highest: f32 = 0;
        var was: f32 = 0;
        for (0..200) |_| {
            game.step(none);
            const now = game.runs.saber.height(0, game.tick);
            try t.expect(was - now < 5);
            was = now;
            highest = @max(highest, now);
        }
        try t.expect(highest > 20 and was == 0);
    }
}

// as they stand no plain blow from the front goes in either; the hag is stone before the second,
// on the mecha's plates each is a sliver
fn is_shut(kind: entity_mob.Kind) bool {
    if (kind == .hag or kind == .mecha) return true;
    var game = test_saber.faced(1, .right, .heavy, kind, 24);
    const from = game.player.feet_middle();
    return !fight_hit.hit_mob(game.make_scene(), 0, .heavy, 10, 1, from, null);
}

test "saber: every kind takes something of every heavy, the rise strikes whom no hand holds" {
    for (std.enums.values(entity_mob.Kind)) |kind| for (levels) |level| for (holds) |held| {
        if (is_shut(kind)) continue;
        for (test_saber.heavies) |move| {
            var game = test_saber.faced(level, .right, move, kind, 24);
            errdefer std.debug.print("{t} level {d} held {d} {t}\n", .{ kind, level, held, move });
            const small = foe.light(&game.mobs, 0);
            const slips = foe.slips(&game.mobs, 0);
            const full = game.mobs.hp[0];
            try test_saber.calls(&game, move, held);
            const rises = move == test_saber.heavies[1];
            while (game.player.mode == .attack) {
                game.step(none);
                const held_by_none = slips or !small;
                if (!rises or !held_by_none) continue;
                try t.expectEqual(null, game.runs.saber.leap.carried);
            }
            try t.expect(game.mobs.hp[0] < full);
            if (!rises or !slips) continue;
            const own = fight_form_cyborg_saber.rise_harm[level - 1];
            const harm = if (held > 1) own.full else own.tap;
            const bites: u16 = @intCast(bite_ticks.rise.tap[0].len);
            try t.expect(full - game.mobs.hp[0] >= harm.small * (bites - 1) + harm.last);
        }
    };
}

test "saber: held no heavy is softer than pressed, whichever big one it meets" {
    for (std.enums.values(entity_mob.Kind)) |kind| for (levels) |level| {
        if (is_shut(kind)) continue;
        for (test_saber.heavies) |move| for ([_]i32{ 22, 30, 40 }) |off| {
            if (off > 22 and move != fight_form_cyborg_saber.winds) continue;
            var taken: [2]u16 = undefined;
            var cleaved: u16 = 0;
            for (&taken, holds) |*harm, held| {
                var game = test_saber.faced(level, .right, move, kind, off);
                if (foe.light(&game.mobs, 0)) break;
                const full = game.mobs.hp[0];
                try test_saber.calls(&game, move, held);
                try test_saber.done(&game);
                harm.* = full - game.mobs.hp[0];
                if (held == 1 or move != fight_form_cyborg_saber.winds) continue;
                game = test_saber.faced(level, .right, .heavy, kind, 24);
                try test_saber.calls(&game, .heavy, held);
                try test_saber.done(&game);
                cleaved = full - game.mobs.hp[0];
            } else {
                errdefer std.debug.print("{t} level {d} {t} from {d}: {any} cleave {d}\n", .{
                    kind, level, move, off, taken, cleaved,
                });
                try t.expect(taken[1] > taken[0]);
                // out of a dash it takes a quarter more than the cleave at most
                if (cleaved > 0) try t.expect(taken[1] * 4 <= cleaved * 5);
            }
        };
    };
}

test "saber: the dummy is a big one: the rise bites it and goes back, the hew boots and turns" {
    for (levels) |level| for (holds) |held| {
        var game = before_dummy(level, test_saber.heavies[1]);
        errdefer std.debug.print("level {d} held {d}\n", .{ level, held });
        try test_saber.calls(&game, test_saber.heavies[1], held);
        const from = game.player.pos[0];
        const before = game.dummy.hits;
        try test_saber.until(&game, none, fight_form_cyborg_saber.falls);
        const own = bite_ticks.rise.of(level - 1, if (held > 1) bite_ticks.full_notch else 0);
        try t.expectEqual(own.len, game.dummy.hits -% before);
        try t.expect(game.runs.saber.leap.back);
        try test_saber.done(&game);
        try t.expect(game.player.pos[0] < from);
        game = before_dummy(level, test_saber.heavies[3]);
        try test_saber.calls(&game, test_saber.heavies[3], held);
        try test_saber.until(&game, none, fight_form_cyborg_saber.turns);
        try test_saber.done(&game);
    };
}

test "saber: a pot in his hands ends what he holds, no cut falls" {
    const pot = test_util.first_object(.pot);
    for (test_saber.held_moves) |held| {
        var game = test_saber.armed(3, .up);
        errdefer std.debug.print("{t}\n", .{held});
        const key = if (held == fight_form_cyborg_saber.saws) light else heavy;
        try test_saber.presses(&game, held);
        test_util.face_from_below(&game, game_overworld.built.obj_pos[pot]);
        game.step(key);
        try t.expect(runs(&game, held));
        const marks = game.runs.saber.next_mark;
        game.step(key.unionWith(test_util.press(.interact)));
        try t.expect(game.carry.held != null and game.player.mode != .attack);
        for (0..80) |k| {
            game.step(if (k < 40) key else none);
            try t.expect(game.player.mode != .attack);
        }
        try t.expect(game.carry.held != null);
        try t.expectEqual(marks, game.runs.saber.next_mark);
    }
}

test "saber: off the ground no talk, no pot, no bag begins; a talk or the bag is no key let go" {
    const built = game_overworld.built;
    const pot = built.obj_pos[test_util.first_object(.pot)];
    for ([_]bool{ true, false }) |talks| for ([_]bool{ true, false }) |bag| {
        const own = test_util.press(if (bag) .bag else .interact);
        var game = test_saber.armed(1, if (talks) .right else .up);
        const beside = [2]i32{ built.princess[0] - 4, built.princess[1] + 24 };
        if (!talks) test_util.face_from_below(&game, pot);
        if (talks) test_util.feet_at(&game, fixed.from_px(beside));
        var stands = game;
        stands.step(own);
        // he can: the same press as he stands takes it
        errdefer std.debug.print("M bag {} talks {}\n", .{ bag, talks });
        try t.expect(stands.windows.open(.bag) == bag);
        if (!bag) try t.expect(stands.carry.held != null or stands.talk != null);
        try test_saber.calls(&game, test_saber.heavies[1], 1);
        for (0..60) |_| if (game.player.arms.lift == 0) game.step(none);
        try t.expect(game.player.arms.lift > 0);
        game.step(own);
        try t.expect(!game.windows.open(.bag) and game.talk == null and game.carry.held == null);
        try t.expect(game.player.mode == .attack);
    };
    for (test_saber.held_moves) |held| {
        var game = test_saber.armed(3, .right);
        const key = if (held == fight_form_cyborg_saber.saws) light else heavy;
        try test_saber.presses(&game, held);
        interact.talk_to(game.make_scene(), &game.talk, .princess);
        for (0..8) |_| {
            game.step(none);
            try t.expect(game.player.hold and runs(&game, held));
        }
        game.talk = null;
        game.step(key);
        try t.expect(runs(&game, held));
        game.step(none);
        try t.expect(!runs(&game, held));
    }
}

test "saber: a spear's star is in the foe it struck, wherever he rolled meanwhile" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = test_saber.armed(level, .right);
        const row = .{ .{ 22, 0 }, .{ 58, 0 }, .{ 88, 0 }, .{ 118, 0 } };
        test_wheel.placed(&game, .crab, 4, row);
        try test_saber.calls(&game, test_saber.heavies[0], test_saber.long_hold);
        const out = game.player.spec().cancel_from;
        while (runs(&game, .heavy) and game.player.mode_ticks < out) game.step(none);
        game.step(test_util.press(.roll).unionWith(test_util.press(.down)));
        var after: usize = 0;
        for (0..40) |_| {
            const from = game.runs.saber.next_mark;
            var feet: [4][2]f32 = undefined;
            for (&feet, 0..) |*one, i| one.* = fixed.px_float(game.mobs.feet(i));
            game.step(test_util.press(.down));
            var k = from;
            while (k != game.runs.saber.next_mark) : (k = (k + 1) % 32) {
                const mark = game.runs.saber.marks[k];
                if (mark.kind != .spear) continue;
                after += 1;
                try t.expectApproxEqAbs(feet[mark.mob.?][0], mark.at[0], 3);
                try t.expectApproxEqAbs(feet[mark.mob.?][1], mark.ground, 3);
            }
        }
        try t.expect(after > 0);
    }
}

test "saber: a nailed big one stands on the foot the blade is in, it neither falls nor slides" {
    // one that is pushed, one that keeps its post
    const kinds = [_]entity_mob.Kind{ test_util.big, .pigeonhole };
    for (kinds) |kind| for ([_]u2{ 2, 3 }) |level| for (0..8) |k| {
        const dir = dirs[k / 2];
        const held = holds[k % 2];
        var game = test_saber.faced(level, dir, test_saber.heavies[1], kind, 24);
        errdefer std.debug.print("{t} level {d} held {d} {t}\n", .{ kind, level, held, dir });
        try test_saber.calls(&game, test_saber.heavies[1], held);
        try test_saber.until(&game, none, fight_form_cyborg_saber.falls);
        const at = game.mobs.pos[0];
        var pinned = false;
        for (0..80) |_| {
            game.step(none);
            const nailed = game.runs.saber.pins.feet.isSet(0);
            if (pinned and !nailed) break;
            pinned = pinned or nailed;
            try t.expect(game.mobs.state[0] != .flipped and game.mobs.alive(0));
            try t.expectEqual(at, game.mobs.pos[0]);
        } else return error.NeverFreed;
    };
}

test "saber: what its light touches is struck, a px past its end nothing is" {
    for (levels, 0..) |level, gain| for ([_]bool{ true, false }) |touches| {
        const long = bite_ticks.reach(gain, 1);
        var game = test_saber.armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 40, 0 }});
        const px = long + @as(i32, if (touches) -1 else 1) - gap(&game);
        game.mobs.pos[0][0] += px * fixed.one;
        const full = game.mobs.hp[0];
        game.step(light);
        try test_saber.done(&game);
        try t.expectEqual(touches, game.mobs.hp[0] < full);
    };
    // two tiles off a big one stands in the light of the cleave and the hew
    for (levels) |level| for ([_]combat.Move{ .heavy, fight_form_cyborg_saber.hews }) |move| {
        var game = test_saber.faced(level, .right, move, test_util.big, 32);
        const full = game.mobs.hp[0];
        try test_saber.calls(&game, move, 1);
        try test_saber.done(&game);
        try t.expect(game.mobs.hp[0] < full);
    };
}

test "saber: from as far as the chop reaches it draws them on, the back chop finds them all" {
    for (levels, 0..) |level, gain| for (dirs) |dir| for (0..26) |k| {
        const row = k % 2 == 1;
        const off: i32 = 12 + 2 * @as(i32, @intCast(k / 2));
        if (off > bite_ticks.reach(gain, 1) + 3) continue;
        var game = test_saber.armed(level, dir);
        const n: usize = if (row) 2 else 1;
        if (row)
            test_wheel.placed(&game, .crab, 2, .{ .{ off, 0 }, .{ off - 4, 6 } })
        else
            test_wheel.placed(&game, .crab, 1, .{.{ off, 0 }});
        errdefer std.debug.print("M level {d} {t} from {d} row {}\n", .{ level, dir, off, row });
        for ([_]combat.Move{ .light1, .light2 }) |move| {
            var before: [2]u16 = undefined;
            for (before[0..n], game.mobs.hp[0..n]) |*own, hp| own.* = hp;
            game.step(light);
            game.step(none);
            // the chop broke its guard: it is run through where it lies
            if (runs(&game, .riposte)) break;
            try t.expect(runs(&game, move));
            const own = bite_ticks.chop[gain];
            const chains = game.player.spec().chain_from - 1;
            while (runs(&game, move) and game.player.mode_ticks < chains) {
                game.step(none);
            }
            try t.expectEqual(own.len, game.runs.saber.fed);
            for (before[0..n], game.mobs.hp[0..n]) |had, hp| try t.expect(hp < had);
        }
    };
}

fn saws(game: *Game) !void {
    try test_saber.until(game, light, fight_form_cyborg_saber.saws);
}

test "saber: with nobody on the blade the saw lets go by itself after a second, its hum with it" {
    var game = test_saber.armed(2, .right);
    try saws(&game);
    var ticks: usize = 0;
    while (runs(&game, fight_form_cyborg_saber.saws)) : (ticks += 1) {
        try t.expect(ticks < 100);
        try t.expect(game.sounds.held[0].loop != 0);
        game.step(light);
    }
    try t.expect(ticks >= Saber.idle_most and ticks <= Saber.idle_most + 1);
    try t.expect(runs(&game, fight_form_cyborg_saber.tears));
    try t.expectEqual(@TypeOf(game.sounds.held[0]){}, game.sounds.held[0]);
    // the key still down begins nothing anew
    for (0..200) |_| {
        game.step(light);
        try t.expect(!runs(&game, fight_form_cyborg_saber.saws));
    }
    try t.expectEqual(.idle, game.player.mode);

    // somebody on it: it goes on, counted anew once that one is gone
    game = test_saber.armed(2, .right);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 22, 0 }});
    try saws(&game);
    for (0..3 * Saber.idle_most) |_| {
        test_util.still(&game, 0);
        game.step(light);
    }
    try t.expect(runs(&game, fight_form_cyborg_saber.saws));
    errdefer std.debug.print("M ticks {d} gap {d}\n", .{ ticks, gap(&game) });
    game.mobs.state[0] = .down;
    ticks = 0;
    while (runs(&game, fight_form_cyborg_saber.saws)) : (ticks += 1) game.step(light);
    try t.expect(ticks > Saber.idle_most - bite_ticks.saw_beat - 1);
    try t.expect(ticks <= Saber.idle_most + bite_ticks.stop + 1);
}

test "saber: his form's time up or his stamina gone the saw ends, a notch only as it is let go" {
    for ([_]bool{ true, false }) |timed| {
        var game = test_saber.armed(2, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 22, 0 }});
        try saws(&game);
        test_saber.wait(&game, light, 30);
        if (timed) game.vitals.form_time = 0 else game.vitals.stamina = 0;
        for (0..8) |_| if (runs(&game, fight_form_cyborg_saber.saws)) game.step(light);
        try t.expect(runs(&game, fight_form_cyborg_saber.tears));
        for (0..200) |_| game.step(light);
        try t.expectEqual(timed, game.player.form == .human);
    }
    for (test_saber.held_moves) |held| {
        // each of his holds goes off, then he changes
        var over = test_saber.armed(3, .right);
        try test_saber.presses(&over, held);
        over.vitals.form_time = 0;
        const key = if (held == fight_form_cyborg_saber.saws) light else heavy;
        over.step(key);
        over.step(key);
        try t.expect(over.player.mode == .attack and over.player.move != held);
        for (0..200) |_| over.step(key);
        try t.expectEqual(.human, over.player.form);

        if (held == fight_form_cyborg_saber.saws) continue;
        var game = test_saber.armed(3, .right);
        try test_saber.presses(&game, held);
        for (0..60) |_| {
            game.vitals.stamina = 0;
            game.step(heavy);
        }
        try t.expect(runs(&game, held));
        game.vitals.stamina = 0;
        try test_saber.done(&game);
    }
}

test "saber: who follows his own will before a heavy: he ends on his feet, none hangs on" {
    for (std.enums.values(entity_mob.Kind)) |kind| for (0..8) |k| {
        const move = test_saber.heavies[k / 2];
        const held = holds[k % 2];
        var game = test_saber.faced(2, .right, move, kind, 24);
        errdefer std.debug.print("{t} {t} held {d}\n", .{ kind, move, held });
        game.mobs.state[0] = .chase;
        game.mobs.timer[0] = 0;
        try test_saber.calls(&game, move, held);
        for (0..400) |_| {
            if (game.player.mode != .attack) break;
            game.step(none);
        } else return error.NeverEnds;
        test_saber.wait(&game, none, 80);
        try t.expectEqual(0, game.runs.saber.stuck.count());
        try t.expectEqual(0, game.runs.saber.height(0, game.tick));
        try t.expectEqual(0, game.runs.saber.lift);
    };
}
