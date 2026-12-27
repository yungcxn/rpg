//! the gun as it is heard: each moment's sound on its tick, what growls under him, what cuts it

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_gun = @import("../../fight/form/pirate/gun.zig");
const input_control = @import("../../input/control.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");
const test_gun = @import("test_gun.zig");
const test_heard = @import("test_heard.zig");
const test_wheel = @import("test_wheel.zig");

const Heard = test_heard.Heard;
const gunner = test_gun.gunner;
const arm = "gun";
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
// ticks no moment here takes
const long = 300;

const Said = struct { at: u32, word: []const u8, nth: usize = 0 };

// what the game plays, in the order it plays it
const Log = struct {
    const most = 128;

    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: input_control.Actions) !void {
        game.vitals.stamina = (@TypeOf(game.vitals){}).stamina;
        try test_heard.listens(game, keys, arm, &log.set);
        for (game.sounds.slice()) |entry| {
            for ([_]recipe.Id{ .slam, .clank, .swing }) |old| try t.expect(entry.sound != old);
            if (!std.mem.startsWith(u8, @tagName(entry.sound), arm ++ "_")) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    fn run(log: *Log, game: *Game, keys: input_control.Actions, ticks: usize) !void {
        for (0..ticks) |_| try log.step(game, keys);
    }

    // a light pressed on and on, let go for good once `sound` is heard
    fn taps_until(log: *Log, game: *Game, sound: recipe.Id) !void {
        for (0..long) |tick| {
            try log.step(game, if (tick % 6 < 2) light else .empty);
            if (game.sounds.contains(sound)) return;
        }
        return error.NeverHeard;
    }

    // exactly these of `level`, ticks counted from the first
    fn is(log: *const Log, level: u2, comptime wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {d} {t}\n", .{ level, log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        inline for (wanted, 0..) |one, i| {
            const own = arm_sound.id(arm ++ "_" ++ one.word, level - 1, one.nth);
            try t.expectEqual(own, log.sounds[i]);
            try t.expectEqual(one.at, log.at[i] - log.at[0]);
        }
    }

    fn count(log: *const Log, comptime word: []const u8) usize {
        var n: usize = 0;
        for (log.sounds[0..log.n]) |sound| {
            n += @intFromBool(std.mem.startsWith(u8, @tagName(sound), arm ++ "_" ++ word));
        }
        return n;
    }
};

fn growl(game: *const Game) Held.Want {
    return game.sounds.held[0];
}

fn growls(game: *const Game, sound: recipe.Id) bool {
    return growl(game).gain > 0 and growl(game).loop == @backingInt(sound);
}

test "gun heard: shove, turn, stamp, a load after the other, out they go in turn" {
    inline for (levels) |level| {
        var game = gunner(level);
        var log: Log = .{};
        try log.taps_until(&game, arm_sound.id("gun_ball", level - 1, 0));
        // not on to the next chain
        try log.run(&game, .empty, 30);
        const chain = [_]Said{
            .{ .at = 0, .word = "wind" },      .{ .at = 16, .word = "thrust" },
            .{ .at = 19, .word = "turnwind" }, .{ .at = 29, .word = "whirl" },
            .{ .at = 53, .word = "catch" },    .{ .at = 54, .word = "up" },
            .{ .at = 78, .word = "stamp" },    .{ .at = 80, .word = "load1" },
        };
        try log.is(level, &(chain ++ switch (level) {
            1 => [_]Said{
                .{ .at = 100, .word = "ball" }, .{ .at = 100, .word = "flyball" },
                .{ .at = 114, .word = "skid" }, .{ .at = 120, .word = "ballend" },
            },
            2 => [_]Said{
                .{ .at = 86, .word = "load2" },     .{ .at = 106, .word = "chain" },
                .{ .at = 106, .word = "flychain" }, .{ .at = 118, .word = "ball" },
                .{ .at = 118, .word = "flyball" },  .{ .at = 130, .word = "chainend" },
                .{ .at = 138, .word = "ballend" },  .{ .at = 140, .word = "skid" },
            },
            else => [_]Said{
                .{ .at = 86, .word = "load2" },     .{ .at = 92, .word = "load3" },
                .{ .at = 112, .word = "grape" },    .{ .at = 112, .word = "flygrape" },
                .{ .at = 124, .word = "grapeend" }, .{ .at = 124, .word = "chain" },
                .{ .at = 124, .word = "flychain" }, .{ .at = 136, .word = "ball" },
                .{ .at = 136, .word = "flyball" },  .{ .at = 148, .word = "chainend" },
                .{ .at = 156, .word = "ballend" },  .{ .at = 162, .word = "skid" },
            },
        }));
    }
}

fn struck(level: u2, move: combat.Move, spots: [2][2]i32) !Log {
    return struck_after(level, move, spots, 0);
}

// `move` of his from its first tick, loaded, two still ones before him; `blows` met before it
fn struck_after(level: u2, move: combat.Move, spots: [2][2]i32, blows: usize) !Log {
    var game = gunner(level);
    game.runs.gun.din.blows = @intCast(blows);
    test_wheel.placed(&game, .crab, 2, spots);
    for (0..2) |i| {
        game.mobs.hp[i] = 4000;
        test_util.still(&game, i);
    }
    game.player.set_mode(.attack);
    game.player.follow(move);
    game.runs.gun.loads = if (move == .light4) level else 0;
    var log: Log = .{};
    try log.run(&game, .empty, 90);
    return log;
}

test "gun heard: a blow through two is one sound, the turn's and a ball's come one by one" {
    const both = [2][2]i32{ .{ 24, 0 }, .{ 26, 6 } };
    const far = [2][2]i32{ .{ 60, 0 }, .{ 80, 0 } };
    inline for (levels) |level| {
        const shoved = try struck(level, .light1, both);
        try shoved.is(level, &.{ .{ .at = 0, .word = "thrust" }, .{ .at = 0, .word = "hit" } });
        const turned = try struck(level, .light2, both);
        try turned.is(level, &.{
            .{ .at = 0, .word = "whirl" },             .{ .at = 6, .word = "turnhit" },
            .{ .at = 8, .word = "turnhit", .nth = 1 }, .{ .at = 24, .word = "catch" },
            .{ .at = 34, .word = "fall" },             .{ .at = 36, .word = "fall", .nth = 1 },
        });
        const shot = try struck(level, .light4, far);
        try t.expectEqual(2, shot.count("ballhit"));
        try t.expectEqual(1, shot.count("ballend"));
        const chained: usize = if (level > 1) 2 else 0;
        try t.expectEqual(chained, shot.count("chainhit"));
        try t.expectEqual(chained / 2, shot.count("chainend"));
        // seven shards in two foes
        try t.expectEqual(if (level == 3) 2 else 0, shot.count("grapehit"));
        try t.expectEqual(@intFromBool(level == 3), shot.count("grapeend"));
        // the stamp is its own blow
        const stamped = try struck(level, .light3, both);
        try t.expectEqual(0, stamped.count("hit") + stamped.count("ram"));
    }
}

test "gun heard: the leap, the last its butt meets is the great one, always one" {
    inline for (levels) |level| {
        const lands = ([_]u32{ 36, 38, 42 })[level - 1];
        const head = [_]Said{ .{ .at = 0, .word = "swing" }, .{ .at = 18, .word = "shot" } };
        const tail = [_]Said{
            .{ .at = lands, .word = "slide" }, .{ .at = lands + 10, .word = "bring" },
        };
        const empty = try struck(level, .heavy, .{ .{ 0, 200 }, .{ 0, 200 } });
        try empty.is(level, &(head ++ tail));
        const both = try struck(level, .heavy, .{ .{ 24, 0 }, .{ 26, 6 } });
        try both.is(level, &(head ++ [_]Said{.{ .at = 20, .word = "ram_great" }} ++ tail ++
            [_]Said{.{ .at = 54, .word = "fall", .nth = 1 }}));
    }
    const row = try struck(3, .heavy, .{ .{ 60, 0 }, .{ 80, 0 } });
    try row.is(3, &.{
        .{ .at = 0, .word = "swing" },  .{ .at = 18, .word = "shot" },
        .{ .at = 25, .word = "ram" },   .{ .at = 29, .word = "ram_great", .nth = 1 },
        .{ .at = 42, .word = "slide" }, .{ .at = 52, .word = "bring" },
        .{ .at = 59, .word = "fall" },  .{ .at = 63, .word = "fall", .nth = 1 },
    });

    // a big one ends it: he slides from there, whoever stands behind it
    var game = gunner(3);
    test_wheel.placed(&game, test_util.big, 2, .{ .{ 50, 0 }, .{ 90, 0 } });
    for (0..2) |i| game.mobs.hp[i] = 4000;
    var log: Log = .{};
    try log.run(&game, heavy, 1);
    try log.run(&game, .empty, 90);
    try t.expectEqual(1, log.count("ram"));
    try t.expectEqual(1, log.count("ram_great"));
    try t.expectEqual(1, log.count("slide"));
    try t.expectEqual(0, log.count("fall"));
}

test "gun heard: the ride, a word a stage, then what went off by its stage" {
    inline for (levels) |level| {
        var game = gunner(level);
        var log: Log = .{};
        try log.run(&game, heavy, 110);
        try log.run(&game, .empty, 80);
        const up = [_]Said{
            .{ .at = 0, .word = "climb" },   .{ .at = 18, .word = "mount" },
            .{ .at = 28, .word = "stage1" },
        };
        try log.is(level, &(up ++ switch (level) {
            1 => [_]Said{
                .{ .at = 102, .word = "burst1" }, .{ .at = 132, .word = "drop" },
            },
            2 => [_]Said{
                .{ .at = 44, .word = "stage2" }, .{ .at = 102, .word = "burst2" },
                .{ .at = 136, .word = "drop" },
            },
            else => [_]Said{
                .{ .at = 44, .word = "stage2" },  .{ .at = 60, .word = "stage3" },
                .{ .at = 102, .word = "burst3" }, .{ .at = 140, .word = "drop" },
            },
        }));
    }
}

test "gun heard: it growls from the first stage to the shot, the last growl swells" {
    var game = gunner(3);
    const loops = [_]recipe.Id{ .gun_stage1_hold, .gun_stage2_hold, .gun_stage3_hold };
    game.step(heavy);
    while (game.runs.gun.stage == 0) : (game.step(heavy)) try t.expectEqual(0, growl(&game).gain);
    for (loops, 1..) |loop, stage| {
        while (game.runs.gun.stage == stage) : (game.step(heavy)) {
            try t.expect(growls(&game, loop));
            if (stage == 3) break;
            try t.expectEqual(arm_sound.set_gain, growl(&game).gain);
        }
    }
    var before = growl(&game).gain;
    for (0..long) |_| {
        game.step(heavy);
        try t.expect(growl(&game).gain >= before);
        before = growl(&game).gain;
    }
    try t.expectApproxEqAbs(1.4, @as(f32, @floatFromInt(before)) / arm_sound.set_gain, 0.01);
    game.step(.empty);
    try t.expect(game.sounds.contains(.gun_burst3));
    try t.expectEqual(0, growl(&game).gain);

    // struck off it the gun goes off, another hat takes it out of his hands
    for ([_]bool{ true, false }) |blow| {
        game = gunner(3);
        for (0..60) |_| game.step(heavy);
        try t.expect(growl(&game).gain > 0);
        if (blow) {
            const from = game.player.feet_middle() + fixed.from_px(.{ 20, 0 });
            hurt.take(game.make_scene(), 2, from);
        } else game.player.hats.set = .tricorn;
        game.step(heavy);
        // the other hat's weapon may hold a sound of its own
        for (loops) |loop| try t.expect(!growls(&game, loop));
        const shot = game.sounds.contains(.gun_burst2_3) or game.sounds.contains(.gun_burst3);
        try t.expectEqual(blow, shot);
    }
}

test "gun heard: dug in he sets it down, the loads go as he lets go, his heels tear at once" {
    inline for (levels) |level| {
        var game = gunner(level);
        var log: Log = .{};
        try log.taps_until(&game, arm_sound.id("gun_up", level - 1, 0));
        try log.run(&game, light, 90);
        try t.expect(game.player.move == fight_form_pirate_gun.digs);
        try t.expectEqual(1, log.count("bring"));
        try t.expectEqual(0, log.count("ball"));
        try log.run(&game, .empty, 90);
        try t.expectEqual(1, log.count("ball_") + log.count("ballend") - 1);
        try t.expectEqual(1, log.count("skid"));
        try t.expectEqual(0, log.count("fall"));
    }
}

// the second level's loads and stage are not the first's
const never = [_]recipe.Id{
    .gun_load2_1,    .gun_stage2_1,     .gun_chain_1,    .gun_flychain_1,
    .gun_chainhit_1, .gun_chainhit_1_b, .gun_chainend_1, .gun_burst2_1,
};

test "gun heard: every sound of the set, a level only its own" {
    var all: Heard = .empty;
    const near = [2][2]i32{ .{ 24, 0 }, .{ 26, 6 } };
    const far = [2][2]i32{ .{ 60, 0 }, .{ 80, 0 } };
    // the shortest leap still reaches the second
    const row = [2][2]i32{ .{ 26, 0 }, .{ 50, 0 } };
    for (levels) |level| {
        var log: Log = .{};
        var game = gunner(level);
        test_wheel.placed(&game, .crab, 2, near);
        for (0..2) |i| game.mobs.hp[i] = 60_000;
        for (0..long) |tick| {
            // the log is for its set alone
            log.n = 0;
            try log.step(&game, if (tick % 6 < 2) light else .empty);
        }
        for (0..2) |odd| {
            game = gunner(level);
            log.n = 0;
            for (0..90) |_| try log.step(&game, heavy);
            try log.run(&game, .empty, 80);
            for ([_]combat.Move{ .light1, .light2, .light4, .heavy }) |move| {
                for ([_][2][2]i32{ near, far, row }) |spots| {
                    const one = try struck_after(level, move, spots, odd);
                    log.set.setUnion(one.set);
                }
            }
        }
        // a stage a level
        for (0..level) |stage| {
            game = gunner(level);
            log.n = 0;
            for (0..long) |_| {
                if (game.runs.gun.stage > stage) break;
                try log.step(&game, heavy);
            }
            try log.run(&game, .empty, 80);
        }
        try test_heard.only_its_own(log.set, level);
        all.setUnion(log.set);
    }
    try test_heard.all_but(all, arm, &never);
}
