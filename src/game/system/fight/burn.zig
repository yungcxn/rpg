//! fire's catch: a mob set alight, the inferno bomb's blast where it lands (weapon/Fire.zig)

const Scene = @import("../Scene.zig");
const fixed = @import("engine:fixed.zig");
const fight_hit = @import("hit.zig");
const Juice = @import("../../fx/Juice.zig");
const Status = @import("../../entity/Status.zig");
const Mobs = @import("../../entity/Mobs.zig");
const class = @import("../../fight/class.zig");
const system_world_cloud = @import("../world/cloud.zig");

pub const bomb_radius = fixed.sub(40);
pub const bomb_stacks = 2;
const bomb_embers = 8;

/// the bomb comes down: every mob left standing in the blast burns two stacks
pub fn blast(scene: Scene, at: @Vector(2, i32), damage: u16) void {
    const poise = class.spec(.fire, .charged).poise;
    scene.ring.start(at, .fire);
    scene.parts.burst(.flame, at, 2, 24, 2.0, 2.4);
    scene.parts.burst(.ember, at, 2, bomb_embers, 1.2, 1.2);
    scene.parts.burst(.spark, at, 2, 12, 2.0, 1.6);
    scene.parts.burst(.clod, at, 1, 8, 1.6, 1.4);
    const smoke = system_world_cloud.arc_smoke * 3;
    system_world_cloud.puff(scene.clouds, .smoke, fixed.to_float(at), smoke);
    scene.play_at(.inferno_blast, at[0]);
    scene.juice.shake = @max(scene.juice.shake, Juice.leap_shake_charged + 3);
    scene.juice.impact = fight_hit.impact_ticks;
    ignite_all(
        scene,
        fight_hit.burst_at(scene, at, bomb_radius, damage, poise, .clank),
        bomb_stacks,
    );
}

fn ignite_all(scene: Scene, standing: Mobs.Set, stacks: u3) void {
    for (0..scene.mobs.n) |i| {
        if (standing.isSet(i)) ignite(scene, i, stacks);
    }
}

/// none on an immune mob
pub fn ignite(scene: Scene, i: usize, stacks: u3) void {
    if (kindle(scene, i, stacks)) scene.play_at(.ignite, scene.mobs.middle(i)[0]);
}

/// as ignite, unheard: what lit it has a sound of its own; true: it burns
pub fn kindle(scene: Scene, i: usize, stacks: u3) bool {
    if (!scene.mobs.alive(i)) return false;
    const most = Status.max_for(scene.mobs.kind[i], .burn);
    if (most == 0) return false;
    const ticks = Status.lasts(scene.mobs.kind[i], .burn, Status.rules.get(.burn).ticks);
    for (0..stacks) |_| scene.statuses.add(.mob(i), .burn, ticks, most);
    const middle = scene.mobs.middle(i);
    scene.parts.burst(.flame, middle, 4, 6, 0.8, 1.2);
    return true;
}
