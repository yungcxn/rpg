//! the wolf in the game: the howl (a ring, a hush, the shake, form time, a stagger near it)

const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const fight_hits = @import("../fight/hits.zig");
const fight_combat = @import("../../fight/combat.zig");
const recipes = @import("recipes");

pub const cost = 5.0 * 60.0;
const radius = 56.0;

pub fn howl(scene: Scene) void {
    const spec = scene.player.spec();
    const mid = scene.player.feet_middle();
    scene.ring.start(mid, .howl);
    scene.sounds.insert(.howl);
    scene.hush.start(mid);
    scene.juice.shake = fight_hits.shake_ticks;
    scene.vitals.form_time = @max(0, scene.vitals.form_time - cost);
    const radius_sq = radius * radius;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = scene.mobs.middle(i) - mid;
        if (@reduce(.Add, off * off) >= radius_sq) continue;
        _ = scene.mobs.hit(i, mid, 0, spec.poise);
    }
}

pub fn step(_: Scene, _: bool) void {}
pub fn hold(_: Scene) void {}
pub fn release_sound(_: fight_combat.Weapon, _: fight_combat.Move) ?recipes.Id {
    return null;
}
pub fn own_change(_: *const Player) bool {
    return false;
}
