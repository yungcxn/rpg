//! the plain blades' level 3 perks: Hedge wall, Long collapse, Fire swift
// of Hedgecutter, Bridgebreaker and Wren (kb/design/weapons.txt class perks)

const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const game_sound = @import("../sound.zig");

pub const collapse_hold = 2;
const collapse_dust = 10;

pub fn hedge_wall(self: *const Game, w: combat.Weapon) bool {
    return w == .hedgecutter and self.skilltree.has_class_art(.hedgecutter);
}

// Long collapse, the Bridgebreaker's level 3 perk (kb/design/weapons.txt class perks)
pub fn long_collapse(self: *const Game, w: combat.Weapon) bool {
    return w == .bridgebreaker and self.skilltree.has_class_art(.bridgebreaker);
}

// Fire swift, Wren's level 3 perk (kb/design/weapons.txt class perks): the lunge out of a parry
// sets what it hits burning
pub fn fire_swift(self: *const Game, w: combat.Weapon) bool {
    return w == .wren and self.edge.lunge_far and self.skilltree.has_class_art(.wren);
}

pub const fire_swift_stacks = 1;

// the broken guard stays open twice as long; the mob sags in a groan and its dust
pub fn collapse(self: *Game, i: usize) void {
    self.mobs.timer[i] *|= collapse_hold;
    const m = self.mobs.middle(i);
    const foot = self.mobs.foot_y(i);
    self.parts.burst(.dust, .{ m[0], foot + 1 }, 1, collapse_dust, 1.2, 0.3);
    game_sound.play_at(self, .long_collapse, m[0]);
}

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const fight_hits = @import("../fight/hits.zig");
const test_util = @import("../test_util.zig");
const Status = @import("../fight/Status.zig");

// a tucked crab facing the player takes Bridgebreaker's heavy: the open ticks as it breaks
fn broken_open_ticks(blade: u2) !struct { u16, bool } {
    var g = Game.init_plain(&overworld.baked);
    test_util.arena(&g, g.overworld.mob_homes[0..1], &.{.crab});
    _ = test_util.mob_target(&g, 22);
    g.mobs.hp[0] = 100;
    g.mobs.state[0] = .guard;
    g.mobs.face[0] = .{ -1, 0 };
    g.player.weapon = .bridgebreaker;
    g.skilltree.set_blade_level(.bridgebreaker, blade);
    g.step(test_util.press(.heavy));
    for (0..120) |_| {
        g.step(.empty);
        if (g.mobs.open(0)) return .{ g.mobs.timer[0], g.sounds.contains(.long_collapse) };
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

// a crab struck by Wren's lunge: whether it came out of a parry, whether Wren's art is bought
fn swift_burn(far: bool, bought: bool) u3 {
    var g = Game.init_plain(&overworld.baked);
    test_util.arena(&g, g.overworld.mob_homes[0..1], &.{.crab});
    g.mobs.hp[0] = 100;
    g.player.weapon = .wren;
    g.player.move = .lunge;
    g.skilltree.set_blade_level(.wren, if (bought) 3 else 2);
    g.edge.lunge_far = far;
    fight_hits.strike(&g, g.mobs.body_of(0));
    return g.statuses.stacks(Status.Carrier.mob(0), .burn);
}

test "Fire swift: only the lunge out of a parry, with Wren's art, sets the mob burning" {
    const t = std.testing;
    try t.expectEqual(@as(u3, 1), swift_burn(true, true));
    try t.expectEqual(@as(u3, 0), swift_burn(false, true));
    try t.expectEqual(@as(u3, 0), swift_burn(true, false));
}
