//! Bridgebreaker in play: Long collapse, its level 3 perk (kb/design/weapons.txt class perks)

const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

pub const collapse_hold = 2;
const collapse_dust = 10;

/// a guard this blow broke open stays open twice as long with the node; the mob sags in a
/// groan and its dust
pub fn cut(_: *@This(), context: Context, blow: Blow) void {
    const scene = context.scene;
    const i = blow.mob;
    const collapses = blow.breaks and scene.mobs.open(i) and
        scene.skilltree.has_class_art(.bridgebreaker);
    if (!collapses) return;
    scene.mobs.timer[i] *|= collapse_hold;
    const middle = scene.mobs.middle_px(i);
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.dust, .{ middle[0], foot + 1 }, 1, collapse_dust, 1.2, 0.3);
    scene.play_at(.long_collapse, middle[0]);
}
