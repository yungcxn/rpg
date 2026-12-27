//! the cutlass, pistol and coin as they are heard: each moment's word on its tick, by level

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const flip = @import("../../art/form/pirate/pistol/flip.zig");
const input_control = @import("../../input/control.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");
const test_cutlass = @import("test_cutlass.zig");
const test_heard = @import("test_heard.zig");
const Word = @import("Cutlass/Din.zig").Word;

const arm = "cutlass";
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const whole_hp = 10_000;
const levels = [_]u2{ 1, 2, 3 };

const Said = struct { u32, Word };

const Log = struct {
    const most = 256;

    at: [most]u32 = undefined,
    words: [most]Word = undefined,
    n: usize = 0,
    set: test_heard.Heard = .empty,

    fn step(log: *Log, game: *Game, keys: input_control.Actions) !void {
        game.vitals.stamina = (@TypeOf(game.vitals){}).stamina;
        try test_heard.listens(game, keys, arm, &log.set);
        for (game.sounds.slice()) |entry| {
            for ([_]recipe.Id{ .swing, .clank, .slam, .thud, .clink, .kitty_blast }) |old| {
                try t.expect(entry.sound != old);
            }
            log.words[log.n] = word_of(entry.sound) orelse continue;
            log.at[log.n] = game.tick;
            log.n += 1;
        }
    }

    // the foes stand still where they are put
    fn run(log: *Log, game: *Game, keys: input_control.Actions, ticks: usize) !void {
        for (0..ticks) |_| {
            for (0..game.mobs.n) |i| if (game.mobs.alive(i)) test_util.still(game, i);
            try log.step(game, keys);
        }
    }

    // exactly these, ticks counted from the first
    fn is(log: *const Log, wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M .{{ {d}, .{t} }},\n", .{ log.at[i] - log.at[0], log.words[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        for (wanted, 0..) |one, i| {
            try t.expectEqual(one[1], log.words[i]);
            try t.expectEqual(one[0], log.at[i] - log.at[0]);
        }
    }

    fn count(log: *const Log, word: Word) usize {
        return std.mem.countScalar(Word, log.words[0..log.n], word);
    }
};

fn word_of(sound: recipe.Id) ?Word {
    const name = @tagName(sound);
    if (!std.mem.startsWith(u8, name, arm ++ "_")) return null;
    const own = std.mem.trimEnd(u8, name[arm.len + 1 ..], "_b");
    // what only the third level has names no level
    return std.meta.stringToEnum(Word, own) orelse
        std.meta.stringToEnum(Word, own[0 .. own.len - 2]);
}

// foes of `kind` so many px ahead of him, the whole x on each, `hp` left
fn marked(level: u2, kind: entity_mob.Kind, comptime n: usize, off: [n][2]f32, hp: u16) Game {
    var game = test_cutlass.duelist(level, .right);
    test_cutlass.stands(&game, kind, n, off);
    test_cutlass.marks_all(&game);
    for (0..n) |i| {
        game.mobs.hp[i] = hp;
        if (hp < whole_hp) game.mobs.shield[i].heat();
    }
    return game;
}

fn volley(game: *Game, side: flip.Side) !Log {
    test_cutlass.sets_side(game, side);
    var log: Log = .{};
    try log.run(game, heavy, 1);
    try log.run(game, .empty, 220);
    return log;
}

const coin = [_]Said{ .{ 0, .ready }, .{ 10, .in }, .{ 16, .up } };
const tail = coin ++ [_]Said{.{ 38, .tail }};
const head = coin ++ [_]Said{.{ 38, .head }};

test "cutlass heard: a light aims, cuts, hits, its mark rings after it, the held third is great" {
    const near = [3][2]f32{ .{ 30, 0 }, .{ 40, 4 }, .{ 50, -4 } };
    inline for (levels) |level| for ([_]bool{ true, false }) |held| {
        var game = test_cutlass.duelist(level, .right);
        test_cutlass.stands(&game, .crab, 3, near);
        for (0..3) |i| game.mobs.hp[i] = whole_hp;
        var log: Log = .{};
        for (0..100) |tick| {
            if (log.count(.hit) == 3) break;
            try log.run(&game, if (held or tick % 6 < 2) light else .empty, 1);
        }
        // three foes, a hit a cut, a ring a cut
        try log.is(if (held) &.{
            .{ 0, .press }, .{ 12, .cut }, .{ 16, .hit },   .{ 28, .part1 },
            .{ 30, .cut },  .{ 34, .hit }, .{ 46, .part2 }, .{ 56, .cutfull_great },
            .{ 60, .hit },
        } else &.{
            .{ 0, .press }, .{ 12, .cut }, .{ 16, .hit },   .{ 21, .press }, .{ 28, .part1 },
            .{ 33, .cut },  .{ 37, .hit }, .{ 42, .press }, .{ 49, .part2 }, .{ 60, .cutfull },
            .{ 64, .hit },
        });
    };
}

test "cutlass heard: one behind him, the blade's blow and the pistol's shot are two" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = test_cutlass.duelist(level, .right);
        var log: Log = .{};
        try log.run(&game, .empty, 20);
        test_cutlass.stands(&game, .crab, 1, .{.{ -30, 0 }});
        game.mobs.hp[0] = whole_hp;
        var keys = light;
        keys.insert(.left);
        try log.run(&game, keys, 2);
        try log.run(&game, .empty, 60);
        try log.is(&.{
            .{ 0, .press }, .{ 16, .hit }, .{ 28, .part1 }, .{ 34, .shot }, .{ 48, .part2 },
        });
    }
}

test "cutlass heard: tails, a dry shot each, by level they break in the air, at once, or sink" {
    const two = [2][2]f32{ .{ 40, 0 }, .{ 50, 6 } };
    const shots = tail ++ [_]Said{ .{ 48, .shot }, .{ 50, .opens } };
    for (levels) |level| {
        var game = marked(level, .crab, 2, two, 5);
        const log = try volley(&game, .bones);
        try log.is(switch (level) {
            1 => &(shots ++ [_]Said{
                .{ 56, .shot }, .{ 58, .opens },  .{ 70, .breaks },
                .{ 74, .out },  .{ 78, .breaks },
            }),
            2 => &(shots ++ [_]Said{
                .{ 56, .breaks }, .{ 56, .shot }, .{ 58, .opens }, .{ 64, .breaks }, .{ 74, .out },
            }),
            else => &(shots ++ [_]Said{
                .{ 56, .breaks }, .{ 56, .shot }, .{ 58, .opens },
                .{ 66, .grave },  .{ 74, .out },  .{ 82, .throws },
            }),
        });
    }
}

test "cutlass heard: heads, the last ball is the great one, who lives through it kneels and burns" {
    const each = [_]Said{
        .{ 52, .turns },   .{ 52, .shotfull }, .{ 54, .hitfull }, .{ 58, .shotfull },
        .{ 60, .hitfull }, .{ 64, .shotfull }, .{ 66, .hitfull }, .{ 70, .shotfull },
    };
    for (levels) |level| {
        var lives = marked(level, .banger, 1, .{.{ 40, 0 }}, whole_hp);
        try (try volley(&lives, .skull)).is(&(head ++ each ++ [_]Said{
            .{ 72, .hitfull }, .{ 72, .kept },        .{ 78, .knee },
            .{ 82, .caught },  .{ 86, .burns_great }, .{ 98, .rises },
        }));
        var falls = marked(level, .crab, 2, .{ .{ 40, 0 }, .{ 50, 6 } }, 5);
        const log = try volley(&falls, .skull);
        try t.expectEqual(1, log.count(.opens));
        try t.expectEqual(1, log.count(.opens_great));
        try t.expectEqual(0, log.count(.burns_great) + log.count(.kept));
    }
}

test "cutlass heard: the whirl, he draws before each shot and throws the empty ones away" {
    for (levels) |level| for ([_]flip.Side{ .bones, .skull }) |side| {
        var game = marked(level, .crab, 2, .{ .{ 40, 0 }, .{ -50, 6 } }, whole_hp);
        const log = try volley(&game, side);
        const wild = side == .skull;
        // from the second level on one goes off out of each hand: one bang
        const alone: usize = if (wild) 6 else 2;
        const pairs: usize = if (wild) 3 else 1;
        const shots = if (level == 1) alone else pairs;
        try t.expectEqual(1, log.count(.whirl));
        try t.expectEqual(shots, log.count(.draw));
        try t.expectEqual(shots, log.count(if (wild) .shotfull else .shot));
        try t.expectEqual(if (wild) shots else 0, log.count(.thrown));
        try t.expectEqual(@intFromBool(wild), log.count(.burns_great));
        try t.expectEqual(@intFromBool(!wild), log.count(.out));
        try t.expectEqual(@intFromBool(wild), log.count(.caught));
    };
}

test "cutlass heard: twelve shot, every shot is heard, what rings after them once in a while" {
    var off: [12][2]f32 = undefined;
    for (&off, 0..) |*at, i| {
        const far = 20 + 6 * @as(f32, @floatFromInt(i));
        at.* = .{ if (i % 2 == 0) -far else far, 0 };
    }
    for (levels) |level| for ([_]flip.Side{ .bones, .skull }) |side| {
        var game = marked(level, .crab, 12, off, whole_hp);
        const log = try volley(&game, side);
        const balls: usize = if (side == .skull) 24 else 12;
        const hands: usize = if (level == 1) 1 else 2;
        const shot: Word = if (side == .skull) .shotfull else .shot;
        // a wild volley of three rounds from the second level on
        const wild_pairs = side == .skull and level > 1;
        try t.expectEqual(if (wild_pairs) 18 else balls / hands, log.count(shot));
        try t.expectEqual(@intFromBool(side == .skull), log.count(.burns_great));
        try t.expect(log.count(.kept) <= 6);
        for (0..log.n) |i| for (i + 1..log.n) |later| {
            const word = log.words[i];
            // the last who lives always rings
            if (word == shot or word == .kept or word != log.words[later]) continue;
            try t.expect(log.at[later] - log.at[i] >= 6);
        };
    };
}

test "cutlass heard: nobody marked, an honest shot and a mark, two on heads" {
    for (levels) |level| {
        for ([_]flip.Side{ .bones, .skull }) |side| {
            var game = test_cutlass.duelist(level, .right);
            test_cutlass.stands(&game, .banger, 1, .{.{ 40, 0 }});
            game.mobs.hp[0] = whole_hp;
            const log = try volley(&game, side);
            try log.is(switch (side) {
                .bones => &(tail ++ [_]Said{
                    .{ 48, .shot }, .{ 50, .hit }, .{ 60, .part1 }, .{ 66, .out },
                }),
                .skull => &(head ++ [_]Said{
                    .{ 48, .shotfull }, .{ 50, .hit },   .{ 56, .shotfull }, .{ 58, .hit },
                    .{ 60, .part1 },    .{ 68, .part2 }, .{ 74, .out },
                }),
            });
        }
    }
}

test "cutlass heard: struck in the throw the coin is lost, he pulls the blade; plates fly off" {
    for (levels) |level| {
        var game = test_cutlass.duelist(level, .right);
        test_cutlass.sets_side(&game, .skull);
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 24);
        game.hurt_player(4, game.player.pos + fixed.from_px(.{ 20, 0 }));
        try log.run(&game, .empty, 80);
        try log.is(&(coin ++ [_]Said{ .{ 25, .lost }, .{ 25, .struck }, .{ 44, .out } }));

        var armoured = marked(level, .banger, 1, .{.{ 40, 0 }}, whole_hp);
        try (try volley(&armoured, .bones)).is(&(tail ++ [_]Said{
            .{ 48, .shot }, .{ 50, .plates }, .{ 50, .opens }, .{ 66, .out },
        }));
    }
}

test "cutlass heard: what waits is not heard after a reset" {
    var game = marked(3, .crab, 1, .{.{ 40, 0 }}, whole_hp);
    test_cutlass.sets_side(&game, .skull);
    var log: Log = .{};
    try log.run(&game, heavy, 1);
    while (log.count(.kept) == 0) try log.run(&game, .empty, 1);
    try t.expect(game.runs.cutlass.din.any_waits());
    game.hurt_player(5000, game.player.pos);
    try t.expect(!game.runs.cutlass.din.any_waits());
    try log.run(&game, .empty, 40);
    try t.expectEqual(0, log.count(.knee) + log.count(.burns_great) + log.count(.rises));
}

test "cutlass heard: every sound of the set, a level only its own" {
    var all: test_heard.Heard = .empty;
    for (levels) |level| {
        var set: test_heard.Heard = .empty;
        for ([_]bool{ true, false }) |held| {
            var game = test_cutlass.duelist(level, .right);
            test_cutlass.stands(&game, .crab, 1, .{.{ 40, 0 }});
            game.mobs.hp[0] = 60_000;
            var log: Log = .{};
            for (0..160) |tick| {
                // the second marked anew: two first parts within a second
                if (tick == 34) game.statuses.drop(.mob(0), .x_mark);
                try log.run(&game, if (held or tick % 6 < 2) light else .empty, 1);
            }
            set.setUnion(log.set);
        }
        for ([_]flip.Side{ .bones, .skull }) |side| {
            for ([_]f32{ 50, -50 }) |far| for ([_]u16{ 5, whole_hp }) |hp| {
                var game = marked(level, .crab, 6, .{
                    .{ 40, 0 }, .{ far, 6 }, .{ 60, 0 }, .{ far, -6 }, .{ 70, 0 }, .{ far, 0 },
                }, hp);
                set.setUnion((try volley(&game, side)).set);
            };
            var big = marked(level, .banger, 1, .{.{ 40, 0 }}, whole_hp);
            set.setUnion((try volley(&big, side)).set);
        }
        var game = test_cutlass.duelist(level, .right);
        var log: Log = .{};
        try log.run(&game, heavy, 1);
        try log.run(&game, .empty, 24);
        game.hurt_player(4, game.player.pos + fixed.from_px(.{ 20, 0 }));
        try log.run(&game, .empty, 2);
        set.setUnion(log.set);
        try test_heard.only_its_own(set, level);
        all.setUnion(set);
    }
    try test_heard.all_but(all, arm, &.{});
}
