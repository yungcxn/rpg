//! the wolf's howl: the ring, a hush, the shake, its cost in wolf time and a stagger near it
const FightScene = @import("../fight/Scene.zig");
const hits = @import("../fight/hits.zig");

pub const cost = 5.0 * 60.0;
const radius = 56.0;

pub fn cast(scene: FightScene) void {
    const spec = scene.player.spec();
    const mid = scene.player.feet_middle();
    scene.ring.start(mid, .howl);
    scene.sounds.insert(.howl);
    scene.hush.start(mid);
    scene.juice.shake = hits.shake_ticks;
    scene.vitals.wolf_time = @max(0, scene.vitals.wolf_time - cost);
    const radius_sq = radius * radius;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = scene.mobs.middle(i) - mid;
        if (@reduce(.Add, off * off) >= radius_sq) continue;
        _ = scene.mobs.hit(i, mid, 0, spec.poise);
    }
}
