//! the drill as it is heard: each moment's sound on its tick, what turns and rumbles, what cuts it

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const fight_form_cyborg_drill = @import("../../fight/form/cyborg/drill.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");
const motor = @import("Drill/motor.zig");
const test_drill = @import("test_drill.zig");
const test_heard = @import("test_heard.zig");
const test_wheel = @import("test_wheel.zig");

const armed = test_drill.armed;
const wait = test_drill.wait;
const until = test_drill.until;
const spun = @import("spun.zig");
const humming = @import("spun/humming.zig");
const Spin = @import("../../entity/Status/Spin.zig");
const hurt = @import("../fight/hurt.zig");
const game_overworld = @import("../../overworld.zig");
const combat = @import("../../fight/combat.zig");
const Heard = test_heard.Heard;
const arm = "cyborg_drill";
const levels = [_]u2{ 1, 2, 3 };
const right = test_util.press(.right);
// ticks no moment here takes
const long = 300;
const Said = struct { at: u32, word: []const u8, nth: usize = 0, level: ?u2 = null };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

// what the game plays, in the order it plays it, beside what hums
const Log = struct {
    const most = 128;

    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: input_control.Actions) !void {
        try test_heard.listens(game, keys, arm, &log.set);
        for (game.sounds.slice()) |entry| {
            const name = @tagName(entry.sound);
            for ([_][]const u8{ "cyborg_saber", "clank" }) |old| {
                try t.expect(!std.mem.startsWith(u8, name, old));
            }
            if (!std.mem.startsWith(u8, name, arm)) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    // until `sound` begins, five seconds at most
    fn hears(log: *Log, game: *Game, sound: recipe.Id) !void {
        for (0..long) |_| {
            if (game.sounds.contains(sound)) return;
            try log.step(game, .empty);
        }
        return error.NeverHeard;
    }

    fn run(log: *Log, game: *Game, keys: input_control.Actions, ticks: usize) !void {
        for (0..ticks) |_| try log.step(game, keys);
    }

    // exactly these of `level`, ticks counted from the first
    fn is(log: *const Log, level: u2, comptime wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {t}\n", .{ log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        inline for (wanted, 0..) |one, i| {
            const own = arm_sound.id(arm ++ "_" ++ one.word, (one.level orelse level) - 1, one.nth);
            try t.expectEqual(own, log.sounds[i]);
            try t.expectEqual(one.at, log.at[i] - log.at[0]);
        }
    }
};

fn hum(game: *const Game) Held.Want {
    return game.sounds.held[motor.voice];
}

fn plays(game: *const Game, sound: recipe.Id) bool {
    return hum(game).gain > 0 and hum(game).loop == @backingInt(sound);
}

// how many of the arm's sounds begin in this tick
fn said(game: *const Game) usize {
    var n: usize = 0;
    for (game.sounds.slice()) |entry| {
        n += @intFromBool(std.mem.startsWith(u8, @tagName(entry.sound), arm));
    }
    return n;
}

// the last blow alone, as the chain would come to it
fn lasts(game: *Game) void {
    game.player.set_mode(.attack);
    game.player.follow(.light3);
}

test "drill heard: the chain, each blow on its tick, the last one lets it go whirling" {
    inline for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
        var log: Log = .{};
        for (0..200) |tick| {
            try log.step(&game, if (tick % 4 == 0 and tick < 60) light else .empty);
        }
        const thrusts = [_]Said{
            .{ .at = 0, .word = "spin" },            .{ .at = 16, .word = "swing" },
            .{ .at = 18, .word = "hit1" },           .{ .at = 37, .word = "swing" },
            .{ .at = 39, .word = "hit2", .nth = 1 },
        };
        const last = if (level == 1) [_]Said{
            .{ .at = 64, .word = "swing" },          .{ .at = 66, .word = "hit3" },
            .{ .at = 72, .word = "land" },           .{ .at = 74, .word = "bite" },
            .{ .at = 80, .word = "bite", .nth = 1 }, .{ .at = 86, .word = "last_great" },
            .{ .at = 86, .word = "whirl" },          .{ .at = 108, .word = "stop" },
        } else [_]Said{
            .{ .at = 58, .word = "throw" }, .{ .at = 64, .word = "last_great" },
            .{ .at = 84, .word = "land" },  .{ .at = 93, .word = "whirl" },
            .{ .at = 110, .word = "stop" },
        };
        try log.is(level, &(thrusts ++ last));
    }
}

test "drill heard: he flies through three, the last on his way is the great one, always one" {
    var game = armed(3, .right);
    lasts(&game);
    test_wheel.placed(&game, .crab, 3, .{ .{ 20, 0 }, .{ 45, 3 }, .{ 60, -3 } });
    var log: Log = .{};
    try log.run(&game, .empty, 130);
    try log.is(3, &.{
        .{ .at = 0, .word = "throw" },          .{ .at = 6, .word = "hit3" },
        .{ .at = 9, .word = "hit4", .nth = 1 }, .{ .at = 14, .word = "last_great" },
        .{ .at = 26, .word = "land" },          .{ .at = 35, .word = "whirl" },
        .{ .at = 38, .word = "whirl" },         .{ .at = 43, .word = "whirl" },
        .{ .at = 52, .word = "stop" },
    });
    // who was to be the last is gone as he comes
    game = armed(3, .right);
    lasts(&game);
    test_wheel.placed(&game, .crab, 2, .{ .{ 20, 0 }, .{ 70, 0 } });
    log = .{};
    try log.hears(&game, .cyborg_drill_hit3_3);
    game.mobs.state[1] = .down;
    try log.hears(&game, .cyborg_drill_land_3);
    try t.expect(game.sounds.contains(.cyborg_drill_last_great_3));
    // nobody at all: he takes off, lands, the bit runs down
    game = armed(3, .right);
    lasts(&game);
    log = .{};
    try log.run(&game, .empty, 100);
    try log.is(3, &.{
        .{ .at = 0, .word = "throw" }, .{ .at = 26, .word = "land" }, .{ .at = 52, .word = "stop" },
    });
}

test "drill heard: the held bit, a bite each time it bites, the loaded motor under it" {
    inline for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
        var log: Log = .{};
        try log.run(&game, light, 60);
        try log.is(level, &.{
            .{ .at = 0, .word = "spin" },  .{ .at = 16, .word = "swing" },
            .{ .at = 18, .word = "hit2" }, .{ .at = 26, .word = "bite", .nth = 1 },
            .{ .at = 36, .word = "bite" }, .{ .at = 46, .word = "bite", .nth = 1 },
        });
        const loaded = hum(&game);
        try t.expect(plays(&game, .cyborg_drill_spin_hold) and loaded.pitch < 0);
        // it meets nobody any more: free it turns faster and says no bite
        game.mobs.state[0] = .down;
        log.n = 0;
        try log.run(&game, light, 30);
        try t.expectEqual(0, log.n);
        try t.expect(hum(&game).pitch == 0 and hum(&game).gain > loaded.gain);
        // let go, the last blow meets nobody
        try log.run(&game, .empty, 80);
        try t.expect(log.set.contains(arm_sound.id("cyborg_drill_stop", level - 1, 0)));
        try t.expect(!log.set.contains(arm_sound.id("cyborg_drill_last_great", level - 1, 0)));
    }
}

test "drill heard: one that falls to the last blow's first bite is bored no further" {
    var game = armed(1, .right);
    lasts(&game);
    test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
    var log: Log = .{};
    try log.hears(&game, .cyborg_drill_hit3_1);
    game.mobs.state[0] = .down;
    try log.run(&game, .empty, 80);
    try log.is(1, &.{
        .{ .at = 0, .word = "swing" }, .{ .at = 2, .word = "hit3" },
        .{ .at = 8, .word = "land" },  .{ .at = 44, .word = "stop" },
    });
}

test "drill heard: the bit hums until its blow, labours up again, runs down as he rests" {
    const drill = fight_form_cyborg_drill;
    var game = armed(1, .right);
    game.step(light);
    while (game.player.mode_ticks < drill.thrust_from[0]) : (game.step(.empty)) {
        try t.expect(plays(&game, .cyborg_drill_spin_hold));
        try t.expectEqual(humming.set_gain, hum(&game).gain);
    }
    try t.expectEqual(0, hum(&game).gain);
    for (0..long) |_| {
        if (hum(&game).gain > 0) break;
        game.step(.empty);
    }
    var before = hum(&game);
    try t.expect(before.pitch < 0 and before.gain < humming.set_gain);
    while (game.player.mode == .attack) : (game.step(.empty)) {
        try t.expect(hum(&game).pitch >= before.pitch and hum(&game).gain >= before.gain);
        before = hum(&game);
    }
    try t.expect(game.sounds.contains(.cyborg_drill_stop_1));
    try t.expectEqual(0, hum(&game).gain);

    // he gathers: up and up until he takes off
    var gathers = armed(2, .right);
    lasts(&gathers);
    gathers.step(.empty);
    before = hum(&gathers);
    for (0..long) |_| {
        if (gathers.sounds.contains(.cyborg_drill_throw_2)) break;
        try t.expect(hum(&gathers).pitch >= before.pitch);
        before = hum(&gathers);
        gathers.step(.empty);
    }
    try t.expect(before.pitch > 0);
    try t.expectEqual(0, hum(&gathers).gain);
}

test "drill heard: a tap below and a held way, out of the ground, up fly two, the blade runs" {
    inline for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 38, 0 }, .{ 40, 6 } });
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 100);
        const tap = [_]Said{
            .{ .at = 0, .word = "spin" },   .{ .at = 20, .word = "dive" },
            .{ .at = 30, .word = "below" }, .{ .at = 48, .word = "burst" },
            .{ .at = 50, .word = "hit1" },  .{ .at = 52, .word = "hit2", .nth = 1 },
            .{ .at = 80, .word = "land" },
        };
        // thrown up with no stack left they fall on the grass
        try log.is(level, &(tap ++ if (level == 1) [_]Said{
            .{ .at = 84, .word = "land" },
        } else [_]Said{
            .{ .at = 83, .word = "whirl", .level = level - 1 },
        }));
        game = armed(level, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 88, 0 }, .{ 104, 6 } });
        log = .{};
        try log.run(&game, heavy, 32);
        try log.run(&game, heavy.unionWith(right), 36);
        try log.run(&game, .empty, 70);
        const way = [_]Said{
            .{ .at = 0, .word = "spin" },   .{ .at = 20, .word = "dive" },
            .{ .at = 30, .word = "below" }, .{ .at = 68, .word = "burst_great" },
            .{ .at = 70, .word = "hit1" },  .{ .at = 72, .word = "hit2", .nth = 1 },
        };
        const blade = if (level == 3) [_]Said{.{ .at = 80, .word = "ring" }} else [_]Said{};
        try log.is(level, &(way ++ blade ++ [_]Said{
            .{ .at = 110, .word = "land" },
        } ++ if (level == 1) [_]Said{
            .{ .at = 112, .word = "land" },
        } else [_]Said{
            .{ .at = 111, .word = "whirl", .level = level - 1 },
        }));
    }
}

test "drill heard: the blade's cut on who stands on the way, once however many" {
    var game = armed(3, .right);
    try until(&game, heavy, fight_form_cyborg_drill.burrows);
    wait(&game, heavy.unionWith(right), 40);
    test_wheel.placed(&game, .crab, 3, .{ .{ -66, 0 }, .{ -66, 0 }, .{ -66, 0 } });
    try until(&game, .empty, fight_form_cyborg_drill.leaps);
    var log: Log = .{};
    try log.run(&game, .empty, 80);
    try t.expect(log.set.contains(.cyborg_drill_ring_3));
    var cuts: usize = 0;
    for (log.sounds[0..log.n]) |sound| cuts += @intFromBool(sound == .cyborg_drill_hit1_3);
    try t.expectEqual(1, cuts);
}

test "drill heard: below it rumbles, climbs over the way, faint where he stands, cut by the burst" {
    for ([_]bool{ true, false }) |held| {
        var game = armed(1, .right);
        const key: input_control.Actions = if (held) heavy else .empty;
        game.step(heavy);
        var falls = false;
        while (game.player.mode == .attack and !game.player.niche.gone) {
            // the hole opens: into the ground he falls without the motor
            if (game.sounds.contains(.cyborg_drill_dive_1)) falls = true;
            try t.expectEqual(falls, hum(&game).gain == 0);
            game.step(key);
        }
        try t.expect(falls);
        try t.expect(game.sounds.contains(.cyborg_drill_below_1));
        var low = hum(&game).pitch;
        for (0..40) |_| {
            if (!game.player.niche.gone) break;
            try t.expect(plays(&game, .cyborg_drill_below_hold));
            try t.expect(hum(&game).pitch >= low);
            low = hum(&game).pitch;
            game.step(key.unionWith(if (held) right else .empty));
        }
        // half an octave at the end, whether the way was long or short
        if (!held) try t.expect(low > 90);
        if (held) {
            const goes = hum(&game).gain;
            game.step(heavy);
            try t.expect(hum(&game).gain > 0 and hum(&game).gain < goes);
            // a slowed tick leaves no gap
            for (0..2) |_| game.statuses.add(.player, .slow, 9000, 2);
            var lagged = false;
            for (0..30) |_| {
                game.step(heavy);
                lagged = lagged or game.player.lags;
                try t.expect(plays(&game, .cyborg_drill_below_hold));
            }
            try t.expect(lagged);
            for (0..10) |_| {
                if (plays(&game, .cyborg_drill_below_hold)) game.step(.empty);
            }
        }
        const burst: recipe.Id = if (held) .cyborg_drill_burst_great_1 else .cyborg_drill_burst_1;
        try t.expect(game.sounds.contains(burst));
        try t.expectEqual(0, hum(&game).gain);
    }
}

test "drill heard: a menu, his death, a change, another arm, a blow: still on that tick" {
    const burrows = fight_form_cyborg_drill.burrows;
    var menu = armed(1, .right);
    try until(&menu, heavy, burrows);
    wait(&menu, heavy, 5);
    menu.step(heavy.unionWith(test_util.press(.menu)));
    try t.expectEqual(Held.silent, menu.sounds.held);

    var dies = armed(1, .right);
    try until(&dies, heavy, burrows);
    wait(&dies, heavy, 5);
    dies.vitals.health = 0;
    dies.step(heavy);
    try t.expectEqual(0, hum(&dies).gain);
    try t.expectEqual(0, said(&dies));

    var changes = armed(1, .right);
    try until(&changes, heavy, burrows);
    wait(&changes, heavy, 5);
    changes.vitals.form_time = 0;
    while (changes.player.mode == .attack) changes.step(heavy);
    try t.expectEqual(0, hum(&changes).gain);

    // the bit turns: with another arm it is gone, struck it runs down
    var swaps = armed(1, .right);
    swaps.skilltree.put_arm_level(.staff, 1);
    swaps.step(light);
    wait(&swaps, light, 30);
    try t.expect(hum(&swaps).gain > 0);
    swaps.player.arms.held = .staff;
    swaps.player.set_mode(.idle);
    swaps.step(.empty);
    try t.expectEqual(0, hum(&swaps).gain);
    try t.expectEqual(0, said(&swaps));
    for ([_]combat.Move{ .light1, fight_form_cyborg_drill.dives }) |move| {
        var struck = armed(1, .right);
        struck.step(if (move == .light1) light else heavy);
        wait(&struck, .empty, 5);
        try t.expect(hum(&struck).gain > 0 and struck.player.move == move);
        _ = hurt.by_mob(struck.make_scene(), 5, struck.player.feet_middle(), .claw);
        struck.step(.empty);
        try t.expect(struck.sounds.contains(.cyborg_drill_stop_1));
        try t.expectEqual(0, hum(&struck).gain);
        struck.step(.empty);
        try t.expectEqual(0, said(&struck));
    }
}

test "drill heard: on boards the motor does not even start" {
    const wide = game_overworld.tile_index(.{ 0, 16 });
    var game = armed(2, .right);
    for (0..wide * 200) |k| {
        if (game_overworld.grids.surface[k] != .wood or game.solid.isSet(k)) continue;
        test_util.feet_at(&game, fixed.from_px(.{
            @intCast(k % wide * 16 + 8), @intCast(k / wide * 16 + 8),
        }));
        break;
    } else return error.NoSuchPlace;
    var log: Log = .{};
    for (0..30) |_| {
        try log.step(&game, heavy);
        try t.expectEqual(0, hum(&game).gain);
    }
    try log.is(2, &.{.{ .at = 0, .word = "stop" }});
}

test "drill heard: a big foe: the last blow that tears nobody loose, its quarters low and back" {
    for (levels) |level| {
        var game = armed(level, .right);
        lasts(&game);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 34, 0 }});
        var log: Log = .{};
        var pitches: [8]i8 = undefined;
        var turns: usize = 0;
        for (0..Spin.stack_ticks * 4) |_| {
            try log.step(&game, .empty);
            for (game.sounds.slice()) |entry| {
                const name = @tagName(entry.sound);
                if (!std.mem.startsWith(u8, name, "cyborg_drill_whirl")) continue;
                pitches[turns] = entry.pitch;
                turns += 1;
            }
        }
        try t.expect(log.set.contains(arm_sound.id("cyborg_drill_last", level - 1, 0)));
        try t.expect(!log.set.contains(arm_sound.id("cyborg_drill_last_great", level - 1, 0)));
        // away and back again: a quarter, two from the second level on
        try t.expectEqual(@as(usize, if (level == 1) 2 else 4), turns);
        try t.expect(pitches[0] < 0 and pitches[turns - 1] == 0);
        if (level > 1) {
            try t.expect(pitches[1] < pitches[0]);
            try t.expectEqual(pitches[0], pitches[2]);
        }
    }
}

// a man with a sword in his hand
fn field() Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.player.dir = .right;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

test "drill heard: as a man too: one begins to whirl by its stacks, each gone lower, a bump" {
    for (1..Spin.most + 1) |given| {
        var game = field();
        test_wheel.placed(&game, .crab, 1, .{.{ 50, 0 }});
        spun.give(game.make_scene(), 0, .{ .stacks = @intCast(given), .way = .{ 0.4, 0 } });
        game.step(.empty);
        try t.expect(game.sounds.contains(arm_sound.id("cyborg_drill_whirl", given - 1, 0)));
        for (0..given) |gone| {
            const left = given - gone - 1;
            for (@intFromBool(gone == 0)..Spin.stack_ticks - 1) |_| {
                game.step(.empty);
                try t.expectEqual(0, said(&game));
            }
            game.step(.empty);
            const lower = arm_sound.id("cyborg_drill_whirl", left -| 1, 0);
            try t.expect(game.sounds.of(lower).?.pitch < 0);
            try t.expectEqual(1, said(&game));
        }
        // it stops and is still
        for (0..60) |_| {
            game.step(.empty);
            try t.expectEqual(0, said(&game));
        }
    }
    for (1..Spin.most + 1) |given| {
        var game = field();
        test_wheel.placed(&game, .crab, 2, .{ .{ 40, 0 }, .{ 70, 0 } });
        spun.give(game.make_scene(), 0, .{ .stacks = @intCast(given), .way = .{ 1, 0 } });
        var log: Log = .{};
        for (0..long) |_| {
            if (game.statuses.spin.bumps[0].live) break;
            try log.step(&game, .empty);
        }
        // the one it is handed to begins without a word of its own
        try log.run(&game, .empty, 5);
        try t.expectEqual(2, log.n);
        try t.expectEqual(arm_sound.id("cyborg_drill_bump", given - 1, 0), log.sounds[1]);
    }
}

test "drill heard: a bump covers what begins with it, one right after another is silent" {
    for ([_]bool{ false, true }) |right_after| {
        var game = field();
        test_wheel.placed(&game, .crab, 3, .{ .{ 40, 0 }, .{ 70, 0 }, .{ 40, 60 } });
        spun.give(game.make_scene(), 0, .{ .stacks = 3, .way = .{ 1, 0 } });
        const bump = for (0..long) |_| {
            // a look ahead: does it come with this tick
            var next = game;
            next.step(.empty);
            if (next.statuses.spin.bumps[0].live) break true;
            game.step(.empty);
        } else false;
        try t.expect(bump);
        if (right_after) game.statuses.spin.bumps[Spin.bumps_most - 1] = .{
            .live = true,
            .heard = true,
            .tick = game.tick - 1,
        } else spun.give(game.make_scene(), 2, .{ .stacks = 1, .way = .{ 0, 0.5 } });
        game.step(.empty);
        try t.expect(game.statuses.spin.bumps[0].live);
        try t.expectEqual(@intFromBool(!right_after), said(&game));
        try t.expectEqual(!right_after, game.sounds.contains(.cyborg_drill_bump_3));
    }
}

test "drill heard: off him and off a wall a dull knock, far away nothing" {
    var game = field();
    test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
    spun.give(game.make_scene(), 0, .{ .stacks = 1, .way = .{ -1.5, 0 } });
    var log: Log = .{};
    try log.run(&game, .empty, 60);
    try t.expect(log.n == 2 and log.sounds[1] == .cyborg_drill_land_1);

    var walled = field();
    test_wheel.placed(&walled, .crab, 1, .{.{ 32, 0 }});
    test_util.wall_by(&walled, .{ 1, 0 }, 2);
    spun.give(walled.make_scene(), 0, .{ .stacks = 1, .way = .{ 1.5, 0 } });
    log = .{};
    try log.run(&walled, .empty, 30);
    try t.expect(log.n == 2 and log.sounds[1] == .cyborg_drill_land_1);

    var far = field();
    test_wheel.placed(&far, .crab, 1, .{.{ 60, 0 }});
    test_util.feet_at(&far, far.player.feet_middle() - fixed.from_px(.{ 0, -300 }));
    spun.give(far.make_scene(), 0, .{ .stacks = 1, .way = .{ 0.5, 0 } });
    far.step(.empty);
    try t.expect(far.statuses.spin.runs(.mob(0)));
    try t.expectEqual(0, said(&far));
}

test "drill heard: nine whirl among each other: one of them at a time, bumps never on each other" {
    var game = field();
    test_wheel.placed(&game, .crab, 9, .{
        .{ 40, 0 },  .{ 60, 0 },   .{ 80, 0 },   .{ 40, 18 },  .{ 60, 18 },
        .{ 80, 18 }, .{ 40, -18 }, .{ 60, -18 }, .{ 80, -18 },
    });
    for (0..9) |i| {
        const way: f32 = if (i % 2 == 0) 0.8 else -0.8;
        spun.give(game.make_scene(), i, .{ .stacks = 3, .way = .{ way, way / 2 } });
    }
    var last: ?u32 = null;
    var heard: usize = 0;
    var lately: [humming.apart_ticks]usize = @splat(0);
    for (0..500) |tick| {
        game.step(.empty);
        try t.expect(said(&game) <= 1);
        // a bump and one that begins or runs out, never a rattle of them
        lately[tick % lately.len] = said(&game);
        var n: usize = 0;
        for (lately) |one| n += one;
        try t.expect(n <= 2);
        for (game.sounds.slice()) |entry| {
            const name = @tagName(entry.sound);
            if (!std.mem.startsWith(u8, name, "cyborg_drill_bump")) continue;
            if (last) |before| try t.expect(game.tick - before >= humming.apart_ticks);
            last = game.tick;
            heard += 1;
        }
    }
    try t.expect(heard >= 3);
}

// a level's own fights: the chain and the held bit twice, both ways below, small foes and a big one
fn plays_level(level: u2, log: *Log) !void {
    const row = [3][2]i32{ .{ 34, 0 }, .{ 58, 3 }, .{ 74, -3 } };
    for ([_]bool{ false, true }) |held| {
        var game = armed(level, .right);
        for (0..3) |_| {
            game.player.dir = .right;
            test_wheel.placed(&game, .crab, 3, row);
            log.n = 0;
            for (0..90) |tick| {
                log.n = 0;
                const down = if (held) tick < 60 else tick % 4 == 0 and tick < 60;
                try log.step(&game, if (down) light else .empty);
            }
            try log.run(&game, .empty, 100);
        }
    }
    for ([_]usize{ 1, 60 }) |ticks| {
        var game = armed(level, .right);
        for (0..3) |_| {
            game.player.dir = .right;
            test_wheel.placed(&game, .crab, 2, .{ .{ 38, 0 }, .{ 40, 4 } });
            log.n = 0;
            try log.run(&game, heavy, ticks);
            try log.run(&game, .empty, 140);
        }
    }
    var flies = armed(level, .right);
    lasts(&flies);
    test_wheel.placed(&flies, .crab, 3, .{ .{ 20, 0 }, .{ 45, 3 }, .{ 60, -3 } });
    try log.run(&flies, .empty, 100);
    var stopped = armed(level, .right);
    lasts(&stopped);
    test_wheel.placed(&stopped, test_util.big, 1, .{.{ 34, 0 }});
    try log.run(&stopped, .empty, 100);
}

// the first level flies through nobody, the blade is the third's
const never = [_]recipe.Id{
    .cyborg_drill_throw_1,
    .cyborg_drill_hit4_1,
    .cyborg_drill_hit4_1_b,
    .cyborg_drill_ring_1,
    .cyborg_drill_ring_2,
};

test "drill heard: every sound of the set, a level only its own, none of the saber's" {
    var all: Heard = .empty;
    for (levels) |level| {
        var log: Log = .{};
        try plays_level(level, &log);
        all.setUnion(log.set);
        // one that whirls sounds by its stacks
        for (levels) |stacks| for ([_][]const u8{ "whirl", "bump", "land" }) |word| {
            var name: [24]u8 = undefined;
            const own = try std.fmt.bufPrint(&name, "cyborg_drill_{s}_{d}", .{ word, stacks });
            log.set.remove(std.meta.stringToEnum(recipe.Id, own).?);
        };
        try test_heard.only_its_own(log.set, level);
    }
    for (1..Spin.most + 1) |given| {
        var game = field();
        test_wheel.placed(&game, .crab, 2, .{ .{ 40, 0 }, .{ 64, 0 } });
        spun.give(game.make_scene(), 0, .{ .stacks = @intCast(given), .way = .{ 1, 0 } });
        for (0..60) |_| try test_heard.listens(&game, .empty, arm, &all);
    }
    try test_heard.all_but(all, arm, &never);
}
