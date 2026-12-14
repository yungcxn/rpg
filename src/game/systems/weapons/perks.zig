//! the plain blades' level 3 perks: Hedge wall, Long collapse
// of Hedgecutter and Bridgebreaker (kb/design/weapons.txt class perks)

const FightScene = @import("../fight/Scene.zig");
const combat = @import("../../fight/combat.zig");

pub const collapse_hold = 2;
const collapse_dust = 10;

pub fn hedge_wall(scene: FightScene, weapon: combat.Weapon) bool {
    return weapon == .hedgecutter and scene.skilltree.has_class_art(.hedgecutter);
}

// Long collapse, the Bridgebreaker's level 3 perk (kb/design/weapons.txt class perks)
pub fn long_collapse(scene: FightScene, weapon: combat.Weapon) bool {
    return weapon == .bridgebreaker and scene.skilltree.has_class_art(.bridgebreaker);
}

// the broken guard stays open twice as long; the mob sags in a groan and its dust
pub fn collapse(scene: FightScene, i: usize) void {
    scene.mobs.timer[i] *|= collapse_hold;
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.dust, .{ middle[0], foot + 1 }, 1, collapse_dust, 1.2, 0.3);
    scene.play_at(.long_collapse, middle[0]);
}

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const Game = @import("../../Game.zig");

// a tucked crab facing the player takes Bridgebreaker's heavy: the open ticks as it breaks
fn broken_open_ticks(blade: u2) !struct { u16, bool } {
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&game, 22);
    game.mobs.hp[0] = 1000;
    game.mobs.state[0] = .guard;
    game.mobs.face[0] = .{ -1, 0 };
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
    try t.expectEqual((plain + 1) * collapse_hold, long + 1);
}
