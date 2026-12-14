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
