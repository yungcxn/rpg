//! the anchor as it is heard: each word of its set on its tick, what hums under it, what cuts it

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../Game.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const combat = @import("../../fight/combat.zig");
const fight_form_pirate_anchor = @import("../../fight/form/pirate/anchor.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const game_overworld = @import("../../overworld.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");
const AnchorDin = @import("Anchor/Din.zig");
const test_heard = @import("test_heard.zig");
const test_wheel = @import("test_wheel.zig");

const Heard = test_heard.Heard;
const Actions = input_control.Actions;
const arm = "anchor";
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const right = test_util.press(.right);

fn sailor(level: u2) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .navy;
    game.skilltree.set_blade_level(.anchor, level);
    game.player.hats.levels.set(.navy, level);
    game.player.gain = level - 1;
    game.player.dir = .right;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

const Said = struct { at: u32, word: []const u8 };

// what the anchor plays, in the order it plays it, ticks counted from the first
const Log = struct {
    const most = 256;

    at: [most]u32 = undefined,
    sounds: [most]recipe.Id = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn run(log: *Log, game: *Game, keys: Actions, ticks: usize) !void {
        for (0..ticks) |_| {
            game.vitals.stamina = (health.Vitals{}).stamina;
            try test_heard.listens(game, keys, arm, &log.set);
            for (game.sounds.slice()) |entry| {
                // what it was lent until it had its own
                for ([_]recipe.Id{ .swing, .thud, .slam, .clank }) |old| {
                    try t.expect(entry.sound != old);
                }
                if (!std.mem.startsWith(u8, @tagName(entry.sound), arm)) continue;
                log.at[log.n] = game.tick;
                log.sounds[log.n] = entry.sound;
                log.n += 1;
            }
        }
    }

    // exactly these of `level`, ticks counted from the first
    fn is(log: *const Log, level: u2, wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {t}\n", .{ log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        for (wanted, 0..) |one, i| {
            try t.expectEqual(one.at, log.at[i] - log.at[0]);
            try t.expectEqualStrings(one.word, try word_of(log.sounds[i], level));
        }
    }

    fn times(log: *const Log, comptime word: []const u8) usize {
        var n: usize = 0;
        for (log.sounds[0..log.n]) |sound| {
            n += @intFromBool(std.mem.startsWith(u8, @tagName(sound), arm ++ "_" ++ word ++ "_"));
        }
        return n;
    }
};

// what is one sound at every level has no level in its name
fn word_of(sound: recipe.Id, level: u2) ![]const u8 {
    const name = std.mem.cutSuffix(u8, @tagName(sound), "_b") orelse @tagName(sound);
    const bare = name[arm.len + 1 ..];
    if (bare.len < 2 or bare[bare.len - 2] != '_') return bare;
    try t.expectEqual('0' + @as(u8, level), bare[bare.len - 1]);
    return bare[0 .. bare.len - 2];
}

fn held(game: *const Game, slot: usize) Held.Want {
    return game.sounds.held[slot];
}

fn winds(game: *const Game, comptime word: []const u8) bool {
    const sound = arm_sound.id(arm ++ "_" ++ word, game.player.gain, 0);
    return held(game, AnchorDin.his_slot).head == @backingInt(sound);
}

fn silent(game: *const Game) bool {
    return std.meta.eql(Held.silent, game.sounds.held);
}

// into `move`, its tick `tick`
fn until(log: *Log, game: *Game, keys: Actions, move: combat.Move, tick: u32) !void {
    for (0..400) |_| {
        const player = &game.player;
        if (player.mode == .attack and player.move == move and player.mode_ticks >= tick) return;
        try log.run(game, keys, 1);
    }
    return error.NeverCame;
}

fn chained(log: *Log, game: *Game, ticks: usize) !void {
    for (0..ticks) |tick| try log.run(game, if (tick % 6 < 2) light else .empty, 1);
}

const homewards = [_]Said{
    .{ .at = 0, .word = "fly" }, .{ .at = 18, .word = "land" }, .{ .at = 25, .word = "lie" },
};

fn later(comptime said: []const Said, comptime ticks: u32) [said.len]Said {
    var out: [said.len]Said = said[0..said.len].*;
    for (&out) |*one| one.at += ticks;
    return out;
}

test "anchor heard: three lights, each word on its tick, then home and it lies down" {
    const throws = [_]Said{
        .{ .at = 0, .word = "wind" },
        .{ .at = 24, .word = "throw" },
        .{ .at = 38, .word = "snatch" },
    };
    const hauls = [_]Said{
        .{ .at = 0, .word = "grip" },  .{ .at = 12, .word = "dig" },
        .{ .at = 18, .word = "tear" }, .{ .at = 28, .word = "stop" },
    };
    for (levels) |level| {
        var game = sailor(level);
        var log: Log = .{};
        try chained(&log, &game, 80);
        try t.expect(winds(&game, "raise"));
        try log.run(&game, .empty, 110);
        try log.is(level, &(throws ++ later(&hauls, 46) ++ [_]Said{
            .{ .at = 100, .word = "fall" },
            .{ .at = 106, .word = "bite" },
        } ++ later(&homewards, 148)));
        try t.expect(silent(&game));
    }
}

test "anchor heard: held on it winds up from the first tick, passes twice a round, comes down" {
    const wind: Said = .{ .at = 0, .word = "wind" };
    const all = [_][]const Said{
        &[_]Said{
            wind,                          .{ .at = 26, .word = "pass" },
            .{ .at = 37, .word = "pass" }, .{ .at = 54, .word = "deed1" },
        } ++ later(&homewards, 100),
        &[_]Said{
            wind,                          .{ .at = 26, .word = "pass" },
            .{ .at = 36, .word = "pass" }, .{ .at = 45, .word = "pass" },
            .{ .at = 54, .word = "pass" }, .{ .at = 74, .word = "deed2" },
        } ++ later(&homewards, 124),
        &[_]Said{
            wind,                            .{ .at = 26, .word = "pass" },
            .{ .at = 35, .word = "pass" },   .{ .at = 44, .word = "pass" },
            .{ .at = 53, .word = "pass" },   .{ .at = 61, .word = "pass" },
            .{ .at = 69, .word = "pass" },   .{ .at = 88, .word = "deed3" },
            .{ .at = 95, .word = "wave1" },  .{ .at = 101, .word = "wave2" },
            .{ .at = 107, .word = "wave3" }, .{ .at = 113, .word = "wave4" },
        } ++ later(&homewards, 138),
    };
    for (levels, all) |level, wanted| {
        var game = sailor(level);
        var log: Log = .{};
        for (0..50) |_| {
            try log.run(&game, light, 1);
            try t.expect(winds(&game, "reel"));
        }
        try log.run(&game, light, 50);
        try t.expect(silent(&game));
        try log.run(&game, .empty, 100);
        try log.is(level, wanted);

        // let go it was a throw: the wind up is cut on that tick
        game = sailor(level);
        try log.run(&game, light, 6);
        try t.expect(winds(&game, "reel"));
        try log.run(&game, .empty, 1);
        try t.expect(silent(&game));
    }
}

test "anchor heard: under the grass a bell a stage and its hum, the earth as fast as it goes" {
    for (levels) |level| {
        const opens = [_]u32{ 0, 48, 92 };
        for (opens[0..level], 1..) |from, stage| {
            var game = sailor(level);
            var log: Log = .{};
            try until(&log, &game, heavy, fight_form_pirate_anchor.drives, 19);
            try log.run(&game, heavy.unionWith(right), 25);
            const runs = held(&game, AnchorDin.run_slot);
            try t.expectEqual(@backingInt(recipe.Id.anchor_run_hold), runs.loop);
            try t.expect(runs.gain > arm_sound.set_gain / 2);
            try log.run(&game, heavy, from + 30 -| 25);

            const hums = held(&game, AnchorDin.his_slot);
            const bell = switch (stage) {
                1 => arm_sound.id("anchor_stage1", level - 1, 0),
                2 => arm_sound.id("anchor_stage2", level - 1, 0),
                else => recipe.Id.anchor_stage3,
            };
            const loop: recipe.Id = switch (stage) {
                1 => .anchor_stage1_hold,
                2 => .anchor_stage2_hold,
                else => .anchor_stage3_hold,
            };
            try t.expectEqual(@backingInt(bell), hums.head);
            try t.expectEqual(@backingInt(loop), hums.loop);
            // it stands: the earth is still, the hum only tightens
            try log.run(&game, heavy, 8);
            if (stage > 1) try t.expectEqual(0, held(&game, AnchorDin.run_slot).gain);
            const tighter = held(&game, AnchorDin.his_slot);
            try t.expect(tighter.pitch > hums.pitch);
            try t.expectEqual(stage == 3, tighter.gain > hums.gain);

            // let go: cut on that tick, then the spring of its stage
            log.n = 0;
            try log.run(&game, .empty, 1);
            try t.expect(silent(&game));
            try log.run(&game, .empty, 100);
            const burst: Said = .{ .at = 8, .word = switch (stage) {
                1 => "burst1",
                2 => "burst2",
                else => "burst3",
            } };
            const wreck: []const Said = if (stage == 3) &.{.{ .at = 58, .word = "down" }} else &.{};
            const go: Said = .{ .at = 0, .word = "go" };
            var wanted: [6]Said = undefined;
            wanted[0..5].* = [_]Said{ go, burst } ++ later(&homewards, 24);
            @memcpy(wanted[5..][0..wreck.len], wreck);
            try log.is(level, wanted[0 .. 5 + wreck.len]);
        }
        // only tapped the bell is not heard out
        var tapped = sailor(level);
        var log: Log = .{};
        try log.run(&tapped, heavy, 1);
        try log.run(&tapped, .empty, 90);
        try log.is(level, &([_]Said{
            .{ .at = 0, .word = "lift" }, .{ .at = 16, .word = "sink" },
            .{ .at = 20, .word = "go" },  .{ .at = 28, .word = "burst1" },
        } ++ later(&homewards, 44)));
    }
}

test "anchor heard: the chain at its end creaks, then it wants on, again and again" {
    for (levels) |level| {
        var game = sailor(level);
        var log: Log = .{};
        try until(&log, &game, heavy, fight_form_pirate_anchor.drives, 19);
        log.n = 0;
        try log.run(&game, heavy.unionWith(right), 60);
        try t.expectEqual(1, log.times("taut"));
        try log.run(&game, heavy, 60);
        try t.expect(log.times("jerk") >= 2);
        try t.expectEqual(1, log.times("taut"));
    }
}

test "anchor heard: a throw through three is one hit, the ground has the third light's blow" {
    for (levels) |level| {
        var game = sailor(level);
        var log: Log = .{};
        test_wheel.placed(&game, .crab, 3, .{ .{ 40, 0 }, .{ 46, 8 }, .{ 50, -8 } });
        try chained(&log, &game, 44);
        try t.expectEqual(1, log.times("hit"));

        // a big one has it instead, a while after its guard falls open
        game = sailor(level);
        try until(&log, &game, light, .light1, 1);
        try chained(&log, &game, 50);
        for (0..200) |tick| {
            if (game.player.move == .light3) break;
            try log.run(&game, if (tick % 6 < 2) light else .empty, 1);
        }
        test_wheel.placed(&game, test_util.big, 1, .{.{ 34, 0 }});
        game.mobs.poise[0] = 1;
        try until(&log, &game, .empty, .light3, fight_form_pirate_anchor.Over.falls + 1);
        log.n = 0;
        try log.run(&game, .empty, 30);
        try log.is(level, &.{
            .{ .at = 0, .word = "hit_great" }, .{ .at = 18, .word = "open" },
        });
    }
}

test "anchor heard: a small one it felled falls open as it breaks" {
    var game = sailor(1);
    var log: Log = .{};
    test_wheel.placed(&game, .crab, 1, .{.{ 23, 0 }});
    game.mobs.shield[0].heat();
    try log.run(&game, heavy, 1);
    try log.run(&game, .empty, 90);
    try t.expect(!game.mobs.alive(0));
    try t.expectEqual(1, log.times("open"));
    try t.expectEqual(0, log.times("hit"));
}

test "anchor heard: under a big one it knocks once" {
    for (levels) |level| {
        var game = sailor(level);
        var log: Log = .{};
        test_wheel.placed(&game, test_util.big, 1, .{.{ 64, 0 }});
        try until(&log, &game, heavy, fight_form_pirate_anchor.drives, 19);
        try log.run(&game, heavy.unionWith(right), 60);
        try t.expectEqual(1, log.times("tap"));
        try t.expectEqual(0, held(&game, AnchorDin.run_slot).gain);
    }
}

test "anchor heard: slowed he says each word once all the same" {
    var game = sailor(2);
    var log: Log = .{};
    for (0..2) |_| game.statuses.add(.player, .slow, 9000, 2);
    try log.run(&game, light, 2);
    try log.run(&game, .empty, 80);
    for ([_][]const u8{ "wind", "throw", "snatch" }, 0..) |word, i| {
        try t.expectEqualStrings(word, try word_of(log.sounds[i], 2));
    }
    try t.expect(log.at[2] - log.at[0] > 38);
    try t.expectEqual(1, log.times("throw"));
    try t.expectEqual(1, log.times("snatch"));
}

test "anchor heard: a dash cuts the wind up, a blow off the hold jerks the chain, then it springs" {
    var game = sailor(2);
    var log: Log = .{};
    try chained(&log, &game, 82);
    try t.expect(winds(&game, "raise"));
    try log.run(&game, test_util.press(.roll), 2);
    try t.expectEqual(.roll, game.player.mode);
    try t.expect(silent(&game));

    game = sailor(2);
    try until(&log, &game, heavy, fight_form_pirate_anchor.drives, 19);
    try log.run(&game, heavy, 5);
    log.n = 0;
    _ = hurt.by_mob(game.make_scene(), 5, game.player.feet_middle(), .claw);
    try log.run(&game, heavy, 1);
    try t.expect(silent(&game));
    try log.run(&game, .empty, 30);
    try log.is(2, &.{
        .{ .at = 0, .word = "jerk" }, .{ .at = 16, .word = "go" }, .{ .at = 24, .word = "burst1" },
    });
}

test "anchor heard: a menu, another hat, the change back: nothing hums on" {
    for (0..3) |way| {
        var game = sailor(3);
        var log: Log = .{};
        try until(&log, &game, heavy, fight_form_pirate_anchor.drives, 19);
        try log.run(&game, heavy, 20);
        try t.expect(!silent(&game));
        switch (way) {
            0 => {},
            1 => game.player.hats.set = .tricorn,
            else => {
                game.player.form = .human;
                game.player.set_mode(.idle);
            },
        }
        game.step(if (way == 0) heavy.unionWith(test_util.press(.menu)) else .empty);
        try t.expect(silent(&game));
    }
}

test "anchor heard: a link now and then as it comes along, none against a wall or as he stands" {
    for (levels) |level| for ([_]Actions{ .empty, test_util.press(.run) }) |pace| {
        var game = sailor(level);
        var log: Log = .{};
        try log.run(&game, right.unionWith(pace), 100);
        if (level == 1) {
            // over his shoulder: once, as it hangs there
            try t.expectEqual(1, log.times("hung"));
            try t.expectEqual(1, log.n);
        } else {
            try t.expect(log.times("tow") >= 2 and log.times("tow") <= 6);
            try t.expectEqual(log.n, log.times("tow"));
        }
        log.n = 0;
        try log.run(&game, .empty, 200);
        try log.is(level, &.{.{ .at = 0, .word = if (level == 1) "lie" else "hung" }});

        const px = fixed.px(game.player.feet_middle());
        const tile: usize = layout.tile_px;
        for (0..9) |row| for (2..4) |ahead| {
            const y = px[1] + @as(i32, @intCast(row * tile)) - 4 * layout.tile_px;
            const x = px[0] + @as(i32, @intCast(ahead * tile));
            game.solid.set(game_overworld.tile_index(.{ x, y }));
        };
        try log.run(&game, right.unionWith(pace), 100);
        log.n = 0;
        try log.run(&game, right.unionWith(pace), 100);
        try t.expectEqual(0, log.n);
    };
}

// a level's own fights: the chain and the whirl, each stage below, small ones and big ones, a walk
fn plays_level(level: u2, log: *Log) !void {
    for ([_]?Kind{ null, .crab, test_util.big }) |kind| {
        for ([_]usize{ 0, 100, 1, 60, 110, 150 }, 0..) |ticks, i| {
            log.n = 0;
            var game = sailor(level);
            const ahead: i32 = if (i < 2) 40 else 64;
            if (kind) |one| {
                test_wheel.placed(&game, one, 2, .{ .{ ahead, 0 }, .{ ahead + 8, 8 } });
            }
            if (ticks == 0) try chained(log, &game, 170);
            const key = if (i < 2) light else heavy;
            for (0..ticks) |tick| {
                const drives = i > 1 and tick > 30 and tick < 90;
                try log.run(&game, if (drives) key.unionWith(right) else key, 1);
            }
            try log.run(&game, .empty, 130);
        }
    }
    log.n = 0;
    var walks = sailor(level);
    try log.run(&walks, right, 60);
    try log.run(&walks, .empty, 60);
    // even the first level's is dragged through a dash
    for (0..2) |_| {
        try log.run(&walks, test_util.press(.roll), 1);
        try log.run(&walks, .empty, 60);
    }
}

// the first level goes no deeper than the first stage
const never = [_]recipe.Id{ .anchor_stage2_1, .anchor_burst2_1 };

test "anchor heard: every sound of the set, a level only its own" {
    var all: Heard = .empty;
    for (levels) |level| {
        var log: Log = .{};
        try plays_level(level, &log);
        all.setUnion(log.set);
        // these are one sound at every level, their number is their kind
        for ([_]recipe.Id{
            .anchor_deed1, .anchor_deed2, .anchor_deed3, .anchor_burst3, .anchor_stage3,
            .anchor_wave1, .anchor_wave2, .anchor_wave3, .anchor_wave4,
        }) |one| log.set.remove(one);
        try test_heard.only_its_own(log.set, level);
    }
    try test_heard.all_but(all, arm, &never);
}
