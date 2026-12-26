//! shots in the run: launched with their sound, flying, striking mobs, the dummy and the player

const game_overworld = @import("../../overworld.zig");
const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const fight_hit = @import("hit.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Status = @import("../../entity/Status.zig");
const Shots = @import("../../entity/Shots.zig");
const recipe = @import("recipe");
const burn = @import("burn.zig");
const world_grid = @import("../../world/grid.zig");
const combat = @import("../../fight/combat.zig");

// sparks the thrown blade strikes off a wall
const wall_sparks = 4;
const art_burn = 1;
// a lodged arrow's head sinks this far into what stopped it
const lodge_sink = fixed.sub(3);

/// a shot from the player or a mob, with its launch sound
pub fn shoot(
    scene: Scene,
    kind: Shots.Kind,
    side: Shots.Side,
    at: @Vector(2, i32),
    dir: @Vector(2, i32),
    damage: u16,
) void {
    scene.shots.spawn(kind, side, at, dir, damage);
    const launch = Shots.specs.getPtrConst(kind).launch orelse return;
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
        const spec = Shots.specs.getPtrConst(shots.kind[i]);
        if (spec.cloud or shots.lodged(i)) continue;
        const parts = scene.parts;
        const speed = Shots.speed_at(spec, shots.age[i]);
        const along = fixed.px_float(fixed.scale(shots.dir[i], speed)) *
            @as(@Vector(2, f32), @splat(spec.trail_follow));
        const velocity = [3]f32{
            along[0] + parts.range(-0.2, 0.2),
            along[1] + parts.range(-0.1, 0.1),
            parts.range(-0.1, 0.1),
        };
        parts.emit(spec.trail, shots.ground(i), spec.glow_z, velocity);
    };

    var i: usize = 0;
    while (i < shots.n) {
        if (shots.lodged(i)) {
            i += 1;
            continue;
        }
        const stop = strike(scene, i);
        if (stop == .flying) {
            i += 1;
            continue;
        }
        const spec = Shots.specs.getPtrConst(shots.kind[i]);
        const ground_at = shots.ground(i);
        if (spec.blast) {
            const damage = shots.damage[i];
            shots.kill(i);
            burn.blast(scene, ground_at, damage);
            continue;
        }
        const lodging = stop == .wall and spec.lodge > 0;
        if (lodging) {
            scene.parts.burst(spec.shards, ground_at, spec.glow_z, 1, 0.6, 0.5);
        } else {
            const burst = spec.burst orelse spec.trail;
            scene.parts.burst(burst, ground_at, spec.glow_z, 8, 1.2, 0);
            shed(scene, i, spec, ground_at);
        }
        for (spec.impact) |pop| scene.parts.emit(pop, ground_at, spec.glow_z, .{ 0, 0, 0 });
        const heard = if (stop == .wall) spec.wall orelse spec.hit else spec.hit;
        if (heard) |sound| scene.play_at(sound, ground_at[0]);
        if (lodging) {
            shots.lodge(i, lodge_sink);
            i += 1;
            continue;
        }
        shots.kill(i);
    }
}

// its shards all round where it stops, or flung back the way it came off the struck face
fn shed(scene: Scene, i: usize, spec: *const Shots.Spec, at: @Vector(2, i32)) void {
    const parts = scene.parts;
    if (!spec.shards_back) return parts.burst(spec.shards, at, spec.glow_z, spec.shards_n, 1, 0.8);
    const back = fixed.angle_of(-scene.shots.dir[i]);
    parts.spray(spec.shards, at, spec.glow_z, spec.shards_n, back, 1.2, 1.1, 1);
}

const Stop = enum { flying, wall, body };

// a wall, or the zombie's hill, has it
fn walled(scene: Scene, i: usize) bool {
    const shots = scene.shots;
    if (shots.in_mound(i)) return true;
    return world_grid.Tiles.first_solid_in(scene.solid, shots.core(i)) != null;
}

/// what a shot hits, and what stops it
fn strike(scene: Scene, i: usize) Stop {
    const shots = scene.shots;
    const spec = Shots.specs.getPtrConst(shots.kind[i]);
    const bounds = shots.box(i);
    if (spec.cloud) {
        settle(scene, i, spec);
        return .flying;
    }
    if (spec.blast) {
        if (shots.age[i] + 1 >= spec.speeds.len) return .body;
        if (walled(scene, i)) return .wall;
        return if (target(scene, bounds, shots.struck[i]) != null) .body else .flying;
    }
    if (spec.home.len > 0) {
        strike_returning(scene, i, spec);
        return .flying;
    }
    if (walled(scene, i)) return .wall;
    if (shots.side[i] == .mob) return if (strike_player(scene, i, spec)) .body else .flying;

    // an object or the straw dummy holds the shot as a wall does, a mob is a body
    while (target(scene, bounds, shots.struck[i])) |body| {
        const stop: Stop = switch (body) {
            .object => |object| {
                if (!fight_hit.hit_object(scene, object) or spec.pierce == 0) return .wall;
                continue;
            },
            .dummy => blk: {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                fight_hit.hit_dummy(scene, side, shots.damage[i], spec.weight);
                shots.struck[i].set(Shots.dummy_bit);
                break :blk .wall;
            },
            .mob => |mob| blk: {
                const damage = shots.damage[i];
                const from = shots.back(i);
                _ = fight_hit.hit_mob(
                    scene,
                    mob,
                    spec.weight,
                    damage,
                    spec.poise,
                    from,
                    spec.hit.?,
                );
                if (spec.shove > 0) scene.mobs.pull(mob, from, -spec.shove);
                _ = inflict(scene, mob, spec);
                shots.struck[i].set(mob);
                break :blk .body;
            },
        };
        if (shots.pierce[i] == 0) return stop;
        shots.pierce[i] -= 1;
    }
    return .flying;
}

// going out the first body or wall stops it (it rests there), a heavy blow; homing it passes
// walls and objects and strikes each body once, a light blow at a share of the damage
fn strike_returning(scene: Scene, i: usize, spec: *const Shots.Spec) void {
    const shots = scene.shots;
    const out = shots.age[i] < spec.speeds.len;
    if (out and walled(scene, i)) {
        shots.rest(i);
        const ground = shots.ground(i);
        scene.parts.burst(spec.shards, ground, spec.glow_z, wall_sparks, 1, 0.8);
        scene.play_at(.glowy_wall, ground[0]);
        return;
    }
    if (!out and !shots.homing(i)) return;

    const weight: combat.Weight = if (out) spec.weight else .light;
    const damage = if (out) shots.damage[i] else shots.damage[i] / Shots.home_share;
    while (target(scene, shots.box(i), shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!out) return;
                _ = fight_hit.hit_object(scene, object);
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                fight_hit.hit_dummy(scene, side, damage, weight);
                shots.struck[i].set(Shots.dummy_bit);
            },
            .mob => |mob| {
                const bite: recipe.Id = if (out) .glowy_stick else spec.hit.?;
                _ = fight_hit.hit_mob(scene, mob, weight, damage, spec.poise, shots.back(i), bite);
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
fn strike_player(scene: Scene, i: usize, spec: *const Shots.Spec) bool {
    const shots = scene.shots;
    const bounds = shots.box(i);
    const ground = [4]i32{ bounds[0], bounds[1] + spec.up, bounds[2], bounds[3] };
    if (!fixed.overlaps(ground, scene.player.feet())) return false;
    if (!hurt.allowed(scene)) return false;

    const landed = hurt.by_mob(scene, shots.damage[i], shots.back(i), .shot);
    if (!landed) return true;
    if (spec.status) |status| hurt.afflict(scene, status.kind, status.ticks, status.max);
    return true;
}

/// whether the mob took the status (an immune one does not)
fn inflict(scene: Scene, mob: usize, spec: *const Shots.Spec) bool {
    const status = spec.status orelse return false;
    if (!scene.mobs.alive(mob)) return false;
    const most = Status.max_of(scene.mobs.kind[mob], status.kind, status.max);
    const ticks = Status.lasts(scene.mobs.kind[mob], status.kind, status.ticks);
    scene.statuses.add(.mob(mob), status.kind, ticks, most);
    return most > 0;
}

// a cloud over mobs: each takes its status once, heard as it settles; the dummy and
// objects are passed by
fn settle(scene: Scene, i: usize, spec: *const Shots.Spec) void {
    const shots = scene.shots;
    const area = shots.box(i);
    for (0..scene.mobs.n) |mob| {
        if (shots.struck[i].isSet(mob) or !scene.mobs.alive(mob)) continue;
        if (!fixed.overlaps(area, scene.mobs.body_of(mob))) continue;
        shots.struck[i].set(mob);
        if (!inflict(scene, mob, spec)) continue;
        if (spec.hit) |sound| scene.play_at(sound, scene.mobs.middle(mob)[0]);
    }
}

/// the first body in `area` the shot has not hit yet: the dummy, a mob, a standing object
pub fn target(scene: Scene, area: [4]i32, struck: Shots.Struck) ?fight_hit.Target {
    const on_dummy = !struck.isSet(Shots.dummy_bit) and
        fixed.overlaps(area, Dummy.body(game_overworld.built.dummy));
    if (on_dummy) return .dummy;

    for (0..scene.mobs.n) |mob| {
        if (struck.isSet(mob) or !scene.mobs.alive(mob)) continue;
        const meets = fixed.overlaps(area, scene.mobs.body_of(mob));
        if (meets) return .{ .mob = @intCast(mob) };
    }
    for (game_overworld.built.obj_pos, 0..) |spot, object| {
        if (scene.progress.gone.isSet(object)) continue;
        if (fixed.overlaps(area, fight_hit.object_box(spot))) {
            return .{ .object = @intCast(object) };
        }
    }
    return null;
}
