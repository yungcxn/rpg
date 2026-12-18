//! shots in the run: launched with their sound, flying, striking mobs, the dummy and the player

const overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const hit = @import("hit.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const EntityStatus = @import("../../entity/Status.zig");
const EntityShots = @import("../../entity/Shots.zig");
const recipe = @import("recipe");
const engine_vecmath = @import("engine:vecmath.zig");
const burn = @import("burn.zig");
const world_grid = @import("../../world/grid.zig");
const fight_combat = @import("../../fight/combat.zig");

// sparks the thrown blade strikes off a wall
const wall_sparks = 4;
const art_burn = 1;

/// a shot from the player or a mob, with its launch sound
pub fn shoot(
    scene: Scene,
    kind: EntityShots.Kind,
    side: EntityShots.Side,
    at: @Vector(2, f32),
    dir: @Vector(2, f32),
    damage: u16,
) void {
    scene.shots.spawn(kind, side, at, dir, damage);
    const launch = EntityShots.specs.getPtrConst(kind).launch orelse return;
    switch (side) {
        .player => scene.sounds.insert(launch),
        .mob => scene.play_at(launch, at[0]),
    }
}

/// a stopped shot bursts where it ends
pub fn step(scene: Scene) void {
    const shots = scene.shots;
    shots.fly();

    if (scene.tick % 2 == 0) for (0..shots.n) |i| {
        const spec = EntityShots.specs.getPtrConst(shots.kind[i]);
        if (spec.cloud) continue;
        const parts = scene.parts;
        const velocity = [3]f32{
            parts.range(-0.2, 0.2),
            parts.range(-0.1, 0.1),
            parts.range(-0.1, 0.1),
        };
        const ground = [2]f32{ shots.pos[i][0], shots.pos[i][1] + spec.up };
        parts.emit(spec.trail, ground, spec.glow_z, velocity);
    };

    var i: usize = 0;
    while (i < shots.n) {
        if (!strike(scene, i)) {
            i += 1;
            continue;
        }
        const spec = EntityShots.specs.getPtrConst(shots.kind[i]);
        const at = shots.pos[i];
        const ground = @Vector(2, f32){ at[0], at[1] + spec.up };
        if (spec.blast) {
            const damage = shots.damage[i];
            shots.kill(i);
            burn.blast(scene, ground, damage);
            continue;
        }
        scene.parts.burst(spec.trail, ground, spec.glow_z, 8, 1.2, 0);
        scene.parts.burst(spec.shards, ground, spec.glow_z, 3, 1, 0.8);
        if (spec.impact) |pop| scene.parts.emit(pop, ground, spec.glow_z, .{ 0, 0, 0 });
        if (spec.hit) |sound| scene.play_at(sound, at[0]);
        shots.kill(i);
    }
}

/// what a shot hits; true when it stops
fn strike(scene: Scene, i: usize) bool {
    const shots = scene.shots;
    const spec = EntityShots.specs.getPtrConst(shots.kind[i]);
    const bounds = shots.box(i);
    if (spec.cloud) {
        settle(scene, i, spec);
        return false;
    }
    if (spec.blast) {
        if (shots.age[i] + 1 >= spec.speeds.len) return true;
        const solid = scene.solid;
        if (world_grid.Tiles.first_solid_in(solid, shots.core(i)) != null) return true;
        return target(scene, bounds, shots.struck[i]) != null;
    }
    if (spec.home.len > 0) {
        strike_returning(scene, i, spec);
        return false;
    }
    if (world_grid.Tiles.first_solid_in(scene.solid, shots.core(i)) != null) return true;
    if (shots.side[i] == .mob) return strike_player(scene, i, spec);

    while (target(scene, bounds, shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!hit.hit_object(scene, object) or spec.pierce == 0) return true;
                continue;
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                hit.hit_dummy(scene, side, shots.damage[i], spec.weight);
                shots.struck[i].set(EntityShots.dummy_bit);
            },
            .mob => |mob| {
                const damage = shots.damage[i];
                const from = shots.back(i);
                _ = hit.hit_mob(scene, mob, spec.weight, damage, spec.poise, from, spec.hit.?);
                if (spec.shove > 0) scene.mobs.pull(mob, from, -spec.shove);
                _ = inflict(scene, mob, spec);
                shots.struck[i].set(mob);
            },
        }
        if (shots.pierce[i] == 0) return true;
        shots.pierce[i] -= 1;
    }
    return false;
}

// going out the first body or wall stops it (it rests there), a heavy blow; homing it passes
// walls and objects and strikes each body once, a light blow at a share of the damage
fn strike_returning(scene: Scene, i: usize, spec: *const EntityShots.Spec) void {
    const shots = scene.shots;
    const out = shots.age[i] < spec.speeds.len;
    if (out and world_grid.Tiles.first_solid_in(scene.solid, shots.core(i)) != null) {
        shots.rest(i);
        const ground = shots.pos[i] + @Vector(2, f32){ 0, spec.up };
        scene.parts.burst(spec.shards, ground, spec.glow_z, wall_sparks, 1, 0.8);
        scene.play_at(.glowy_wall, ground[0]);
        return;
    }
    if (!out and !shots.homing(i)) return;

    const weight: fight_combat.Weight = if (out) spec.weight else .light;
    const damage = if (out) shots.damage[i] else shots.damage[i] / EntityShots.home_share;
    while (target(scene, shots.box(i), shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!out) return;
                _ = hit.hit_object(scene, object);
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                hit.hit_dummy(scene, side, damage, weight);
                shots.struck[i].set(EntityShots.dummy_bit);
            },
            .mob => |mob| {
                const bite: recipe.Id = if (out) .glowy_stick else spec.hit.?;
                _ = hit.hit_mob(scene, mob, weight, damage, spec.poise, shots.back(i), bite);
                shots.struck[i].set(mob);
                // Glowy's level 3: what the thrown blade strikes burns
                if (scene.skilltree.has_class_art(.glowy)) {
                    burn.ignite(scene, mob, art_burn);
                }
            },
        }
        if (out) {
            shots.rest(i);
            return;
        }
    }
}

// a mob's shot hits the player's feet under it; a roll lets it pass
fn strike_player(scene: Scene, i: usize, spec: *const EntityShots.Spec) bool {
    const shots = scene.shots;
    const bounds = shots.box(i);
    const ground = [4]f32{ bounds[0], bounds[1] + spec.up, bounds[2], bounds[3] };
    if (!engine_vecmath.overlaps(ground, scene.player.feet())) return false;
    if (!hurt.allowed(scene)) return false;

    hurt.by_mob(scene, shots.damage[i], shots.back(i));
    if (spec.status) |status| scene.statuses.add(.player, status.kind, status.ticks, status.max);
    return true;
}

/// whether the mob took the status (an immune one does not)
fn inflict(scene: Scene, mob: usize, spec: *const EntityShots.Spec) bool {
    const status = spec.status orelse return false;
    if (!scene.mobs.alive(mob)) return false;
    const most = EntityStatus.max_of(scene.mobs.kind[mob], status.kind, status.max);
    scene.statuses.add(.mob(mob), status.kind, status.ticks, most);
    return most > 0;
}

// a cloud over mobs: each takes its status once, heard as it settles; the dummy and
// objects are passed by
fn settle(scene: Scene, i: usize, spec: *const EntityShots.Spec) void {
    const shots = scene.shots;
    const area = shots.box(i);
    for (0..scene.mobs.n) |mob| {
        if (shots.struck[i].isSet(mob) or !scene.mobs.alive(mob)) continue;
        if (!engine_vecmath.overlaps(area, scene.mobs.body_of(mob))) continue;
        shots.struck[i].set(mob);
        if (!inflict(scene, mob, spec)) continue;
        if (spec.hit) |sound| scene.play_at(sound, scene.mobs.middle(mob)[0]);
    }
}

/// the first body in `area` the shot has not hit yet: the dummy, a mob, a standing object
// FIXME perf: every box test walks all of overworld.baked.obj_pos (gone.isSet plus object_box per
//   object): per player shot per tick here (32 shots: ~928 box tests a tick with the mobs),
//   weapon.zig strike (every blade out tick), Boulderhead.zig spike_strike (per rising spike),
//   carry.zig cut_bush_ahead (every roll tick), hit.zig burst_at, Wellchain.zig, carry.zig interact
//   fix: a baked per tile object index ([w * h]u8, 0xff none, 6 KB beside Solid): test only the 3x3
//   tiles under the box, in ascending object index (dummy, mobs, objects keep their order:
//   swing.rang, the first rock); optionally the mob body boxes built once a tick into [16][4]f32
//   gain: 0.5-1 us a tick at 32 shots, ~0.1 us a blade or spike tick; near 0 at typical counts
pub fn target(scene: Scene, area: [4]f32, struck: EntityShots.Struck) ?hit.Target {
    const on_dummy = !struck.isSet(EntityShots.dummy_bit) and
        engine_vecmath.overlaps(area, EntityDummy.body(overworld.baked.dummy));
    if (on_dummy) return .dummy;

    for (0..scene.mobs.n) |mob| {
        if (struck.isSet(mob) or !scene.mobs.alive(mob)) continue;
        const meets = engine_vecmath.overlaps(area, scene.mobs.body_of(mob));
        if (meets) return .{ .mob = @intCast(mob) };
    }
    for (overworld.baked.obj_pos, 0..) |spot, object| {
        if (scene.progress.gone.isSet(object)) continue;
        if (engine_vecmath.overlaps(area, hit.object_box(spot))) {
            return .{ .object = @intCast(object) };
        }
    }
    return null;
}
