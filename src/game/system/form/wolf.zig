//! the wolf in the game: the howl (a ring, a hush, the shake, form time, a stagger near it)

const Scene = @import("../Scene.zig");
const engine_fixed = @import("engine:fixed.zig");
const fight_hit = @import("../fight/hit.zig");

pub const cost = 5.0 * 60.0;
const radius = engine_fixed.sub(56);

pub fn howl(scene: Scene) void {
    const spec = scene.player.spec();
    const mid = scene.player.feet_middle();
    scene.ring.start(engine_fixed.to_float(mid), .howl);
    scene.sounds.insert(.howl);
    scene.hush.start(engine_fixed.to_float(mid));
    scene.juice.shake = fight_hit.shake_ticks;
    scene.vitals.form_time = @max(0, scene.vitals.form_time - cost);
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        if (!engine_fixed.within(scene.mobs.middle(i), mid, radius)) continue;
        _ = scene.mobs.hit(i, mid, 0, spec.poise);
    }
}
