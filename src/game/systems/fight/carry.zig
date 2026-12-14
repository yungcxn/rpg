//! lifting, throwing and dropping: the carried object, shots in flight, drops, the gripped player

const Scene = @import("Scene.zig");
const overworld = @import("../../world/overworld.zig");
const interact = @import("../world/interact.zig");
const particles = @import("../fx/particles.zig");
const Grip = @import("Grip.zig");
const decoy = @import("../../entities/mobs/decoy.zig");
const recipes = @import("recipes");
const items = @import("../../items.zig");
const engine = @import("engine");

pub const Shot = struct {
    obj: usize,
    pos: @Vector(2, f32),
    vel: @Vector(2, f32),
    z: f32,
    vz: f32,
};

pub const Drop = struct {
    pos: @Vector(2, f32) = .{ 0, 0 },
    item: items.Id = .apple,
    alive: bool = false,

    pub fn live(self: Drop) bool {
        return self.alive;
    }
};
pub const max_drops = 8;
const throw_speed = 3.2;
// a release at the mouth starts low: the steeper lift keeps the old 77 px range
pub const throw_lift = 1.28;
pub const release_height = 4.0;
pub const throw_gravity = 0.12;
const drop_reach = 10;
pub const lift_ticks = 16;
pub const throw_ticks = 12;
const apple_every_bush = 4;
const apple_every_pot = 3;

pub const Hold = struct { lift: u8 = 0, throw: u8 = 0 };

/// the player's carrying: the object in the hands, the one thrown, the lift and throw poses, the
/// apples lying about
pub const State = struct {
    held: ?usize = null,
    shot: ?Shot = null,
    hold: Hold = .{},
    drops: @import("engine").Pool(Drop, max_drops) = .{},
};

pub fn lift(scene: Scene, i: usize) void {
    remove_object(scene, i);
    scene.carrying.held = i;
    scene.carrying.hold = .{ .lift = lift_ticks };
    scene.sounds.insert(.lift);
}

pub fn step(scene: Scene) void {
    scene.carrying.hold.lift -|= 1;
    scene.carrying.hold.throw -|= 1;
    step_shot(scene);
    Grip.step(scene);
}

pub fn object_in_reach(scene: Scene) ?usize {
    const ahead = interact.feet_and_reach(scene.player)[1];
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |spot, kind, i| {
        if (scene.progress.gone.isSet(i) or !kind.liftable()) continue;
        if (interact.in_tile(ahead, spot)) return i;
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
    scene.carrying.hold = .{ .throw = throw_ticks };
    const at = interact.feet_and_reach(scene.player);
    const dir = @Vector(2, f32){
        (at[1][0] - at[0][0]) / interact.talk_reach_px,
        (at[1][1] - at[0][1]) / interact.talk_reach_px,
    };
    scene.carrying.shot = .{
        .obj = i,
        .pos = at[0],
        .vel = .{ dir[0] * throw_speed, dir[1] * throw_speed },
        .z = release_height,
        .vz = throw_lift,
    };
    scene.sounds.insert(.throw);
}

pub fn collect_drops(scene: Scene) void {
    const mid = scene.player.feet_middle();
    for (&scene.carrying.drops.items) |*drop| if (drop.alive) {
        const drop_middle = drop.pos + @as(@Vector(2, f32), @splat(8));
        const picked = engine.vecmath.near(drop_middle, mid, drop_reach) and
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
    const from = scene.player.feet_middle();
    for (0..scene.mobs.n) |mob| if (decoy.catches(scene.mobs, mob, shot.pos, from) != null) {
        scene.play_at(.pigeon_catch, shot.pos[0]);
        scene.carrying.shot = null;
        return;
    };
    if (shot.z > 0 and !scene.solid[overworld.tile_index(shot.pos)]) return;
    const kind = overworld.baked.obj_kind[shot.obj];
    scene.parts.burst(.shard, shot.pos, 1, 6, 1, 1.2);
    scene.parts.burst(.dust, shot.pos, 1, 3, 0.4, 0.2);
    const landed: recipes.Id = if (kind == .rock) .thud else .shatter;
    scene.play_at(landed, shot.pos[0]);
    const apple_at = @Vector(2, f32){ shot.pos[0] - 8, shot.pos[1] - 8 };
    if (kind == .pot and shot.obj % apple_every_pot == 0) spawn_drop(scene, apple_at, .apple);
    scene.carrying.shot = null;
}

pub fn spawn_drop(scene: Scene, at: @Vector(2, f32), item: items.Id) void {
    const slot = scene.carrying.drops.take_free() orelse return;
    slot.* = .{ .pos = at, .item = item, .alive = true };
}

pub fn cut_bush(scene: Scene, i: usize) void {
    const spot = overworld.baked.obj_pos[i];
    remove_object(scene, i);
    particles.bush_bits(scene.parts, spot);
    scene.hit_cue(.rustle, scene.kit().hit.get(.bush), 0);
    if (i % apple_every_bush == 0) spawn_drop(scene, spot, .apple);
}

pub fn cut_bush_ahead(scene: Scene) void {
    const ahead = interact.feet_and_reach(scene.player)[1];
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |spot, kind, i| {
        const passed = kind != .bush or scene.progress.gone.isSet(i) or
            !interact.in_tile(ahead, spot);
        if (passed) continue;
        cut_bush(scene, i);
    }
}
