//! the saber as it is heard: each moment's sound on its tick, what hums, what cuts it

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_cyborg_saber = @import("../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../art/form/cyborg/saber/bite_ticks.zig");
const input_control = @import("../../input/control.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const system_weapon = @import("../weapon.zig");
const arm_sound = @import("arm_sound.zig");
const test_heard = @import("test_heard.zig");
const test_saber = @import("test_saber.zig");
const test_wheel = @import("test_wheel.zig");
const LiveWire = @import("Saber/LiveWire.zig");

const Heard = test_heard.Heard;
const Actions = input_control.Actions;
const Mob = @TypeOf(@as(Game, undefined).mobs.kind[0]);
const armed = test_saber.armed;
const wait = test_saber.wait;
const long_hold = test_saber.long_hold;
const arm = "cyborg_saber";
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const cleaves = fight_form_cyborg_saber.cleaves;
const rises = fight_form_cyborg_saber.rises;
const winds = fight_form_cyborg_saber.winds;
const hews = fight_form_cyborg_saber.hews;
const saws = fight_form_cyborg_saber.saws;
// ticks no moment here takes
const long = 300;

const Said = struct { at: u32, word: []const u8, nth: usize = 0 };

// what the game plays, in the order it plays it
const Log = struct {
    const most = 128;

    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    pitches: [most]i8 = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: Actions) !void {
        try test_heard.listens(game, keys, arm, &log.set);
        for (game.sounds.slice()) |entry| {
            const name = @tagName(entry.sound);
            try t.expect(!std.mem.startsWith(u8, name, "sizzle"));
            if (!std.mem.startsWith(u8, name, arm)) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.pitches[log.n] = entry.pitch;
            log.n += 1;
        }
    }

    fn run(log: *Log, game: *Game, keys: Actions, ticks: usize) !void {
        for (0..ticks) |_| try log.step(game, keys);
    }

    fn drops(log: *Log, comptime word: []const u8) void {
        var kept: usize = 0;
        for (0..log.n) |i| {
            if (says(log.sounds[i], word)) continue;
            log.at[kept] = log.at[i];
            log.sounds[kept] = log.sounds[i];
            log.pitches[kept] = log.pitches[i];
            kept += 1;
        }
        log.n = kept;
    }

    fn count(log: *const Log, comptime word: []const u8) usize {
        var n: usize = 0;
        for (log.sounds[0..log.n]) |sound| n += @intFromBool(says(sound, word));
        return n;
    }

    // exactly these of `level`, ticks counted from the first; those of one tick in any order
    fn is(log: *const Log, level: u2, wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {t}\n", .{ log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        for (wanted) |one| {
            var name: [40]u8 = undefined;
            const second = one.nth % 2 == 1 and std.mem.startsWith(u8, one.word, "hit");
            const own = try std.fmt.bufPrint(&name, arm ++ "_{s}_{d}{s}", .{
                one.word, level, if (second) "_b" else "",
            });
            for (0..log.n) |i| {
                if (log.at[i] - log.at[0] != one.at) continue;
                if (std.mem.eql(u8, own, @tagName(log.sounds[i]))) break;
            } else {
                std.debug.print("M not at {d}: {s}\n", .{ one.at, own });
                return error.NotHeard;
            }
        }
    }
};

fn says(sound: recipe.Id, comptime word: []const u8) bool {
    const name = @tagName(sound);
    const own = arm ++ "_" ++ word ++ "_";
    return std.mem.startsWith(u8, name, own) and std.ascii.isDigit(name[own.len]);
}

fn hum(game: *const Game) Held.Want {
    return game.sounds.held[LiveWire.voice];
}

fn plays(game: *const Game, sound: recipe.Id) bool {
    return hum(game).gain > 0 and hum(game).loop == @backingInt(sound);
}

// until `sound` begins
fn hears(game: *Game, sound: recipe.Id) !void {
    for (0..long) |_| {
        if (game.sounds.contains(sound)) return;
        game.step(.empty);
    }
    return error.NeverHeard;
}

// how many of the arm's sounds begin in this tick
fn said(game: *const Game) usize {
    var n: usize = 0;
    for (game.sounds.slice()) |entry| {
        n += @intFromBool(std.mem.startsWith(u8, @tagName(entry.sound), arm));
    }
    return n;
}

// a cut's own sounds: its swing, each bite on its tick, the one that lets go
fn cut(comptime own: []const u16, comptime first: Said, comptime last: []const u8) []const Said {
    return comptime blk: {
        var out: [own.len + 1]Said = undefined;
        out[0] = first;
        for (own, out[1..], 0..) |at, *one, k| one.* = .{
            .at = at - own[0] + bite_ticks.swings,
            .word = if (k + 1 == own.len) last else "hit" ++ .{'1' + @as(u8, @min(k, 3))},
            .nth = k,
        };
        const all = out;
        break :blk &all;
    };
}

// what comes after it, ticks from its last bite
fn then(comptime own: []const Said, comptime more: []const Said) []const Said {
    return comptime blk: {
        var out: [more.len]Said = undefined;
        for (more, &out) |one, *to| to.* = .{
            .at = own[own.len - 1].at + one.at,
            .word = one.word,
            .nth = one.nth,
        };
        const all = out;
        break :blk own ++ &all;
    };
}

// the heavy called as the player calls it, `held` ticks, then all of it
fn heavies(log: *Log, game: *Game, move: combat.Move, held: usize) !void {
    var down = heavy;
    if (move == hews) down = heavy.unionWith(test_saber.towards(game.player.dir));
    if (move == rises) {
        game.player.mode = .attack;
        game.player.move = .light3;
        game.player.mode_ticks = game.player.spec().chain_from;
    }
    try log.run(game, down, 1);
    try t.expectEqual(move, game.player.move);
    if (held > 1) try log.run(game, heavy, held - 1);
    for (0..long) |_| {
        try log.step(game, .empty);
        if (game.player.mode != .attack) break;
    }
    // whom he threw comes down
    try log.run(game, .empty, 40);
}

fn heard_of(level: u2, move: combat.Move, held: usize, kind: Mob, comptime off: anytype) !Log {
    var game = armed(level, .right);
    if (move == winds) test_saber.dashes(&game);
    test_wheel.placed(&game, kind, off.len, off);
    var log: Log = .{};
    try heavies(&log, &game, move, held);
    return log;
}

test "saber heard: chop, back chop, lance, riposte: each bite on its tick, the last lets go" {
    inline for (levels, 0..) |level, gain| {
        inline for (.{
            .{ .light1, bite_ticks.chop, "last" },  .{ .light2, bite_ticks.chop, "last" },
            .{ .light3, bite_ticks.lance, "last" }, .{ .riposte, bite_ticks.lance, "last_great" },
        }, 0..) |own, k| {
            const move: combat.Move = own[0];
            errdefer std.debug.print("M {t} level {d}\n", .{ move, level });
            var game = armed(level, .right);
            test_wheel.placed(&game, .banger, 1, .{.{ 21, 0 }});
            game.player.set_mode(.attack);
            game.player.follow(move);
            var log: Log = .{};
            try log.run(&game, .empty, 80);
            try log.is(level, cut(own[1][gain], swing, own[2]));
            // three swings, three pitches
            try t.expectEqual(arm_sound.pitch(@min(k, 2)), log.pitches[0]);
        }
    }
}

test "saber heard: a cut that meets nobody is its swing alone, no bite; a blow falls in the soil" {
    for (levels) |level| {
        for ([_]combat.Move{ .light1, .light2, .light3 }) |move| {
            var game = armed(level, .right);
            game.player.set_mode(.attack);
            game.player.follow(move);
            var log: Log = .{};
            try log.run(&game, .empty, 80);
            const own = [_]Said{ .{ .at = 0, .word = "swing" }, .{ .at = 2, .word = "soil" } };
            try log.is(level, if (move == .light1) &own else own[0..1]);
        }
        const far = .{.{ 200, 90 }};
        const own = [_]Said{ .{ .at = 0, .word = "swing" }, .{ .at = 2, .word = "soil" } };
        try (try heard_of(level, cleaves, 1, .crab, far)).is(level, &own);
        try (try heard_of(level, hews, 1, .crab, far)).is(level, own[0..1]);
        const leaps = try heard_of(level, rises, 1, .crab, far);
        // up, over, the blade into the ground and out again
        if (level > 1) try leaps.is(level, &.{
            .{ .at = 0, .word = "swing" }, .{ .at = 22, .word = "fall" },
            .{ .at = 28, .word = "soil" }, .{ .at = 40, .word = "soil" },
        }) else try leaps.is(level, own[0..1]);
        const rolls = try heard_of(level, winds, 1, .crab, far);
        try rolls.is(level, &.{
            .{ .at = 0, .word = "spin" },  .{ .at = 24, .word = "stop" },
            .{ .at = 24, .word = "soil" },
        });
    }
}

test "saber heard: a foe that dies on the blade: no last bite, it flies apart" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
    game.step(light);
    try hears(&game, .cyborg_saber_hit2_3_b);
    game.mobs.state[0] = .down;
    var log: Log = .{};
    try log.run(&game, .empty, 40);
    try t.expectEqual(0, log.count("last") + log.count("hit3"));
    // felled by a bite itself
    game = armed(3, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 21, 0 }, .{ 23, 4 } });
    for (0..2) |i| {
        game.mobs.shield[i].heat();
        game.mobs.hp[i] = 1;
    }
    log = .{};
    try log.run(&game, light, 1);
    try log.run(&game, .empty, 40);
    try t.expectEqual(1, log.count("break"));
}

test "saber heard: held it saws, a bite a beat over the live blade; let go it is cut and tears" {
    for (levels, 0..) |level, gain| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .banger, 1, .{.{ 21, 0 }});
        var log: Log = .{};
        try log.run(&game, light, 60);
        try t.expect(plays(&game, .cyborg_saber_load1_hold));
        const beat = bite_ticks.saw_beat;
        // from the swing
        const third = 2 + 2 * beat;
        try log.is(level, &.{
            swing,
            .{ .at = 2, .word = "hit1" },
            .{ .at = 2 + beat, .word = "hit2", .nth = 1 },
            .{ .at = third, .word = "hit3" },
            .{ .at = third + beat, .word = "hit4", .nth = 1 },
            .{ .at = third + 2 * beat, .word = "hit4" },
        });
        const loaded = hum(&game);
        try t.expect(loaded.pitch < 0 and loaded.gain < arm_sound.set_gain);
        // nobody there any more: free it runs, says no bite
        game.mobs.state[0] = .down;
        log.n = 0;
        try log.run(&game, light, 20);
        try t.expectEqual(0, log.n);
        try t.expectEqual(0, hum(&game).pitch);
        try t.expect(plays(&game, .cyborg_saber_load1_hold));
        test_wheel.placed(&game, .banger, 1, .{.{ 21, 0 }});
        for (0..long) |_| {
            if (hum(&game).pitch < 0) break;
            game.step(light);
        } else return error.NeverHeard;
        while (game.juice.hit_stop > 0) game.step(light);
        log.n = 0;
        try log.step(&game, .empty);
        try t.expectEqual(0, hum(&game).gain);
        try log.run(&game, .empty, 40);
        try t.expectEqual(1, log.count("last_great"));
        try t.expectEqual(arm_sound.id(arm ++ "_last_great", gain, 0), log.sounds[log.n - 1]);
    }
    // torn out of nobody
    var game = armed(2, .right);
    game.step(light);
    wait(&game, light, 40);
    var log: Log = .{};
    try log.run(&game, .empty, 40);
    try log.is(2, &.{ .{ .at = 0, .word = "swing" }, .{ .at = 2, .word = "soil" } });
}

test "saber heard: a held heavy: three notches catch and hum on, cut as he lets go" {
    const catches = [_]struct { recipe.Id, recipe.Id }{
        .{ .cyborg_saber_load1_1, .cyborg_saber_load1_hold },
        .{ .cyborg_saber_load2_1, .cyborg_saber_load2_hold },
        .{ .cyborg_saber_load3_1, .cyborg_saber_load3_hold },
    };
    for ([_]combat.Move{ cleaves, rises, winds, hews }) |move| for (levels) |level| {
        var game = armed(level, .right);
        if (move == winds) test_saber.dashes(&game);
        if (move == rises) {
            game.player.mode = .attack;
            game.player.move = .light3;
            game.player.mode_ticks = game.player.spec().chain_from;
        }
        game.step(if (move == hews) heavy.unionWith(test_saber.towards(.right)) else heavy);
        try t.expectEqual(move, game.player.move);
        while (game.player.move == move) {
            // drawn back, nothing hums yet
            try t.expectEqual(0, hum(&game).gain);
            try t.expectEqual(0, said(&game));
            game.step(heavy);
        }
        for (0..bite_ticks.notches[2] + 30) |tick| {
            try t.expectEqual(tick, game.player.mode_ticks);
            const notch = bite_ticks.notch_of(@intCast(tick));
            if (notch == 0) try t.expectEqual(0, hum(&game).gain) else {
                const own = catches[notch - 1];
                try t.expect(plays(&game, own[1]));
                const first = @backingInt(own[0]);
                try t.expectEqual(first + level - 1, hum(&game).head);
                try t.expectEqual(notch, hum(&game).take);
                try t.expectEqual(arm_sound.set_gain, hum(&game).gain);
            }
            try t.expectEqual(0, said(&game));
            game.step(heavy);
        }
        // the blade comes round with that tick
        game.step(.empty);
        try t.expectEqual(0, hum(&game).gain);
        const gain = level - 1;
        const spins = arm_sound.id(arm ++ "_spin", gain, 0);
        const swings = arm_sound.id(arm ++ "_swing", gain, 0);
        try t.expect(game.sounds.contains(if (move == winds) spins else swings));
    };
}

test "saber heard: a slowed tick leaves no gap in what hums" {
    for ([_]Actions{ light, heavy }) |key| {
        var game = armed(1, .right);
        wait(&game, key, 40);
        for (0..2) |_| game.statuses.add(.player, .slow, 9000, 2);
        var lagged = false;
        for (0..30) |_| {
            game.step(key);
            lagged = lagged or game.player.lags;
            try t.expect(hum(&game).gain > 0);
        }
        try t.expect(lagged);
    }
}

test "saber heard: a menu, his death, a change, another arm, a blow: still on that tick" {
    for ([_]Actions{ light, heavy }) |key| {
        var humming = armed(1, .right);
        humming.skilltree.arms.set(.staff, 1);
        wait(&humming, key, 45);
        try t.expect(hum(&humming).gain > 0);

        var menu = humming;
        menu.step(key.unionWith(test_util.press(.menu)));
        try t.expectEqual(Held.silent, menu.sounds.held);

        var dies = humming;
        dies.vitals.health = 0;
        dies.step(key);
        try t.expectEqual(0, hum(&dies).gain);
        try t.expectEqual(0, said(&dies));

        var changes = humming;
        changes.vitals.form_time = 0;
        // he holds on as long as he likes, then he is a man again
        while (changes.player.mode == .attack) changes.step(.empty);
        try t.expectEqual(0, hum(&changes).gain);

        var swaps = humming;
        swaps.player.arms.held = .staff;
        swaps.player.set_mode(.idle);
        swaps.step(.empty);
        try t.expectEqual(0, hum(&swaps).gain);
        try t.expectEqual(0, said(&swaps));

        // the next blow begun out of a hurt: while he still flinches his blade does nothing
        var flinches = humming;
        flinches.player.knock = fixed.from_px(.{ 3, 0 });
        flinches.step(key);
        try t.expect(flinches.player.mode == .attack and flinches.player.flinching());
        try t.expectEqual(0, hum(&flinches).gain);

        var struck = humming;
        const beside = struck.player.feet_middle() + fixed.from_px(.{ 12, 0 });
        _ = hurt.by_mob(struck.make_scene(), 5, beside, .claw);
        // in the very tick of the blow
        struck.sounds.held = Held.silent;
        system_weapon.after_mobs(struck.make_scene(), &struck.runs);
        try t.expectEqual(0, hum(&struck).gain);
        struck.step(key);
        try t.expectEqual(0, hum(&struck).gain);
        for (0..3) |_| {
            struck.step(.empty);
            try t.expectEqual(0, said(&struck));
        }
    }
}

// the second beyond the longest blade: what is in the cut takes no spear
const line = .{ .{ 22, 0 }, .{ 72, 0 }, .{ 95, 0 }, .{ 118, 0 } };
const swing: Said = .{ .at = 0, .word = "swing" };

test "saber heard: the cleave: its spears, the crown, the great one it is handed on to" {
    const spears: []const Said = &.{
        .{ .at = 6, .word = "spear" },  .{ .at = 12, .word = "spear" },
        .{ .at = 18, .word = "spear" },
    };
    const crowns: []const Said = &.{
        .{ .at = 6, .word = "spear" },        .{ .at = 16, .word = "crown" },
        .{ .at = 18, .word = "break" },       .{ .at = 22, .word = "spear" },
        .{ .at = 34, .word = "crown_great" }, .{ .at = 36, .word = "break" },
    };
    const tap = bite_ticks.cleave.tap;
    const full = bite_ticks.cleave.full;
    inline for (.{
        .{ 1, 1, cut(tap[0], swing, "last") },
        .{ 1, long_hold, cut(full[0], swing, "last_great") },
        .{ 2, 1, then(cut(tap[1], swing, "last"), spears[0..1]) },
        .{ 2, long_hold, then(cut(full[1], swing, "last"), spears) },
        .{ 3, 1, then(cut(tap[2], swing, "last"), crowns[0..3]) },
        .{ 3, long_hold, then(cut(full[2], swing, "last"), crowns) },
    }) |own| {
        errdefer std.debug.print("M level {d} held {d}\n", .{ own[0], own[1] });
        var log = try heard_of(own[0], cleaves, own[1], .crab, line);
        // those it throws land in their own time
        try t.expect(log.count("thud") >= 1);
        log.drops("thud");
        try log.is(own[0], own[2]);
    }
}

test "saber heard: nobody behind it the held cleave is the great one, a big foe kneels to it" {
    inline for (levels, 0..) |level, gain| {
        const log = try heard_of(level, cleaves, long_hold, .banger, .{.{ 22, 0 }});
        const own = comptime cut(bite_ticks.cleave.full[gain], swing, "last_great");
        try log.is(level, then(own, &.{.{ .at = 6, .word = "knees" }}));
    }
}

// up, then over and down: ticks from the rise's last bite, that is followed one tick later
const nails = [_]Said{
    .{ .at = 11, .word = "fall" },           .{ .at = 17, .word = "hit4", .nth = 4 },
    .{ .at = 18, .word = "hit4", .nth = 5 },
};

test "saber heard: up and down on a small foe: thrown, nailed, hammered into the next" {
    const tap = bite_ticks.rise.tap[0];
    const full = bite_ticks.rise.full[0];
    const falls = [_]Said{
        .{ .at = 11, .word = "fall" },           .{ .at = 17, .word = "hit4", .nth = 5 },
        .{ .at = 18, .word = "hit4", .nth = 6 }, .{ .at = 19, .word = "last" },
    };
    const great = falls[0..3].* ++ [_]Said{.{ .at = 19, .word = "last_great" }};
    const out = [_]Said{.{ .at = 29, .word = "tear" }};
    const hammer = [_]Said{
        .{ .at = 23, .word = "heave" }, .{ .at = 41, .word = "last_great" },
        .{ .at = 43, .word = "ring" },
    };
    inline for (.{
        .{ 1, 1, cut(tap, swing, "last") },
        .{ 1, long_hold, cut(full, swing, "last_great") },
        .{ 2, 1, then(cut(tap, swing, "hit4"), &(nails ++ [_]Said{
            .{ .at = 19, .word = "last" },
        } ++ out)) },
        .{ 2, long_hold, then(cut(full, swing, "hit4"), &(great ++ out)) },
        .{ 3, 1, then(cut(tap, swing, "hit4"), &(nails ++ [_]Said{
            .{ .at = 19, .word = "last" },
        } ++ out)) },
        .{ 3, long_hold, then(cut(full, swing, "hit4"), &(falls ++ hammer)) },
    }) |own| {
        errdefer std.debug.print("M level {d} held {d}\n", .{ own[0], own[1] });
        var log = try heard_of(own[0], rises, own[1], .crab, .{ .{ 22, 0 }, .{ 62, 0 } });
        // off the blade on its back, or thrown
        try t.expect(log.count("thud") >= 1);
        log.drops("thud");
        try log.is(own[0], own[2]);
    }
    // it lies before the blade is in it, its shell on the grass as its height is gone
    var game = armed(2, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
    game.player.mode = .attack;
    game.player.move = .light3;
    game.player.mode_ticks = game.player.spec().chain_from;
    game.step(heavy);
    for (0..long) |_| {
        const before = game.runs.saber.leap.carried_up;
        game.step(.empty);
        if (!game.sounds.contains(.cyborg_saber_thud_2)) continue;
        try t.expect(before > 0 and game.runs.saber.leap.carried_up == 0);
        break;
    } else return error.NeverHeard;
}

test "saber heard: a big foe: its guard ripped, its foot pinned, the splinter breaks" {
    const tap = bite_ticks.rise.tap[0];
    const full = bite_ticks.rise.full[0];
    const rip: Said = .{ .at = 0, .word = "rip" };
    const fall: Said = .{ .at = 10, .word = "fall" };
    const feet = [_]Said{ rip, fall, .{ .at = 16, .word = "thud" } };
    const foot = [_]Said{
        rip,                            fall,
        .{ .at = 16, .word = "last" },  .{ .at = 18, .word = "pin" },
        .{ .at = 38, .word = "break" },
    };
    const deep = [_]Said{
        rip,                                     fall,
        .{ .at = 16, .word = "hit4", .nth = 5 }, .{ .at = 17, .word = "hit4", .nth = 6 },
        .{ .at = 20, .word = "last_great" },     .{ .at = 22, .word = "pin" },
        .{ .at = 54, .word = "break" },
    };
    inline for (.{
        .{ 1, 1, then(cut(tap, swing, "last"), &feet) },
        .{ 1, long_hold, then(cut(full, swing, "last_great"), &feet) },
        .{ 2, 1, then(cut(tap, swing, "hit4"), &foot) },
        .{ 2, long_hold, then(cut(full, swing, "hit4"), &deep) },
        .{ 3, 1, then(cut(tap, swing, "hit4"), &foot) },
        .{ 3, long_hold, then(cut(full, swing, "hit4"), &deep) },
    }) |own| {
        errdefer std.debug.print("M level {d} held {d}\n", .{ own[0], own[1] });
        const log = try heard_of(own[0], rises, own[1], .banger, .{.{ 22, 0 }});
        try log.is(own[0], own[2]);
    }
    // hammered down beside one: the ring rips and pins it
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
    var log: Log = .{};
    game.player.mode = .attack;
    game.player.move = .light3;
    game.player.mode_ticks = game.player.spec().chain_from;
    try log.run(&game, heavy, long_hold);
    try hears(&game, .cyborg_saber_heave_3);
    const stands = game.player.feet_middle() + fixed.from_px(.{ 66, 0 });
    game.mobs.kind[0] = .banger;
    test_util.still(&game, 0);
    game.mobs.pos[0] += stands - game.mobs.feet(0);
    game.mobs.aim[0] = .{ 0, 0 };
    game.runs.saber.leap.carried = null;
    log.n = 0;
    try log.run(&game, .empty, 60);
    try t.expectEqual(1, log.count("ring"));
    try t.expectEqual(1, log.count("rip"));
    try t.expectEqual(1, log.count("pin"));
}

const wheel_bites = [_]Said{
    .{ .at = 0, .word = "spin" },           .{ .at = 2, .word = "hit1" },
    .{ .at = 5, .word = "hit2", .nth = 1 },
};
const opens = [_]Said{ .{ .at = 0, .word = "stop" }, .{ .at = 0, .word = "soil" } };

test "saber heard: the wheel: a small foe bitten and thrown out behind, the chop at its end" {
    inline for (levels) |level| {
        var game = armed(level, .right);
        test_saber.dashes(&game);
        test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
        var log: Log = .{};
        try heavies(&log, &game, winds, 1);
        log.drops("thud");
        if (level == 1) {
            try log.is(1, &(wheel_bites ++ [_]Said{
                .{ .at = 10, .word = "last" }, .{ .at = 10, .word = "stop" },
                .{ .at = 10, .word = "soil" },
            }));
            continue;
        }
        const end = log.at[log.n - 1] - log.at[0];
        try t.expect(end > 12);
        try log.is(level, &.{
            wheel_bites[0],                 wheel_bites[1],
            wheel_bites[2],                 .{ .at = 10, .word = "last" },
            .{ .at = end, .word = "stop" }, .{ .at = end, .word = "soil" },
        });
    }
}

test "saber heard: the wheel hums on the way, lower in a foe; a big one strains it, throws it off" {
    const tap_off = bite_ticks.off[0];
    inline for (levels, 0..) |level, gain| {
        errdefer std.debug.print("M level {d}\n", .{level});
        const near = .{.{ 24, 0 }};
        const pressed = try heard_of(level, winds, 1, .banger, near);
        const front = [_]Said{
            .{ .at = 0, .word = "spin" },            .{ .at = 4, .word = "hit1" },
            .{ .at = 12, .word = "hit2", .nth = 1 }, .{ .at = 18, .word = "hit3" },
            .{ .at = 22, .word = "hit4", .nth = 1 }, .{ .at = 22, .word = "off" },
        };
        const lands = 22 + tap_off;
        try pressed.is(level, &(front ++ [_]Said{
            .{ .at = lands - 6, .word = "fall" }, .{ .at = lands, .word = "stop" },
            .{ .at = lands, .word = "soil" },     .{ .at = lands, .word = "last" },
        }));
        const held = try heard_of(level, winds, long_hold, .banger, near);
        const off = held.at[held.n - 1];
        try t.expectEqual(1, held.count("last_great"));
        try t.expectEqual(1, held.count("off"));
        try t.expectEqual(@as(usize, if (level == 3) 6 else 5), held.count("hit4"));
        const flies = bite_ticks.off[if (gain == 2) 2 else 1];
        const again: u32 = if (level == 3) bite_ticks.again else 0;
        for (held.at[0..held.n], held.sounds[0..held.n]) |at, sound| {
            if (says(sound, "off")) try t.expectEqual(flies + again, off - at);
            if (says(sound, "fall")) try t.expectEqual(6 + again, off - at);
            if (says(sound, "stop")) try t.expectEqual(again, off - at);
            if (says(sound, "soil")) try t.expectEqual(off, at);
        }
    }
    for ([_]Mob{ .crab, .banger }) |kind| {
        var game = armed(1, .right);
        test_saber.dashes(&game);
        test_wheel.placed(&game, kind, 1, .{.{ 40, 0 }});
        game.step(heavy);
        wait(&game, heavy, long_hold);
        const rolls = fight_form_cyborg_saber.rolls;
        while (game.player.move != rolls) game.step(.empty);
        // on its way to it
        try t.expect(plays(&game, .cyborg_saber_load2_hold));
        try t.expectEqual(0, hum(&game).pitch);
        try hears(&game, .cyborg_saber_hit1_1);
        var low = hum(&game).pitch;
        try t.expect(low < 0);
        while (game.sounds.of(.cyborg_saber_off_1) == null and game.player.move == rolls) {
            if (game.runs.saber.wheel.prey == null) break;
            try t.expect(plays(&game, .cyborg_saber_load2_hold));
            try t.expect(hum(&game).pitch >= low);
            low = hum(&game).pitch;
            game.step(.empty);
        }
        try t.expectEqual(kind == .banger, low > 0);
        // thrown off nothing drives it
        if (kind == .banger) try t.expectEqual(0, hum(&game).gain);
        while (game.player.move == rolls) game.step(.empty);
        try t.expectEqual(0, hum(&game).gain);
    }
}

test "saber heard: the hew: stuck in, leaned through, the boot, a ball's stops, the turn" {
    const tap = bite_ticks.hew.tap[0];
    const full = bite_ticks.hew.full[0];
    const boot: Said = .{ .at = 0, .word = "boot" };
    const turn: Said = .{ .at = 3, .word = "turn" };
    const row = .{ .{ 24, 0 }, .{ 64, 0 }, .{ 96, 0 }, .{ -26, 0 } };
    inline for (.{
        .{ 1, 1, then(cut(tap, swing, "tear"), &.{boot}) },
        .{ 1, long_hold, then(cut(full, swing, "last_great"), &.{boot}) },
        .{ 3, 1, then(cut(tap, swing, "tear"), &.{
            boot,                                   turn,
            .{ .at = 5, .word = "hit4", .nth = 4 }, .{ .at = 9, .word = "last" },
        }) },
        .{ 3, long_hold, then(cut(full, swing, "tear"), &.{
            boot,                                   turn,
            .{ .at = 5, .word = "hit4", .nth = 5 }, .{ .at = 9, .word = "last_great" },
        }) },
    }) |own| {
        errdefer std.debug.print("M level {d} held {d}\n", .{ own[0], own[1] });
        var log = try heard_of(own[0], hews, own[1], .crab, row);
        try t.expect(log.count("thud") >= 1);
        log.drops("thud");
        try log.is(own[0], own[2]);
    }
    // a shell on a shell, each higher than the one before
    const log = try heard_of(2, hews, 1, .crab, row);
    try t.expectEqual(3, log.count("boot"));
    var before: i8 = -1;
    for (log.sounds[0..log.n], log.pitches[0..log.n]) |sound, pitch| {
        if (!says(sound, "boot")) continue;
        try t.expect(pitch > before);
        before = pitch;
    }
    // a big one stands the boot, the turn rips its guard, at every level
    inline for (levels) |level| {
        const wall = try heard_of(level, hews, 1, .banger, .{.{ 24, 0 }});
        try wall.is(level, then(cut(tap, swing, "tear"), &.{
            boot,                         turn,
            .{ .at = 9, .word = "last" }, .{ .at = 9, .word = "rip" },
        }));
    }
}

// ticks one the cleave throws is in the air
const cleaved_off = 28;

test "saber heard: whom it threw lands with a thud where it comes down, far away fainter" {
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
    var log: Log = .{};
    try heavies(&log, &game, cleaves, 1);
    try t.expect(says(log.sounds[log.n - 1], "thud") and says(log.sounds[log.n - 2], "last"));
    try t.expectEqual(cleaved_off, log.at[log.n - 1] - log.at[log.n - 2]);
    var gains: [2]u8 = undefined;
    for (&gains, [_]f32{ 0, 150 }) |*gain, off| {
        game.sounds.len = 0;
        const at = fixed.px_float(game.player.feet_middle()) + @Vector(2, f32){ off, 0 };
        LiveWire.heard(game.make_scene(), "thud", at, 0);
        const heard = game.sounds.of(.cyborg_saber_thud_1).?;
        gain.* = heard.gain;
        try t.expectEqual(off > 0, heard.pan > 0);
    }
    try t.expect(gains[1] < gains[0] and gains[0] == arm_sound.set_gain);
}

// what may not stand beside another of them in one tick: the blows
const loud = [_][]const u8{
    "hit1", "hit2", "hit3", "hit4", "last", "last_great", "crown", "crown_great",
};

test "saber heard: in a crowd one blow a tick, whatever each cut and splinter meets" {
    for (levels) |level| for ([_]combat.Move{ cleaves, rises, winds, hews, .light1 }) |move| {
        for ([_]usize{ 1, long_hold }) |held| {
            var game = armed(level, .right);
            if (move == winds) test_saber.dashes(&game);
            test_wheel.placed(&game, .crab, 9, .{
                .{ 22, 0 },  .{ 26, 8 }, .{ 26, -8 }, .{ 56, 0 },  .{ 60, 8 },
                .{ 60, -8 }, .{ 88, 0 }, .{ 90, 8 },  .{ -24, 4 },
            });
            var log: Log = .{};
            if (move == .light1) {
                try log.run(&game, light, held);
                try log.run(&game, .empty, 80);
            } else try heavies(&log, &game, move, held);
            var at: u32 = 0;
            var blows: usize = 0;
            for (log.at[0..log.n], log.sounds[0..log.n]) |tick, sound| {
                if (tick != at) blows = 0;
                at = tick;
                inline for (loud) |word| blows += @intFromBool(says(sound, word));
                try t.expect(blows <= 1);
            }
            try t.expect(log.n > 3);
        }
    };
}

test "saber heard: of the blows in one tick the heaviest, whichever fell first" {
    var game = armed(3, .right);
    const wire = &game.runs.saber.wire;
    for ([_]bool{ false, true }) |great_first| {
        game.sounds.len = 0;
        if (great_first) wire.ends(true);
        wire.bites(0);
        wire.adds(.{ .blow = .ball });
        if (!great_first) wire.ends(true);
        wire.step(game.make_scene());
        try t.expect(game.sounds.contains(.cyborg_saber_last_great_3));
        try t.expectEqual(1, said(&game));
        // and nothing is left for the next tick
        game.sounds.len = 0;
        wire.step(game.make_scene());
        try t.expectEqual(0, said(&game));
    }
}

// a level's own fights: the light pressed, held and as a riposte, each heavy pressed and held, in a
// row, in a crowd's back and at a big one
fn plays_level(level: u2, set: *Heard) !void {
    const row = .{ .{ 22, 0 }, .{ 58, 0 }, .{ 88, 0 }, .{ 118, 0 }, .{ -26, 0 } };
    for ([_]combat.Move{ .light1, .light3, .riposte, saws }) |move| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
        var log: Log = .{};
        game.player.set_mode(.attack);
        game.player.follow(if (move == saws) .light1 else move);
        game.player.hold = move == saws;
        try log.run(&game, if (move == saws) light else .empty, 60);
        try log.run(&game, .empty, 60);
        // the other take of each bite: the next cut
        test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
        try log.run(&game, light, if (move == .light1) 60 else 1);
        try log.run(&game, .empty, 60);
        set.setUnion(log.set);
    }
    const all = [_]combat.Move{ cleaves, rises, winds, hews };
    for (all) |move| for ([_]usize{ 1, long_hold }) |held| {
        for ([_]Mob{ .crab, .banger }) |kind| {
            set.setUnion((try heard_of(level, move, held, kind, row)).set);
        }
    };
}

// spears are the second level's, crowns, the hammer and its ring the third's, no foot is pinned at
// the first; three the arm had before its own set
const never = [_]recipe.Id{
    .cyborg_saber_1,             .cyborg_saber_2,             .cyborg_saber_3,
    .cyborg_saber_spear_1,       .cyborg_saber_crown_1,       .cyborg_saber_crown_2,
    .cyborg_saber_crown_great_1, .cyborg_saber_crown_great_2, .cyborg_saber_heave_1,
    .cyborg_saber_heave_2,       .cyborg_saber_ring_1,        .cyborg_saber_ring_2,
    .cyborg_saber_pin_1,
};

test "saber heard: every sound of the set, a level only its own, none it had before" {
    var all: Heard = .empty;
    for (levels) |level| {
        var set: Heard = .empty;
        try plays_level(level, &set);
        try test_heard.only_its_own(set, level);
        all.setUnion(set);
    }
    // whom the first level fells flies apart
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
    game.mobs.shield[0].heat();
    game.mobs.hp[0] = 1;
    var log: Log = .{};
    try log.run(&game, light, 1);
    try log.run(&game, .empty, 60);
    all.setUnion(log.set);
    try test_heard.all_but(all, arm, &never);
}
