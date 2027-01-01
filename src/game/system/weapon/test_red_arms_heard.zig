//! tests: Red Arms heard: each word of his set at its moment, by level and by the fire's size

const std = @import("std");
const recipe = @import("recipe");
const Game = @import("../../Game.zig");
const alien_arms = @import("../../fight/form/alien/arms.zig");
const health = @import("../../player/health.zig");
const input_control = @import("../../input/control.zig");
const arm_sound = @import("arm_sound.zig");
const test_heard = @import("test_heard.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const arm = "alien_redarms";
const levels = [_]u2{ 1, 2, 3 };

fn facing(level: u2, px: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    game.mobs.hp[0] = 5000;
    game.player.form = .alien;
    game.skilltree.set_blade_level(.redarms, level);
    return game;
}

// the foe stays where it is; how often `word` was heard goes out, all that was into `heard`
fn runs(
    game: *Game,
    keys: input_control.Actions,
    ticks: usize,
    comptime word: []const u8,
    heard: *test_heard.Heard,
) !usize {
    const at = game.mobs.pos[0];
    var count: usize = 0;
    for (0..ticks) |_| {
        game.mobs.pos[0] = at;
        game.vitals.stamina = health.in_parts(game.skilltree.vessel);
        try test_heard.listens(game, keys, arm, heard);
        for (game.sounds.slice()) |entry| {
            const name = @tagName(entry.sound);
            for ([_][]const u8{ "fire_ball", "inferno", "ignite", "glowy", "clank" }) |old| {
                try t.expect(!std.mem.startsWith(u8, name, old));
            }
            count += @intFromBool(std.mem.startsWith(u8, name, arm ++ "_" ++ word));
        }
    }
    return count;
}

fn taps(
    game: *Game,
    key: input_control.Action,
    ticks: usize,
    comptime word: []const u8,
    heard: *test_heard.Heard,
) !usize {
    const first = try runs(game, test_util.press(key), 1, word, heard);
    return first + try runs(game, .empty, ticks, word, heard);
}

test "every word of his set is heard in a fight at each level, only that level's own" {
    var whole: test_heard.Heard = .empty;
    for (levels) |level| {
        var heard: test_heard.Heard = .empty;
        var game = facing(level, 28);
        // both takes of a blow with each size of the fire
        for ([_]u2{ 1, 1, 2, 2, 3, 3 }, 0..) |size, n| {
            game.player.alien.coal.size = size;
            game.runs.redarms.pipes.size = size;
            game.runs.redarms.pipes.blows = @intCast(n);
            try t.expectEqual(1, try taps(&game, .attack, 70, "hit", &heard));
        }
        const hold = test_util.press(.attack);
        try t.expect(try runs(&game, hold, 120, "post", &heard) > 1);
        _ = try runs(&game, .empty, 70, "up", &heard);

        for (0..3) |_| game.statuses.add(.mob(0), .burn, 600, 3);
        const calls = try runs(&game, test_util.press(.heavy), 90, "call", &heard);
        try t.expectEqual(1, calls);
        try t.expectEqual(1, try runs(&game, .empty, 90, "burst_great", &heard));
        _ = try taps(&game, .heavy, 150, "land_great", &heard);

        _ = try taps(&game, .roll, 60, "leap", &heard);
        game.player.knock = .{ 2000, 0 };
        try t.expectEqual(1, try runs(&game, .empty, 40, "out", &heard));
        try test_heard.only_its_own(heard, level);
        whole.setUnion(heard);
    }
    try test_heard.all_but(whole, arm, &.{
        // one burst at the first level, and only the third's fires run home
        .alien_redarms_skip_1, .alien_redarms_second_1,
        .alien_redarms_home_1, .alien_redarms_home_2,
    });
}

test "his swing is heard as he begins, his blow as it lands, once for two foes" {
    var game = facing(1, 24);
    game.mobs.pos[1] = game.mobs.pos[0];
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = 5000;
    game.mobs.n = 2;
    var heard: test_heard.Heard = .empty;
    try t.expectEqual(1, try runs(&game, test_util.press(.attack), 1, "lash1", &heard));
    try t.expectEqual(1, try runs(&game, .empty, 40, "hit", &heard));
    const own = game.runs.redarms.pipes.blows;
    try t.expectEqual(1, own);
    // the next with the flame it won
    try t.expectEqual(1, try taps(&game, .attack, 30, "lash2", &heard));
}

test "the thrown fire hums from where it is and stops with it; the fed one swells" {
    var game = facing(1, 100);
    var heard: test_heard.Heard = .empty;
    _ = try taps(&game, .heavy, alien_arms.throws_at(0) + 4, "wind", &heard);
    const flies = @backingInt(recipe.Id.alien_redarms_fly_hold);
    try t.expectEqual(flies, game.sounds.held[1].loop);
    try t.expect(game.sounds.held[1].gain > 0);
    _ = try runs(&game, .empty, 90, "land", &heard);
    try t.expectEqual(0, game.sounds.held[1].gain);

    const keys = test_util.press(.heavy);
    _ = try runs(&game, keys, 24, "feed", &heard);
    const quiet = game.sounds.held[0].gain;
    _ = try runs(&game, keys, 100, "feed", &heard);
    try t.expect(quiet > 0 and game.sounds.held[0].gain > 2 * @as(u16, quiet));
    try t.expect(game.sounds.held[0].gain > arm_sound.set_gain);
}
