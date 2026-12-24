//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const Scene = @import("../Scene.zig");
const game_overworld = @import("../../overworld.zig");
const interact = @import("../world/interact.zig");
const system_fx_particle = @import("../fx/particle.zig");
const grip = @import("grip.zig");
const decoy = @import("../../entity/mob/decoy.zig");
const recipe = @import("recipe");
const Carry = @import("../../player/Carry.zig");
const game_item = @import("../../item.zig");
const fixed = @import("engine:fixed.zig");

// subpixels a tick (and a tick for the gravity); a release at the mouth starts low: the steeper
// lift keeps the old 77 px range
pub const throw_speed = fixed.sub(3.2);
pub const throw_lift = fixed.sub(1.28);
pub const release_height = fixed.sub(4.0);
pub const throw_gravity = fixed.sub(0.12);
const drop_reach = fixed.sub(10);
// a drop lies at its sprite's corner, its middle this far in
const drop_middle_px = 8;
const apple_every_bush = 4;
const apple_every_pot = 3;

pub fn lift(scene: Scene, i: usize) void {
    remove_object(scene, i);
    scene.carrying.held = @intCast(i);
    scene.carrying.hold = .{ .lift = Carry.lift_ticks };
    scene.sounds.insert(.lift);
}

pub fn step(scene: Scene) void {
    scene.carrying.hold.lift -|= 1;
    scene.carrying.hold.throw -|= 1;
    step_shot(scene);
    grip.step(scene);
}

pub fn object_in_reach(scene: Scene) ?usize {
    const ahead = interact.reach_px(scene.player);
    for (game_overworld.built.obj_pos, game_overworld.built.obj_kind, 0..) |spot, kind, i| {
        if (scene.progress.gone.isSet(i) or !kind.liftable()) continue;
        if (interact.on_tile(ahead, spot)) return i;
    }
    return null;
}

pub fn remove_object(scene: Scene, i: usize) void {
    scene.progress.gone.set(i);
    const tile = game_overworld.tile_index(game_overworld.built.obj_pos[i]);
    scene.solid.setValue(tile, game_overworld.grids.solid.isSet(tile));
}

pub fn throw(scene: Scene) void {
    const i = scene.carrying.held.?;
    scene.carrying.held = null;
    scene.carrying.hold = .{ .throw = Carry.throw_ticks };
    const from = scene.player.feet_middle();
    scene.carrying.shot = .{
        .obj = i,
        .pos = from,
        .vel = scene.player.dir.way() * @as(@Vector(2, i32), @splat(throw_speed)),
        .z = release_height,
        .vz = throw_lift,
    };
    scene.sounds.insert(.throw);
}

pub fn collect_drops(scene: Scene) void {
    const mid = scene.player.feet_middle();
    for (&scene.carrying.drops.items) |*drop| if (drop.alive) {
        const drop_middle = drop.pos + fixed.from_px(@splat(drop_middle_px));
        const picked = fixed.within(drop_middle, mid, drop_reach) and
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
    const at = shot.pos;
    const from = scene.player.feet_middle();
    for (0..scene.mobs.n) |mob| if (decoy.catches(
        scene.mobs,
        mob,
        shot.pos,
        from,
    ) != null) {
        scene.play_at(.pigeon_catch, shot.pos[0]);
        scene.carrying.shot = null;
        return;
    };
    if (shot.z > 0 and !scene.solid.isSet(game_overworld.tile_index(fixed.px(shot.pos)))) return;
    const kind = game_overworld.built.obj_kind[shot.obj];
    scene.parts.burst(.shard, at, 1, 6, 1, 1.2);
    scene.parts.burst(.dust, at, 1, 3, 0.4, 0.2);
    const landed: recipe.Id = if (kind == .rock) .thud else .shatter;
    scene.play_at(landed, shot.pos[0]);
    const apple_at = shot.pos - fixed.from_px(@splat(drop_middle_px));
    if (kind == .pot and shot.obj % apple_every_pot == 0) spawn_drop(scene, apple_at, .apple);
    scene.carrying.shot = null;
}

/// an item dropped with its sprite's corner at `at` subpixels
pub fn spawn_drop(scene: Scene, at: @Vector(2, i32), id: game_item.Id) void {
    const slot = scene.carrying.drops.take_free() orelse return;
    slot.* = .{ .pos = at, .item = id, .alive = true };
}

pub fn cut_bush(scene: Scene, i: usize) void {
    const spot = game_overworld.built.obj_pos[i];
    remove_object(scene, i);
    system_fx_particle.bush_bits(scene.parts, spot);
    scene.hit_cue(.rustle, scene.kit().hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(scene, fixed.from_px(spot), .apple);
}

pub fn cut_bush_ahead(scene: Scene) void {
    const ahead = interact.reach_px(scene.player);
    for (game_overworld.built.obj_pos, game_overworld.built.obj_kind, 0..) |spot, kind, i| {
        const passed = kind != .bush or scene.progress.gone.isSet(i) or
            !interact.on_tile(ahead, spot);
        if (passed) continue;
        cut_bush(scene, i);
    }
}
