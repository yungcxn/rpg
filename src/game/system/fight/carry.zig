//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const Scene = @import("../Scene.zig");
const overworld = @import("../../overworld.zig");
const world_interact = @import("../world/interact.zig");
const fx_particle = @import("../fx/particle.zig");
const grip = @import("grip.zig");
const entity_mob_decoy = @import("../../entity/mob/decoy.zig");
const recipe = @import("recipe");
const PlayerCarry = @import("../../player/Carry.zig");
const item = @import("../../item.zig");
const engine_fixed = @import("engine:fixed.zig");

// subpixels a tick (and a tick for the gravity); a release at the mouth starts low: the steeper
// lift keeps the old 77 px range
const throw_speed = engine_fixed.sub(3.2);
pub const throw_lift = engine_fixed.sub(1.28);
pub const release_height = engine_fixed.sub(4.0);
pub const throw_gravity = engine_fixed.sub(0.12);
const drop_reach = engine_fixed.sub(10);
// a drop lies at its sprite's corner, its middle this far in
const drop_middle_px = 8;
const apple_every_bush = 4;
const apple_every_pot = 3;

pub fn lift(scene: Scene, i: usize) void {
    remove_object(scene, i);
    scene.carrying.held = @intCast(i);
    scene.carrying.hold = .{ .lift = PlayerCarry.lift_ticks };
    scene.sounds.insert(.lift);
}

pub fn step(scene: Scene) void {
    scene.carrying.hold.lift -|= 1;
    scene.carrying.hold.throw -|= 1;
    step_shot(scene);
    grip.step(scene);
}

pub fn object_in_reach(scene: Scene) ?usize {
    const ahead = world_interact.reach_px(scene.player);
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |spot, kind, i| {
        if (scene.progress.gone.isSet(i) or !kind.liftable()) continue;
        if (world_interact.on_tile(ahead, spot)) return i;
    }
    return null;
}

pub fn remove_object(scene: Scene, i: usize) void {
    scene.progress.gone.set(i);
    const tile = overworld.tile_index(overworld.baked.obj_pos[i]);
    scene.solid[tile] = overworld.baked.solid[tile];
}

pub fn throw(scene: Scene) void {
    const i = scene.carrying.held.?;
    scene.carrying.held = null;
    scene.carrying.hold = .{ .throw = PlayerCarry.throw_ticks };
    const from = scene.player.feet_middle();
    scene.carrying.shot = .{
        .obj = i,
        .pos = from,
        .vel = scene.player.dir.way() * @as(engine_fixed.Vec, @splat(throw_speed)),
        .z = release_height,
        .vz = throw_lift,
    };
    scene.sounds.insert(.throw);
}

pub fn collect_drops(scene: Scene) void {
    const mid = scene.player.feet_middle();
    for (&scene.carrying.drops.items) |*drop| if (drop.alive) {
        const drop_middle = drop.pos + engine_fixed.from_px(@splat(drop_middle_px));
        const picked = engine_fixed.within(drop_middle, mid, drop_reach) and
            scene.inventory.add(drop.item, 1);
        if (picked) {
            drop.alive = false;
            scene.sounds.insert(.pickup);
        }
    };
}

fn step_shot(scene: Scene) void {
    var shot = &(scene.carrying.shot orelse return);
    shot.pos = shot.pos + shot.vel;
    shot.z += shot.vz;
    shot.vz -= throw_gravity;
    const at = engine_fixed.to_float(shot.pos);
    const from = scene.player.feet_middle();
    for (0..scene.mobs.n) |mob| if (entity_mob_decoy.catches(
        scene.mobs,
        mob,
        shot.pos,
        from,
    ) != null) {
        scene.play_at(.pigeon_catch, shot.pos[0]);
        scene.carrying.shot = null;
        return;
    };
    if (shot.z > 0 and !scene.solid[overworld.tile_index(engine_fixed.px(shot.pos))]) return;
    const kind = overworld.baked.obj_kind[shot.obj];
    scene.parts.burst(.shard, at, 1, 6, 1, 1.2);
    scene.parts.burst(.dust, at, 1, 3, 0.4, 0.2);
    const landed: recipe.Id = if (kind == .rock) .thud else .shatter;
    scene.play_at(landed, shot.pos[0]);
    const apple_at = shot.pos - engine_fixed.from_px(@splat(drop_middle_px));
    if (kind == .pot and shot.obj % apple_every_pot == 0) spawn_drop(scene, apple_at, .apple);
    scene.carrying.shot = null;
}

/// an item dropped with its sprite's corner at `at` subpixels
pub fn spawn_drop(scene: Scene, at: engine_fixed.Vec, id: item.Id) void {
    const slot = scene.carrying.drops.take_free() orelse return;
    slot.* = .{ .pos = at, .item = id, .alive = true };
}

pub fn cut_bush(scene: Scene, i: usize) void {
    const spot = overworld.baked.obj_pos[i];
    remove_object(scene, i);
    fx_particle.bush_bits(scene.parts, spot);
    scene.hit_cue(.rustle, scene.kit().hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(scene, engine_fixed.from_px(spot), .apple);
}

pub fn cut_bush_ahead(scene: Scene) void {
    const ahead = world_interact.reach_px(scene.player);
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |spot, kind, i| {
        const passed = kind != .bush or scene.progress.gone.isSet(i) or
            !world_interact.on_tile(ahead, spot);
        if (passed) continue;
        cut_bush(scene, i);
    }
}
