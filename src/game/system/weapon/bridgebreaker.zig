//! Bridgebreaker in play: Long collapse, its level 3 perk (kb/design/weapons.txt class perks)

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

pub const collapse_hold = 2;
const collapse_dust = 10;

pub fn blade(_: *@This(), _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *@This(), _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn landed(_: *@This(), _: Context, _: [4]f32) void {}
pub fn step(_: *@This(), _: Context, _: ?[4]f32) void {}
pub fn after_mobs(_: *@This(), _: Context) void {}
pub fn reset(_: *@This(), _: Context) void {}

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
    const foot = scene.mobs.foot_y(i);
    scene.parts.burst(.dust, .{ middle[0], foot + 1 }, 1, collapse_dust, 1.2, 0.3);
    scene.play_at(.long_collapse, middle[0]);
}
