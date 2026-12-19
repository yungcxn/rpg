//! tests: the plain blades' level 3 perks

const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const system_weapon_bridgebreaker = @import("bridgebreaker.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");

// a tucked crab facing the player takes Bridgebreaker's heavy: the open ticks as it breaks
fn broken_open_ticks(blade: u2) !struct { u16, bool } {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    game.mobs.hp[0] = 1000;
    game.mobs.state[0] = .guard;
    game.mobs.face[0] = .{ -fixed.one, 0 };
    game.player.weapon = .bridgebreaker;
    game.skilltree.set_blade_level(.bridgebreaker, blade);
    game.step(test_util.press(.heavy));
    for (0..120) |_| {
        game.step(.empty);
        if (game.mobs.open(0)) return .{ game.mobs.timer[0], game.sounds.contains(.long_collapse) };
    }
    return error.NeverBroke;
}

test "Long collapse: a guard the Bridgebreaker's heavy breaks stays open twice as long" {
    const t = std.testing;
    const plain, const plain_heard = try broken_open_ticks(2);
    const long, const long_heard = try broken_open_ticks(3);
    try t.expect(!plain_heard and long_heard);
    // the mob's own tick runs one off after the hit set it
    try t.expectEqual((plain + 1) * system_weapon_bridgebreaker.collapse_hold, long + 1);
}
