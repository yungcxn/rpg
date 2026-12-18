//! fire's catch: a mob set alight, the inferno bomb's blast where it lands (weapon/Fire.zig)

const Scene = @import("../Scene.zig");
const engine_fixed = @import("engine:fixed.zig");
const hit = @import("hit.zig");
const FxJuice = @import("../../fx/Juice.zig");
const EntityStatus = @import("../../entity/Status.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const fight_class = @import("../../fight/class.zig");
const world_cloud = @import("../world/cloud.zig");

pub const bomb_radius = engine_fixed.sub(40);
pub const bomb_stacks = 2;
const bomb_embers = 8;

/// the bomb comes down: every mob left standing in the blast burns two stacks
pub fn blast(scene: Scene, at: engine_fixed.Vec, damage: u16) void {
    const poise = fight_class.spec(.fire, .charged).poise;
    const ground = engine_fixed.to_float(at);
    scene.ring.start(ground, .fire);
    scene.parts.burst(.flame, ground, 2, 24, 2.0, 2.4);
    scene.parts.burst(.ember, ground, 2, bomb_embers, 1.2, 1.2);
    scene.parts.burst(.spark, ground, 2, 12, 2.0, 1.6);
    scene.parts.burst(.clod, ground, 1, 8, 1.6, 1.4);
    world_cloud.puff(scene.clouds, .smoke, ground, world_cloud.arc_smoke * 3);
    scene.play_at(.inferno_blast, at[0]);
    scene.juice.shake = @max(scene.juice.shake, FxJuice.leap_shake_charged + 3);
    scene.juice.impact = hit.impact_ticks;
    ignite_all(scene, hit.burst_at(scene, at, bomb_radius, damage, poise, .clank), bomb_stacks);
}

fn ignite_all(scene: Scene, standing: EntityMobs.Set, stacks: u3) void {
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) ignite(scene, i, stacks);
    }
}

/// none on an immune mob
pub fn ignite(scene: Scene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = EntityStatus.max_for(scene.mobs.kind[i], .burn);
    if (!scene.statuses.inflict(i, .burn, most, stacks)) return;
    const middle = scene.mobs.middle(i);
    scene.parts.burst(.flame, engine_fixed.to_float(middle), 4, 6, 0.8, 1.2);
    scene.play_at(.ignite, middle[0]);
}
