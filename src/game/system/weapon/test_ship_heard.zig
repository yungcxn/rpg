//! the captain's ship as it is heard: each moment's sound on its tick, what cuts her, what is short

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const fight_form_pirate_captain = @import("../../fight/form/pirate/captain.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const ship_din = @import("Captain/ship_din.zig");
const test_captain = @import("test_captain.zig");
const test_heard = @import("test_heard.zig");

const Heard = test_heard.Heard;
const orders = fight_form_pirate_captain.Held.orders;
const arm = "ship";
const levels = [_]u2{ 1, 2, 3 };
const heavy = test_util.press(.heavy);
// ticks after which nothing of her is left to hear
const long = 260;

const Said = struct { u32, recipe.Id };

// what of her the game plays, in the order it plays it
const Log = struct {
    const most = 32;

    game: Game,
    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    held: usize = 0,
    set: Heard = .empty,

    // from the tick she is called on
    fn called(level: u2) !Log {
        var log: Log = .{ .game = test_captain.captain(level, .right) };
        for (0..long) |_| {
            try log.step(heavy);
            if (log.n > 0) return log;
        }
        return error.NeverCalled;
    }

    fn step(log: *Log, keys: input_control.Actions) !void {
        const game = &log.game;
        game.vitals.stamina = (@TypeOf(game.vitals){}).stamina;
        try test_heard.listens(game, keys, arm, &log.set);
        log.held += @intFromBool(holds(game));
        for (game.sounds.slice()) |entry| {
            for ([_]recipe.Id{ .slam, .thud, .kitty_blast }) |old| {
                try t.expect(entry.sound != old);
            }
            if (!std.mem.startsWith(u8, @tagName(entry.sound), arm ++ "_")) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    fn run(log: *Log, keys: input_control.Actions, ticks: u32) !void {
        const end = log.game.tick + ticks;
        while (log.game.tick < end) try log.step(keys);
    }

    // held for `ticks` from the call on, then let go
    fn lets_go(log: *Log, ticks: u32) !void {
        try log.run(heavy, ticks);
        try log.run(.empty, long);
    }

    // exactly these, ticks counted from the first
    fn is(log: *const Log, wanted: []const Said) !void {
        errdefer for (log.at[0..log.n], log.sounds[0..log.n]) |at, sound| {
            std.debug.print("M {d} {t}\n", .{ at - log.at[0], sound });
        };
        try t.expectEqual(wanted.len, log.n);
        for (wanted, log.at[0..log.n], log.sounds[0..log.n]) |one, at, sound| {
            try t.expectEqual(one[1], sound);
            try t.expectEqual(one[0], at - log.at[0]);
        }
    }
};

fn holds(game: *const Game) bool {
    const want = game.sounds.held[ship_din.hold_slot];
    return want.gain > 0 and want.loop == @backingInt(recipe.Id.ship_hold_hold);
}

test "ship heard: held she comes, a salvo a stage, the crew jeers at her last, she goes" {
    const firsts = [_]Said{
        .{ 40, .ship_stage1 }, .{ 50, .ship_fire1 },
    };
    const comes = [levels.len][4]Said{
        .{
            .{ 0, .ship_cloud_1 },  .{ 18, .ship_timber_1 },
            .{ 24, .ship_lids1_1 }, .{ 30, .ship_sails_1 },
        },
        .{
            .{ 0, .ship_cloud_2 },  .{ 18, .ship_timber_2 },
            .{ 24, .ship_lids1_2 }, .{ 30, .ship_sails_2 },
        },
        .{
            .{ 0, .ship_cloud_3 },  .{ 18, .ship_timber_3 },
            .{ 24, .ship_lids1_3 }, .{ 30, .ship_sails_3 },
        },
    };
    const salvos = [levels.len][]const Said{
        &.{ .{ 62, .ship_hit1_1 }, .{ 200, .ship_leave1 } },
        &.{
            .{ 62, .ship_hit1_2 }, .{ 64, .ship_lids2_2 }, .{ 84, .ship_stage2 },
            .{ 94, .ship_fire2 },  .{ 106, .ship_hit2_2 }, .{ 200, .ship_leave2 },
        },
        &.{
            .{ 62, .ship_hit1_3 },  .{ 64, .ship_lids2_3 }, .{ 84, .ship_stage2 },
            .{ 94, .ship_fire2 },   .{ 106, .ship_hit2_3 }, .{ 112, .ship_lids3 },
            .{ 134, .ship_stage3 }, .{ 144, .ship_fire3 },  .{ 156, .ship_hit3 },
            .{ 200, .ship_leave3 },
        },
    };
    for (levels, comes, salvos) |level, her, own| {
        var log: Log = try .called(level);
        try log.lets_go(199);
        var wanted: [16]Said = undefined;
        @memcpy(wanted[0..her.len], &her);
        @memcpy(wanted[her.len..][0..firsts.len], &firsts);
        @memcpy(wanted[her.len + firsts.len ..][0..own.len], own);
        try log.is(wanted[0 .. her.len + firsts.len + own.len]);
    }
}

test "ship heard: let go early the salvo that falls is her last one, she tells how far she got" {
    var one: Log = try .called(3);
    try one.lets_go(orders[0] + 1);
    try one.is(&.{
        .{ 0, .ship_cloud_3 },  .{ 18, .ship_timber_3 }, .{ 24, .ship_lids1_3 },
        .{ 30, .ship_sails_3 }, .{ 40, .ship_stage1 },   .{ 42, .ship_leave1 },
        .{ 50, .ship_fire1 },   .{ 62, .ship_hit1_1 },
    });
    var two: Log = try .called(3);
    try two.lets_go(orders[1] + 1);
    const end = two.sounds[two.n - 5 .. two.n];
    try t.expectEqualSlices(recipe.Id, &.{
        .ship_lids2_3, .ship_stage2, .ship_leave2, .ship_fire2, .ship_hit2_2,
    }, end);
}

test "ship heard: she creaks at rest before the first order and past her last salvo, till let go" {
    for (levels) |level| {
        var log: Log = try .called(level);
        try log.run(heavy, 35);
        try t.expectEqual(0, log.held);
        const rests = orders[0] - 36;
        const last_hit = orders[level - 1] + 22;
        try log.run(heavy, last_hit - 35);
        try t.expectEqual(rests, log.held);
        try log.run(heavy, long);
        try t.expect(holds(&log.game));
        // from the last ball of the salvo on without a break
        const since = log.held - rests;
        try t.expect(since > long - 60 and since < long);
        try log.run(.empty, 1);
        try t.expect(!holds(&log.game));
    }
}

test "ship heard: a dash out of it, another hat, a tap: her words and no more" {
    for ([_]bool{ true, false }) |dashes| {
        var log: Log = try .called(2);
        try log.run(heavy, 38);
        try t.expect(holds(&log.game));
        if (dashes) {
            log.game.player.set_mode(.idle);
        } else log.game.player.hats.set = .tricorn;
        try log.run(.empty, long);
        try log.is(&.{
            .{ 0, .ship_cloud_2 },  .{ 18, .ship_timber_2 }, .{ 24, .ship_lids1_2 },
            .{ 30, .ship_sails_2 }, .{ 39, .ship_leave1 },
        });
    }
    var tapped: Log = .{ .game = test_captain.captain(3, .right) };
    try tapped.run(heavy, 1);
    try tapped.run(.empty, long);
    try t.expectEqual(0, tapped.n);
    try t.expectEqual(0, tapped.held);
}

test "ship heard: over water her balls throw no earth up, her guns are heard all the same" {
    var log: Log = .{ .game = test_captain.captain(1, .right) };
    test_util.feet_at(&log.game, test_util.open_sea());
    try log.run(heavy, long);
    try log.run(.empty, long);
    try t.expect(log.set.contains(.ship_fire1) and log.set.contains(.ship_leave1));
    try t.expect(!log.set.contains(.ship_hit1_1));
}

// a salvo of the second or third stage never falls at the level that has none
const never = [_]recipe.Id{ .ship_lids2_1, .ship_hit2_1 };

test "ship heard: every sound of the set" {
    var all: Heard = .empty;
    for (levels) |level| for (0..level) |stage| {
        for ([_]u32{ 1, 30 }) |after| {
            var log: Log = try .called(level);
            try log.lets_go(orders[stage] + after);
            all.setUnion(log.set);
        }
    };
    try test_heard.all_but(all, arm, &never);
}
