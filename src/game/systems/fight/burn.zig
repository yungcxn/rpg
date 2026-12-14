//! fire's catch on what it hits: a mob set alight, the inferno bomb's blast where it lands
// (the fire scroll: scrolls/fire.zig; the shots that carry it: shots.zig)

const Scene = @import("../Scene.zig");
const hits = @import("hits.zig");
const FxJuice = @import("../../fx/Juice.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const fight_classes = @import("../../fight/classes.zig");
const world_clouds = @import("../world/clouds.zig");

pub const bomb_radius = 40;
pub const bomb_stacks = 2;
const bomb_embers = 8;

/// the bomb comes down at `ground`: a wide blast, every mob left standing in it burning two
/// stacks, a burning ring, smoke, embers and a heavy jolt
pub fn blast(scene: Scene, ground: @Vector(2, f32), damage: u16) void {
    const poise = fight_classes.spec(.fire, .charged).poise;
    scene.ring.start(ground, .fire);
    scene.parts.burst(.flame, ground, 2, 24, 2.0, 2.4);
    scene.parts.burst(.ember, ground, 2, bomb_embers, 1.2, 1.2);
    scene.parts.burst(.spark, ground, 2, 12, 2.0, 1.6);
    scene.parts.burst(.clod, ground, 1, 8, 1.6, 1.4);
    world_clouds.puff(scene.clouds, .smoke, ground, world_clouds.arc_smoke * 3);
    scene.play_at(.inferno_blast, ground[0]);
    scene.juice.shake = @max(scene.juice.shake, FxJuice.leap_shake_charged + 3);
    scene.juice.impact = hits.impact_ticks;
    ignite_all(scene, hits.burst_at(scene, ground, bomb_radius, damage, poise), bomb_stacks);
}

fn ignite_all(scene: Scene, standing: EntitiesMobs.Set, stacks: u3) void {
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) ignite(scene, i, stacks);
    }
}

/// `stacks` burn stacks on mob i (none on an immune one), with the catch of the flames
pub fn ignite(scene: Scene, i: usize, stacks: u3) void {
    if (!scene.mobs.alive(i)) return;
    const most = EntitiesStatus.max_for(scene.mobs.kind[i], .burn);
    if (!scene.statuses.inflict(i, .burn, most, stacks)) return;
    const middle = scene.mobs.middle(i);
    scene.parts.burst(.flame, middle, 4, 6, 0.8, 1.2);
    scene.play_at(.ignite, middle[0]);
}
