//! tests: what the zombie's door takes off a blow, when it stands between him and them

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const hp = @import("../../../fight/hp.zig");
const fight_form_zombie_door = @import("../../../fight/form/zombie/door.zig");
const player_form_zombie_door = @import("door.zig");

const t = std.testing;

fn behind_it(level: u2) Game {
    var game = Game.init_plain();
    game.player.form = .zombie;
    game.player.dir = .right;
    game.player.zombie.held.set = .door;
    game.player.zombie.held.levels.set(.door, level);
    game.player.zombie.door.stands = fight_form_zombie_door.takes;
    return game;
}

fn takes(harm: u16, player: *Player, blow: u16, from: @Vector(2, i32)) !void {
    const met = player_form_zombie_door.meets(player, blow, from);
    try t.expectEqual(player_form_zombie_door.Met{ .harm = harm }, met);
}

test "a small blow from the front leaves a third in the wood and a dent, one from behind none" {
    var game = behind_it(2);
    const player = &game.player;
    const ahead = player.feet_middle() + fixed.from_px(.{ 30, 0 });
    const behind = player.feet_middle() - fixed.from_px(.{ 30, 0 });
    try takes(14, player, hp.heart, ahead);
    try t.expectEqual(1, player.zombie.door.dents);
    try takes(20, player, hp.heart, behind);
    try t.expectEqual(1, player.zombie.door.dents);
}

test "a heavy blow from the front does a third more and knocks it over, over his shoulder none" {
    var game = behind_it(3);
    const player = &game.player;
    const ahead = player.feet_middle() + fixed.from_px(.{ 30, 0 });
    const met = player_form_zombie_door.meets(player, 30, ahead);
    try t.expectEqual(player_form_zombie_door.Met{ .harm = 39, .topples = true }, met);
    try t.expectEqual(2, player.zombie.door.dents);
    player_form_zombie_door.topple(player);
    try t.expectEqual(fight_form_zombie_door.topples, player.move);
    // he lies under it: it covers him, no blow knocks it over again
    try takes(21, player, 30, ahead);
    player.set_mode(.idle);
    player.zombie.door.stands = 0;
    try takes(30, player, 30, ahead);
}

test "every tick of all he does with it shows him and the door" {
    for (1..4) |level| {
        var game = behind_it(@intCast(level));
        const player = &game.player;
        for (std.enums.values(@TypeOf(player.mode))) |mode| {
            for ([_]u8{ 0, 7, fight_form_zombie_door.takes }) |stands| {
                for (std.enums.values(@TypeOf(player.dir))) |dir| for (0..200) |ticks| {
                    player.mode = mode;
                    player.move = .light1;
                    player.dir = dir;
                    player.mode_ticks = @intCast(if (mode == .roll) ticks % 72 else ticks);
                    player.zombie.door.stands = stands;
                    const leaf = player_form_zombie_door.leaf(player);
                    try t.expect(leaf.strip.count > leaf.at);
                    const his = player_form_zombie_door.shown(player) orelse continue;
                    try t.expect(his.strip.count > his.at);
                };
            }
        }
    }
}
