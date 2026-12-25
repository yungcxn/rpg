//! his boots' fire in play: from the third level, one stack a foe and roll; the change of coat

const std = @import("std");
const t = std.testing;
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const test_util = @import("../test_util.zig");
const BootFire = @import("BootFire.zig");
const Rise = @import("Rise.zig");

const foe = 0;

// a foe that only stands, `off` px from his feet
fn beside(level: u3, off: [2]i32) Game {
    var game = Game.init();
    game.skilltree.set_player_level(level);
    game.rise.seen = level;
    game.mobs.n = 1;
    const base = game.mobs.base_of(foe);
    const on_it = fixed.middle(base) - game.player.feet_middle();
    game.player.place(game.player.pos + on_it - fixed.from_px(off));
    game.mobs.stall(foe);
    return game;
}

fn hold_still(game: *Game, ticks: usize) void {
    for (0..ticks) |_| {
        game.mobs.pin(foe, 30);
        game.step(.empty);
    }
}

test "boot fire: none before the third level, then a foe on it takes one stack, no more" {
    for ([_]u3{ 1, 2, 3, 4 }) |level| {
        var game = beside(level, .{ 0, 0 });
        game.mobs.pin(foe, 30);
        game.step(test_util.press(.roll));
        hold_still(&game, 60);
        const stacks = game.statuses.stacks(.mob(foe), .burn);
        try t.expectEqual(@intFromBool(level >= BootFire.fire_level), stacks);
    }
}

test "boot fire: it goes out after a second and a half, its ground heals, a respawn ends it" {
    var game = beside(3, .{ 200, 0 });
    game.step(test_util.press(.roll));
    const strike = &game.boots.strikes[game.boots.newest];
    try t.expect(strike.lit and strike.grass and !strike.furrows);
    hold_still(&game, 100);
    try t.expect(strike.lit);
    game.mobs.pos[foe] += fixed.from_floats(strike.at) - game.mobs.middle(foe);
    hold_still(&game, 10);
    try t.expectEqual(0, game.statuses.stacks(.mob(foe), .burn));
    hold_still(&game, 100);
    try t.expect(!strike.lit);
    game.step(test_util.press(.roll));
    game.respawn();
    for (&game.boots.strikes) |*one| try t.expect(!one.lit);
}

test "boot fire: only at the fifth level a foe he rolls through burns, once" {
    for ([_]u3{ 4, 5 }) |level| {
        var game = beside(level, .{ 26, 0 });
        game.player.dir = .right;
        game.mobs.pin(foe, 30);
        game.step(test_util.press(.roll));
        hold_still(&game, 40);
        const stacks = game.statuses.stacks(.mob(foe), .burn);
        try t.expectEqual(@intFromBool(level >= BootFire.through_level), stacks);
    }
}

test "rise: a run starts dressed, a level more brings the wind once, one less none" {
    var game = Game.init();
    game.step(.empty);
    try t.expectEqual(null, game.rise.frame(game.tick));
    game.skilltree.set_player_level(2);
    game.step(.empty);
    try t.expectEqual(null, game.rise.frame(game.tick));
    game.skilltree.set_player_level(3);
    game.step(.empty);
    try t.expect(game.rise.frame(game.tick) != null and game.sounds.contains(.level_up_3));
    try t.expectEqual(2, game.rise.from);
    for (0..Rise.wind_frames * Rise.frame_ticks) |_| game.step(.empty);
    try t.expectEqual(null, game.rise.frame(game.tick));
    try t.expect(!game.rise.blows);
}

test "a level is a tick more untouchable in the roll: 17 of 27 to 21" {
    for ([_]u32{ 17, 18, 19, 20, 21 }, 1..) |ticks, level| {
        var game = beside(@intCast(level), .{ 200, 0 });
        game.step(test_util.press(.roll));
        var safe: u32 = 0;
        for (0..60) |_| {
            safe += @intFromBool(game.player.mode == .roll and game.player.invulnerable());
            hold_still(&game, 1);
        }
        try t.expectEqual(ticks, safe);
    }
}
