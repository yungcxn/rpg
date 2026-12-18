//! Bridgebreaker in play: Long collapse, its level 3 perk (kb/design/weapons.txt class perks)

const engine_fixed = @import("engine:fixed.zig");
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
    const middle = scene.mobs.middle(i);
    const dust = engine_fixed.to_float(.{ middle[0], scene.mobs.foot_y(i) + engine_fixed.one });
    scene.parts.burst(.dust, dust, 1, collapse_dust, 1.2, 0.3);
    scene.play_at(.long_collapse, middle[0]);
}
