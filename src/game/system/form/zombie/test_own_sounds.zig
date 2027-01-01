//! the zombie as he is heard: each sound on its tick, his level's own, the human's never

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const health = @import("../../../player/health.zig");
const hp = @import("../../../fight/hp.zig");
const hurt = @import("../../fight/hurt.zig");
const entity_mob = @import("../../../entity/mob.zig");
const input_control = @import("../../../input/control.zig");
const test_util = @import("../../test_util.zig");
const test_heard = @import("../../weapon/test_heard.zig");
const arm_sound = @import("../../weapon/arm_sound.zig");
const fight_form_zombie = @import("../../../fight/form/zombie.zig");

const Heard = test_heard.Heard;
const prefix = "zombie";

const Log = struct {
    const most = 512;

    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: input_control.Actions) !void {
        game.vitals.stamina = (health.Vitals{}).stamina;
        game.vitals.form_time = health.form_max;
        try test_heard.listens(game, keys, prefix, &log.set);
        for (game.sounds.slice()) |entry| {
            for ([_]recipe.Id{ .thud, .roll, .hurt }) |human| try t.expect(entry.sound != human);
            if (!std.mem.startsWith(u8, @tagName(entry.sound), prefix ++ "_")) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    // when the sounds of that label were heard
    fn times(log: *const Log, label: []const u8, out: *[most]u32) []const u32 {
        var n: usize = 0;
        for (log.sounds[0..log.n], log.at[0..log.n]) |sound, at| {
            const rest = @tagName(sound)[prefix.len + 1 ..];
            if (!std.mem.startsWith(u8, rest, label) or !std.ascii.isDigit(rest[label.len + 1]))
                continue;
            out[n] = at;
            n += 1;
        }
        return out[0..n];
    }

    fn count(log: *const Log, label: []const u8) usize {
        var out: [most]u32 = undefined;
        return log.times(label, &out).len;
    }
};

// him in an open field, foes of `kinds` standing `dx` px to his right and on
fn alone_with(level: u2, kinds: []const entity_mob.Kind, dx: i32) Game {
    var game = Game.init_plain();
    const spot = fixed.px(game.player.feet_middle());
    var homes: [4][2]i32 = undefined;
    for (homes[0..kinds.len], 0..) |*home, i| {
        home.* = .{ spot[0] + dx + 20 * @as(i32, @intCast(i)), spot[1] };
    }
    test_util.arena(&game, homes[0..kinds.len], kinds);
    game.player.form = .zombie;
    game.skilltree.put_track(.thorn, level);
    game.player.zombie.body = level;
    game.player.dir = .right;
    for (kinds, 0..) |_, i| {
        const off = fixed.from_px(.{ dx + 20 * @as(i32, @intCast(i)), 0 });
        game.mobs.pos[i] += game.player.feet_middle() + off - game.mobs.feet(i);
        test_util.still(&game, i);
    }
    return game;
}

test "he limps: the good foot, then the other dragged after it, once a stride; he runs on both" {
    for ([_]u2{ 1, 3 }) |level| {
        var game = alone_with(level, &.{}, 0);
        var log: Log = .{};
        for (0..4 * 24) |_| try log.step(&game, .initOne(.right));
        var feet: [Log.most]u32 = undefined;
        var drags: [Log.most]u32 = undefined;
        const steps = log.times("foot", &feet);
        const pulls = log.times("drag", &drags);
        try t.expectEqual(4, steps.len);
        try t.expectEqual(4, pulls.len);
        for (steps, pulls) |step, pull| try t.expectEqual(step + 4, pull);
        try t.expectEqual(0, log.count("run"));

        var fast: Log = .{};
        for (0..30) |_| try fast.step(&game, .initMany(&.{ .right, .run }));
        fast.n = 0;
        for (0..4 * 18) |_| try fast.step(&game, .initMany(&.{ .right, .run }));
        try t.expectEqual(8, fast.count("run"));
        try t.expectEqual(0, fast.count("drag"));
        for (0..40) |_| try fast.step(&game, .empty);
        fast.n = 0;
        for (0..120) |_| try fast.step(&game, .empty);
        try t.expectEqual(0, fast.count("run") + fast.count("foot"));
    }
}

test "his chains are heard once a stride and once a lurch, where he drags any" {
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]bool{ false, true }) |has_irons| {
        var game = alone_with(level, &.{}, 0);
        if (has_irons) game.player.zombie.held.set = .irons;
        const each: usize = if (level > 1 and !has_irons) 1 else 0;
        var log: Log = .{};
        for (0..4 * 24) |_| try log.step(&game, .initOne(.right));
        try t.expectEqual(4 * each, log.count("chain"));
        log = .{};
        for (0..30) |_| try log.step(&game, .initMany(&.{ .right, .run }));
        log.n = 0;
        for (0..4 * 18) |_| try log.step(&game, .initMany(&.{ .right, .run }));
        try t.expectEqual(4 * each, log.count("chain"));
        for (0..60) |_| try log.step(&game, .empty);
        log = .{};
        try log.step(&game, .initMany(&.{ .right, .roll }));
        while (game.player.mode == .roll) try log.step(&game, .empty);
        try t.expectEqual(each, log.count("lurch_chain"));
        try test_heard.only_its_own(log.set, @intCast(level));
    };
}

test "the lurch: he leans, goes over, is caught twice, meets who is there, lands, gets up" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = alone_with(level, &.{.crab}, 34);
        var log: Log = .{};
        try log.step(&game, .initMany(&.{ .right, .roll }));
        const from = game.tick;
        while (game.player.mode == .roll) try log.step(&game, .empty);
        var out: [Log.most]u32 = undefined;
        try t.expectEqualSlices(u32, &.{from}, log.times("lean", &out));
        for ([_][]const u8{ "fall", "slam_great", "rise", "meet" }) |label| {
            try t.expectEqual(1, log.count(label));
        }
        try t.expectEqual(2, log.count("catch"));
        const fell = log.times("fall", &out)[0];
        const landed = log.times("slam_great", &out)[0];
        const rose = log.times("rise", &out)[0];
        try t.expect(from < fell and fell < landed and landed < rose);
        try test_heard.only_its_own(log.set, @intCast(level));
    }
}

test "a blow is heard once, the one that leaves his last heart as another" {
    var game = alone_with(2, &.{}, 0);
    const words = [_][]const u8{ "blow", "last_great" };
    for ([_]u16{ 5 * hp.heart, 2 * hp.heart }, words) |left, label| {
        game.sounds = .empty;
        game.vitals.health = left;
        const scene = game.make_scene();
        hurt.take(scene, hp.heart, scene.player.feet_middle() + fixed.from_px(.{ 9, 0 }));
        try t.expectEqual(1, game.sounds.count());
        try t.expectEqual(arm_sound.set_gain, game.sounds.slice()[0].gain);
        const name = @tagName(game.sounds.slice()[0].sound);
        try t.expect(std.mem.startsWith(u8, name[prefix.len + 1 ..], label));
        try t.expect(std.mem.findScalar(u8, name, '2') != null);
    }
}

test "asked for more than he has the hole whistles, then not again for 15 seconds" {
    var game = alone_with(3, &.{}, 0);
    var heard: [3]u32 = undefined;
    var n: usize = 0;
    const every = game.player.shape().kit.gasps.?.every;
    for (0..2 * @as(u32, every) + 120) |i| {
        game.vitals.stamina = 0;
        game.vitals.form_time = health.form_max;
        game.step(if (i % 20 == 0) test_util.press(.attack) else .empty);
        try t.expect(!game.sounds.contains(.tired));
        for (game.sounds.slice()) |entry| {
            if (!std.mem.startsWith(u8, @tagName(entry.sound), "zombie_tired_3")) continue;
            heard[n] = game.tick;
            n += 1;
        }
    }
    try t.expectEqual(3, n);
    for (heard[1..], heard[0..2]) |now, before| try t.expect(now - before >= every);
}

test "a crow calls, dives, pecks as often as its level says, tears off a piece and drops it" {
    for (fight_form_zombie.crows.pecks, 1..) |pecks, level| {
        var game = alone_with(@intCast(level), &.{.ogre}, 60);
        game.mobs.state[0] = .chase;
        var log: Log = .{};
        var wings: [Log.most]u32 = undefined;
        for (0..900) |_| {
            game.tick += 1;
            game.sounds = .empty;
            game.crows.step(game.make_scene());
            for (game.sounds.slice()) |entry| {
                log.at[log.n] = game.tick;
                log.sounds[log.n] = entry.sound;
                log.n += 1;
            }
            if (log.count("drop") > 0) break;
        }
        var out: [Log.most]u32 = undefined;
        const called = log.times("call", &out)[0];
        const dived = log.times("stoop", &out)[0];
        const tore = log.times("tear", &out)[0];
        const first = log.times("peck", &out);
        try t.expect(called < dived and dived < first[0] and first[0] <= tore);
        var before: usize = 0;
        for (first) |at| before += @intFromBool(at <= tore);
        try t.expectEqual(pecks, before);
        const heard = log.times("wing", &wings);
        if (heard.len > 1) for (heard[1..], heard[0 .. heard.len - 1]) |now, last| {
            try t.expect(now - last >= 2 * 45);
        };
    }
}
