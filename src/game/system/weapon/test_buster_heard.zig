//! the buster as it is heard: each moment's sound on its tick, what hums and what cuts it

const std = @import("std");
const t = std.testing;
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const fight_form_cyborg_buster = @import("../../fight/form/cyborg/buster.zig");
const input_control = @import("../../input/control.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");
const arm_sound = @import("arm_sound.zig");
const test_buster = @import("test_buster.zig");
const test_heard = @import("test_heard.zig");
const test_wheel = @import("test_wheel.zig");

const armed = test_buster.armed;
const wait = test_buster.wait;
const Beat = fight_form_cyborg_buster.Beat;
const Heard = test_heard.Heard;
const arm = "cyborg_buster";
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

// what the game plays, in the order it plays it, beside what hums
const Log = struct {
    at: [64]u32 = undefined,
    sounds: [64]recipe.Id = undefined,
    n: usize = 0,
    set: Heard = .empty,

    fn step(log: *Log, game: *Game, keys: input_control.Actions) !void {
        try test_heard.listens(game, keys, arm, &log.set);
        for (game.sounds.slice()) |entry| {
            const name = @tagName(entry.sound);
            for ([_][]const u8{ "cannon", "charge", "punch" }) |old| {
                try t.expect(!std.mem.startsWith(u8, name, "cyborg_") or
                    !std.mem.startsWith(u8, name["cyborg_".len..], old));
            }
            if (!std.mem.startsWith(u8, name, arm)) continue;
            log.at[log.n] = game.tick;
            log.sounds[log.n] = entry.sound;
            log.n += 1;
        }
    }

    fn run(log: *Log, game: *Game, keys: input_control.Actions, ticks: usize) !void {
        for (0..ticks) |_| try log.step(game, keys);
    }

    // the heavy: `rings` presses as the claws touch, `off` ticks beside it
    fn beats(log: *Log, game: *Game, rings: u2, off: i32) !void {
        try log.step(game, heavy);
        try log.step(game, .empty);
        for (0..rings) |at| {
            const k: u2 = @intCast(at);
            const wanted = @as(i32, Beat.touches(k)) + off;
            while (game.player.move != Beat.jaws[k] or game.player.mode_ticks != wanted) {
                if (game.player.mode != .attack) return error.OutOfTheBeat;
                try log.step(game, .empty);
            }
            try log.step(game, heavy);
            try log.step(game, .empty);
        }
    }

    const Said = struct { u32, recipe.Id };

    // exactly these, ticks counted from the first
    fn is(log: *const Log, wanted: []const Said) !void {
        errdefer for (0..log.n) |i| {
            std.debug.print("M {d} {t}\n", .{ log.at[i] - log.at[0], log.sounds[i] });
        };
        try t.expectEqual(wanted.len, log.n);
        for (wanted, 0..) |one, i| {
            try t.expectEqual(one[1], log.sounds[i]);
            try t.expectEqual(one[0], log.at[i] - log.at[0]);
        }
    }
};

test "buster heard: a full load through one foe into the next, each blow on its tick" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 50, 0 }, .{ 96, 0 } });
    wait(&game, light, load.at[4] + 1);
    var log: Log = .{};
    try log.run(&game, .empty, 140);
    const met = 13;
    const next = 29;
    try log.is(&.{
        .{ 0, .cyborg_buster_shot5_3 },
        .{ met, .cyborg_buster_hit5_3 },
        .{ met + 4, .cyborg_buster_throw_3 },
        .{ next, .cyborg_buster_hit5_3_b },
        .{ next + 4, .cyborg_buster_burst_great_3 },
        .{ next + 10, .cyborg_buster_moon_3 },
        .{ next + 18, .cyborg_buster_moon_3 },
        .{ next + 26, .cyborg_buster_last_3 },
        // the one thrown on, 44 ticks in the air, and the last one, 35
        .{ met + 4 + 44, .cyborg_buster_land_3 },
        .{ next + 26 + 35, .cyborg_buster_land_3 },
    });
}

test "buster heard: a tap, the first stage's crumbs, a shot that meets nobody" {
    for (levels) |level| {
        const at: usize = level - 1;
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 50, 0 }});
        var log: Log = .{};
        try log.run(&game, light, 2);
        try log.run(&game, .empty, 60);
        try log.is(&.{
            .{ 0, arm_sound.id("cyborg_buster_shot", at, 0) },
            .{ 7, arm_sound.id("cyborg_buster_hit", at, 0) },
        });
        log = .{};
        _ = test_buster.shoots(&game, 1);
        try log.run(&game, .empty, 80);
        try log.is(&.{
            .{ 0, arm_sound.id("cyborg_buster_hit1", at, 1) },
            .{ 4, arm_sound.id("cyborg_buster_burst", at, 0) },
            .{ 10, arm_sound.id("cyborg_buster_grit", at, 0) },
            .{ 28, arm_sound.id("cyborg_buster_land", at, 0) },
        });
        for (0..load.cap(level) + 1) |stage| {
            var open = armed(level, .right);
            open.solid = .empty;
            const world = test_buster.shoots(&open, @intCast(stage));
            log = .{};
            while (world.phase == .flies) try log.step(&open, .empty);
            const ends = if (stage == 0) "cyborg_buster_moon" else "cyborg_buster_burst";
            try t.expectEqual(1, log.n);
            try t.expect(std.mem.startsWith(u8, @tagName(log.sounds[0]), ends));
        }
    }
}

test "buster heard: the beat, the sphere through one into the next, a ring at a time, the burst" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 3, .{ .{ 50, 0 }, .{ 88, 0 }, .{ 88, 34 } });
    var log: Log = .{};
    try log.beats(&game, 3, 0);
    try log.run(&game, .empty, 200);
    const second = Beat.touches(0) + 1 - Beat.born;
    const third = second + Beat.touches(1) + 1;
    const blow = third + Beat.touches(2) + 1;
    const flies = blow + Beat.struck + Beat.stays;
    const met = flies + 15;
    const burst = met + 52;
    try log.is(&.{
        .{ 0, .cyborg_buster_whirl_3 },
        .{ Beat.opens(0) - Beat.born, .cyborg_buster_ring_3 },
        // open it rings, its bite is the sign to press
        .{ Beat.touches(0) - Beat.born, .cyborg_buster_ready },
        .{ second, .cyborg_buster_press },
        .{ second + Beat.opens(1), .cyborg_buster_ring_3 },
        .{ second + Beat.touches(1), .cyborg_buster_ready },
        .{ third, .cyborg_buster_press },
        .{ third + Beat.opens(2), .cyborg_buster_ring_3 },
        .{ third + Beat.touches(2), .cyborg_buster_ready },
        .{ blow, .cyborg_buster_press_great },
        .{ blow + Beat.struck, .cyborg_buster_blow_great_3 },
        .{ flies, .cyborg_buster_shot_heavy_3 },
        .{ flies + 5, .cyborg_buster_pass_3 },
        .{ met, .cyborg_buster_hit_heavy_3 },
        .{ met + 10, .cyborg_buster_hammer_3 },
        .{ flies + 5 + 24, .cyborg_buster_land_3 },
        .{ met + 22, .cyborg_buster_hammer_3 },
        .{ met + 32, .cyborg_buster_hammer_3 },
        .{ burst - 8, .cyborg_buster_swell_3 },
        .{ burst, .cyborg_buster_burst_great_3 },
        .{ burst + 4, .cyborg_buster_bolts_3 },
        .{ burst + 4 + 34, .cyborg_buster_land_3 },
        .{ burst + 50, .cyborg_buster_land_3 },
    });
}

test "buster heard: a foe driven into the next rams it, a blade is heard once" {
    var game = armed(2, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 62, 0 }, .{ 90, 0 } });
    var log: Log = .{};
    try log.beats(&game, 2, 0);
    var clashed: u32 = 0;
    for (0..200) |_| {
        try log.step(&game, .empty);
        if (game.sounds.contains(.mob_clash) and clashed == 0) clashed = game.tick;
    }
    var rams: usize = 0;
    var cuts: usize = 0;
    for (log.sounds[0..log.n], log.at[0..log.n]) |sound, tick| {
        cuts += @intFromBool(sound == .cyborg_buster_cut_2);
        if (sound != .cyborg_buster_ram_2) continue;
        rams += 1;
        try t.expectEqual(clashed, tick);
    }
    try t.expectEqual([2]usize{ 1, 1 }, [2]usize{ rams, cuts });
}

test "buster heard: a jaw missed slips past, lower the later; its rings alone make the rest loud" {
    var before: i8 = 127;
    for ([_]i32{ -21, -16, -11 }) |off| {
        var game = armed(3, .right);
        var log: Log = .{};
        try log.step(&game, heavy);
        const press_at: u32 = @intCast(@as(i32, Beat.touches(0)) + off);
        while (game.player.mode_ticks != press_at) try log.step(&game, .empty);
        game.step(heavy);
        try t.expectEqual(null, game.sounds.of(.cyborg_buster_press));
        const slip = game.sounds.of(.cyborg_buster_pass_3).?;
        try t.expect(slip.pitch < before);
        before = slip.pitch;
    }
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 62, 0 }});
    var log: Log = .{};
    try log.beats(&game, 2, 0);
    while (!game.sounds.contains(.cyborg_buster_pass_3)) try log.step(&game, .empty);
    // not pressed at all: as the window shuts
    try t.expect(game.player.move == fight_form_cyborg_buster.slips);
    try t.expect(game.sounds.of(.cyborg_buster_pass_3).?.pitch <= before);
    log = .{};
    var bent = true;
    var low: i8 = -127;
    for (0..200) |_| {
        try log.step(&game, .empty);
        const want = game.sounds.held[2];
        if (want.gain == 0) continue;
        // it winds up as it gains speed
        bent = bent and want.pitch >= low;
        low = want.pitch;
    }
    try t.expect(bent and low > -127);
    const wanted = [_]recipe.Id{
        .cyborg_buster_hit_heavy_2, .cyborg_buster_hammer_2, .cyborg_buster_hammer_2,
        .cyborg_buster_swell_2,     .cyborg_buster_burst_2,  .cyborg_buster_land_3,
    };
    try t.expectEqualSlices(recipe.Id, &wanted, log.sounds[0..log.n]);
}

test "buster heard: straight into a foe or a wall the blow alone, bare or full, open ground none" {
    const Ahead = enum { foe, wall, nobody };
    for (std.enums.values(Ahead)) |ahead| for ([_]u2{ 0, 1 }) |rings| {
        var game = armed(1, .right);
        game.solid = .empty;
        const feet = fixed.px(game.player.feet_middle());
        if (ahead == .foe) test_wheel.placed(&game, .crab, 1, .{.{ 34, 0 }});
        if (ahead == .wall) for (0..5) |row| {
            const at = @Vector(2, i32){ feet[0] + 64, feet[1] - 32 + 16 * @as(i32, @intCast(row)) };
            game.solid.set(game_overworld.tile_index(at));
        };
        var log: Log = .{};
        try log.beats(&game, rings, 0);
        try log.run(&game, .empty, 240);
        const hit = log.set.contains(.cyborg_buster_hit_heavy_1);
        try t.expectEqual(rings == 1 and ahead != .nobody, hit);
        try t.expectEqual(rings == 0 and ahead == .foe, log.set.contains(.cyborg_buster_hit1_1));
        try t.expectEqual(rings == 0 and ahead != .foe, log.set.contains(.cyborg_buster_moon_1));
        const flew = log.set.contains(.cyborg_buster_shot_heavy_1);
        try t.expectEqual(rings == 1 and ahead != .foe, flew);
        // struck by nobody its ring slams and it bursts all the same
        try t.expectEqual(rings == 1, log.set.contains(.cyborg_buster_hammer_1));
        try t.expectEqual(rings == 1, log.set.contains(.cyborg_buster_burst_great_1));
    };
}

test "buster heard: the load cranks up, each stage catches and runs on, the shot cuts it" {
    for (levels) |level| for (1..load.cap(level) + 1) |stage| {
        var game = armed(level, .right);
        wait(&game, light, load.shown_from - 1);
        try t.expectEqual(Held.Want{}, game.sounds.held[0]);
        var gain: u8 = 0;
        var pitch: i8 = -128;
        var first: u8 = 0;
        for (load.shown_from..load.at[0]) |held| {
            game.step(light);
            const want = game.sounds.held[0];
            try t.expectEqual(Held.none, want.head);
            try t.expect(want.gain >= gain and want.pitch >= pitch);
            gain = want.gain;
            pitch = want.pitch;
            if (held == load.shown_from + 2) first = gain;
        }
        try t.expect(gain > 0 and gain < arm_sound.set_gain);
        try t.expect(gain / 4 > first);
        wait(&game, light, load.at[stage - 1] - load.at[0] + 1);
        const runs = game.sounds.held[0];
        try t.expectEqual(stage, runs.take);
        var name: [24]u8 = undefined;
        const head: recipe.Id = @fromBackingInt(runs.head);
        const loop: recipe.Id = @fromBackingInt(runs.loop);
        const word = try std.fmt.bufPrint(&name, "cyborg_buster_load{d}", .{stage});
        try t.expectEqualStrings(word, @tagName(head));
        try t.expect(std.mem.startsWith(u8, @tagName(loop), word));
        // let go it runs on into the shot, on that very tick it is still
        for (0..10) |_| {
            game.step(.empty);
            if (game.runs.buster.worlds.any()) break;
            try t.expectEqual(runs, game.sounds.held[0]);
        }
        try t.expect(game.runs.buster.worlds.any() and game.sounds.len > 0);
        try t.expectEqual(0, game.sounds.held[0].gain);
    };
}

test "buster heard: the load runs on through a dash and a slowed step, not a swap, hurt or menu" {
    const load_hum = struct {
        fn of(game: *const Game) Held.Want {
            return game.sounds.held[0];
        }
    }.of;
    var game = armed(3, .right);
    wait(&game, light, load.at[1] + 2);
    const runs = load_hum(&game);
    try t.expect(runs.gain > 0);
    game.step(light.unionWith(test_util.press(.roll)));
    // let go in the dash it waits for its end
    var waited: usize = 0;
    while (!game.runs.buster.worlds.any()) : (waited += 1) {
        try t.expectEqual(runs, load_hum(&game));
        game.step(.empty);
    }
    try t.expect(waited > 5);

    // he loads as a shot's own move still runs, slowed: no gap in it
    game = armed(3, .right);
    for (0..2) |_| game.statuses.add(.player, .slow, 9000, 2);
    wait(&game, light, 10);
    wait(&game, .empty, 4);
    wait(&game, light, load.shown_from + 1);
    var lagged = false;
    for (0..60) |_| {
        lagged = lagged or game.player.lags;
        try t.expect(load_hum(&game).gain > 0);
        game.step(light);
    }
    try t.expect(lagged);

    game = armed(3, .right);
    wait(&game, light, load.at[1] + 2);
    game.step(light.unionWith(test_util.press(.menu)));
    try t.expectEqual(Held.silent, game.sounds.held);

    game = armed(3, .right);
    wait(&game, light, load.at[1] + 2);
    game.step(light.unionWith(test_util.press(.swap)));
    try t.expectEqual(Held.silent, game.sounds.held);

    game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 20, 0 }});
    wait(&game, light, load.at[1] + 2);
    test_buster.clawed(&game);
    game.step(light);
    try t.expect(game.player.flinching());
    try t.expectEqual(Held.silent, game.sounds.held);
    // struck with a load let go that still waits
    var waiting = armed(3, .right);
    _ = test_buster.shoots(&waiting, 5);
    waiting.player.arms.release_stage = 2;
    waiting.player.buffered = .light;
    waiting.step(.empty);
    try t.expectEqual(2, load_hum(&waiting).take);
    test_buster.clawed(&waiting);
    waiting.player.arms.release_stage = 2;
    waiting.player.buffered = .light;
    waiting.step(.empty);
    try t.expect(waiting.player.flinching());
    try t.expectEqual(0, load_hum(&waiting).gain);
    // struck he has lost it and begins anew
    wait(&game, light, load.at[0] - 1);
    try t.expectEqual(1, load_hum(&game).take);
}

test "buster heard: what flies hums by its stage until it strikes, the newest shot alone" {
    const hums = [_]?recipe.Id{
        null,
        null,
        .cyborg_buster_shot2_hold,
        .cyborg_buster_shot2_hold,
        .cyborg_buster_shot4_hold,
        .cyborg_buster_shot5_hold,
    };
    for (hums, 0..) |hum, stage| {
        var game = armed(3, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 70, 0 }});
        const world = test_buster.shoots(&game, @intCast(stage));
        while (world.phase == .flies) {
            const want = game.sounds.held[1];
            if (hum) |own| try t.expectEqual(@backingInt(own), want.loop);
            try t.expectEqual(hum != null, want.gain > 0);
            game.step(.empty);
        }
        try t.expectEqual(0, game.sounds.held[1].gain);
    }
    var game = armed(3, .right);
    game.solid = .empty;
    _ = test_buster.shoots(&game, 5);
    game.player.set_mode(.idle);
    _ = test_buster.shoots(&game, 3);
    try t.expectEqual(@backingInt(recipe.Id.cyborg_buster_shot2_hold), game.sounds.held[1].loop);
}

test "buster heard: the full load of his level alone goes off as the great one, the first never" {
    for (levels) |level| for (1..load.cap(level) + 1) |stage| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
        var log: Log = .{};
        wait(&game, light, load.at[stage - 1] + 1);
        try log.run(&game, .empty, 60);
        var great: usize = 0;
        var plain: usize = 0;
        for (log.sounds[0..log.n]) |sound| {
            const name = @tagName(sound);
            const goes_off = std.mem.startsWith(u8, name, arm ++ "_burst");
            const is_great = goes_off and std.mem.find(u8, name, "great") != null;
            great += @intFromBool(is_great);
            plain += @intFromBool(goes_off and !is_great);
        }
        const wanted: usize = @intFromBool(level > 1 and stage == load.cap(level));
        try t.expectEqual(wanted, great);
        try t.expectEqual(1 - wanted, plain);
    };
}

test "buster heard: his level's last press is the great one, each bite is heard, higher" {
    for (levels) |level| {
        var game = armed(level, .right);
        var log: Log = .{};
        try log.beats(&game, level, 0);
        var presses: usize = 0;
        for (log.sounds[0..log.n]) |sound| {
            const last = sound == .cyborg_buster_press_great;
            if (sound != .cyborg_buster_press and !last) continue;
            presses += 1;
            try t.expectEqual(presses == level, last);
        }
        try t.expectEqual(level, presses);

        // he answers each sign as late as it still counts
        game = armed(level, .right);
        log = .{};
        try log.step(&game, heavy);
        var pitch: i16 = -1;
        for (0..level) |at| {
            const k: u2 = @intCast(at);
            while (game.player.move != Beat.jaws[k] or game.player.mode_ticks != Beat.touches(k)) {
                try log.step(&game, .empty);
            }
            const bite = game.sounds.of(.cyborg_buster_ready).?;
            try t.expect(bite.pitch > pitch);
            pitch = bite.pitch;
            while (game.player.mode_ticks != Beat.lets_go(k)) try log.step(&game, .empty);
            try log.step(&game, heavy);
            try t.expect(game.player.move != fight_form_cyborg_buster.slips);
        }
    }
}

test "buster heard: one loud thing at a time in a crowd of ten" {
    const loud = [_][]const u8{ "shot", "hit", "burst", "blow", "hammer", "last", "press_great" };
    const crowd = [10][2]i32{
        .{ 50, 0 },  .{ 74, 0 },   .{ 74, 18 }, .{ 74, -18 }, .{ 96, 0 },
        .{ 96, 18 }, .{ 96, -18 }, .{ 50, 18 }, .{ 50, -18 }, .{ 118, 0 },
    };
    for (levels) |level| for ([_]bool{ true, false }) |by_sphere| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, crowd.len, crowd);
        var log: Log = .{};
        if (by_sphere) try log.beats(&game, level, 0) else {
            wait(&game, light, load.at[load.cap(level) - 1] + 1);
        }
        var cuts: usize = 0;
        for (0..200) |_| {
            try log.step(&game, .empty);
            var n: usize = 0;
            for (game.sounds.slice()) |entry| {
                const name = @tagName(entry.sound);
                if (!std.mem.startsWith(u8, name, arm)) continue;
                for (loud) |word| {
                    n += @intFromBool(std.mem.startsWith(u8, name[arm.len + 1 ..], word));
                }
                for ([_][]const u8{ "cut", "bolts" }) |word| {
                    cuts += @intFromBool(std.mem.startsWith(u8, name[arm.len + 1 ..], word));
                }
            }
            try t.expect(n <= 1);
        }
        try t.expectEqual(@intFromBool(by_sphere), cuts);
    };
}

// a level's own fights: every stage it opens twice into a foe and once past one, the full beat
fn plays_level(level: u2, log: *Log) !void {
    for (0..load.cap(level) + 1) |stage| {
        var game = armed(level, .right);
        for (0..2) |_| {
            test_wheel.placed(&game, .crab, 1, .{.{ 60, 0 }});
            wait(&game, light, if (stage == 0) 2 else load.at[stage - 1] - 1);
            log.n = 0;
            try log.run(&game, light, 1);
            try log.run(&game, .empty, 120);
        }
        test_wheel.placed(&game, .crab, 1, .{.{ -200, 0 }});
        wait(&game, light, if (stage == 0) 2 else load.at[stage - 1] + 1);
        log.n = 0;
        try log.run(&game, .empty, 80);
    }
    const rows = [_][3][2]i32{
        .{ .{ 50, 0 }, .{ 88, 0 }, .{ 88, 34 } },
        .{ .{ 62, 0 }, .{ 90, 0 }, .{ 62, 30 } },
        .{ .{ 62, 0 }, .{ 86, 0 }, .{ 62, 30 } },
    };
    for (rows) |row| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, row.len, row);
        log.n = 0;
        try log.beats(&game, level, 0);
        try log.run(&game, .empty, 220);
    }
    var game = armed(level, .right);
    log.n = 0;
    try log.beats(&game, 0, 0);
    try log.run(&game, .empty, 260);
    if (level < 3) return;
    game = armed(level, .right);
    test_wheel.placed(&game, .crab, 2, .{ .{ 50, 0 }, .{ 96, 0 } });
    wait(&game, light, load.at[4] + 1);
    log.n = 0;
    try log.run(&game, .empty, 140);
}

// the first level loads one stage, the second three; three rings alone throw lightning, what bears
// fewer cuts; the last level's pushes are too short to ram; hit2_great is hit3 once more, no strip
// of the page played it
const never = [_]recipe.Id{
    .cyborg_buster_shot2_1,
    .cyborg_buster_shot3_1,
    .cyborg_buster_shot4_1,
    .cyborg_buster_shot4_2,
    .cyborg_buster_shot5_1,
    .cyborg_buster_shot5_2,
    .cyborg_buster_hit2_1,
    .cyborg_buster_hit2_1_b,
    .cyborg_buster_hit3_1,
    .cyborg_buster_hit3_1_b,
    .cyborg_buster_hit4_1,
    .cyborg_buster_hit4_2,
    .cyborg_buster_hit4_1_b,
    .cyborg_buster_hit4_2_b,
    .cyborg_buster_hit5_1,
    .cyborg_buster_hit5_2,
    .cyborg_buster_hit5_1_b,
    .cyborg_buster_hit5_2_b,
    .cyborg_buster_throw_1,
    .cyborg_buster_throw_2,
    .cyborg_buster_last_1,
    .cyborg_buster_last_2,
    .cyborg_buster_bolts_1,
    .cyborg_buster_bolts_2,
    .cyborg_buster_cut_3,
    .cyborg_buster_ram_3,
    .cyborg_buster_hit2_great_1,
    .cyborg_buster_hit2_great_2,
    .cyborg_buster_hit2_great_3,
};

test "buster heard: every sound of the set, a level only its own, never over the arm's gain" {
    var all: Heard = .empty;
    for (levels) |level| {
        var log: Log = .{};
        try plays_level(level, &log);
        all.setUnion(log.set);
        // a stage of the load is no level
        for ([_]recipe.Id{
            .cyborg_buster_load1, .cyborg_buster_load2, .cyborg_buster_load3,
            .cyborg_buster_load4, .cyborg_buster_load5,
        }) |stage| log.set.remove(stage);
        try test_heard.only_its_own(log.set, level);
    }
    // missed at the last level it bursts as strong as its rings
    for (0..3) |rings| {
        var game = armed(3, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 62, 0 }, .{ 62, 30 } });
        var log: Log = .{};
        try log.beats(&game, @intCast(rings), 0);
        try log.run(&game, .empty, 260);
        all.setUnion(log.set);
    }
    try test_heard.all_but(all, arm, &never);
}
