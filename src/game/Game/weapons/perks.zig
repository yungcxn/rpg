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
