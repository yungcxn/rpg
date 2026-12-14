//! shots in the run: launched with their sound, flying, striking mobs, the dummy and the player

const std = @import("std");
const world_overworld = @import("../../world/overworld.zig");
const Game = @import("../../Game.zig");
const Scene = @import("Scene.zig");
const hurt = @import("hurt.zig");
const hits = @import("hits.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const EntitiesShots = @import("../../entities/Shots.zig");

// sparks the thrown blade strikes off a wall
const wall_sparks = 4;
const art_burn = 1;

/// a shot from the player or a mob, with its launch sound
pub fn shoot(
    scene: Scene,
    kind: EntitiesShots.Kind,
    side: EntitiesShots.Side,
    at: @Vector(2, f32),
    dir: @Vector(2, f32),
    damage: u16,
) void {
    scene.shots.spawn(kind, side, at, dir, damage);
    const launch = EntitiesShots.specs.get(kind).launch orelse return;
    switch (side) {
        .player => scene.sounds.insert(launch),
        .mob => scene.play_at(launch, at[0]),
    }
}

/// one tick: shots fly, trail, hit; a stopped shot bursts where it ends
pub fn step(scene: Scene) void {
    const shots = scene.shots;
    shots.fly();

    if (scene.tick % 2 == 0) for (0..shots.n) |i| {
        const spec = EntitiesShots.specs.get(shots.kind[i]);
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
        const spec = EntitiesShots.specs.get(shots.kind[i]);
        const at = shots.pos[i];
        const ground = @Vector(2, f32){ at[0], at[1] + spec.up };
        if (spec.blast) {
            const damage = shots.damage[i];
            shots.kill(i);
            scrolls_fire.blast(scene, ground, damage);
            continue;
        }
        scene.parts.burst(spec.trail, ground, spec.glow_z, 8, 1.2, 0);
        scene.parts.burst(spec.shards, ground, spec.glow_z, 3, 1, 0.8);
        if (spec.hit) |sound| scene.play_at(sound, at[0]);
        shots.kill(i);
    }
}

/// what a shot hits; true when it stops
fn strike(scene: Scene, i: usize) bool {
    const shots = scene.shots;
    const spec = EntitiesShots.specs.get(shots.kind[i]);
    const bounds = shots.box(i);
    if (spec.cloud) {
        settle(scene, i, spec);
        return false;
    }
    if (spec.blast) {
        if (shots.age[i] + 1 >= spec.speeds.len) return true;
        const solid = scene.solid;
        if (world_overworld_grid.Tiles.first_solid_in(solid, shots.core(i)) != null) return true;
        return target(scene, bounds, shots.struck[i]) != null;
    }
    if (spec.home.len > 0) {
        strike_returning(scene, i, spec);
        return false;
    }
    if (world_overworld_grid.Tiles.first_solid_in(scene.solid, shots.core(i)) != null) return true;
    if (shots.side[i] == .mob) return strike_player(scene, i, spec);

    while (target(scene, bounds, shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!hits.hit_object(scene, object) or spec.pierce == 0) return true;
                continue;
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                hits.hit_dummy(scene, side, shots.damage[i], .light);
                shots.struck[i].set(EntitiesShots.dummy_bit);
            },
            .mob => |mob| {
                const damage = shots.damage[i];
                const from = shots.back(i);
                _ = hits.hit_mob(scene, mob, .light, damage, spec.poise, from, spec.hit.?);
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
fn strike_returning(scene: Scene, i: usize, spec: EntitiesShots.Spec) void {
    const shots = scene.shots;
    const out = shots.age[i] < spec.speeds.len;
    if (out and world_overworld_grid.Tiles.first_solid_in(scene.solid, shots.core(i)) != null) {
        shots.rest(i);
        const ground = shots.pos[i] + @Vector(2, f32){ 0, spec.up };
        scene.parts.burst(spec.shards, ground, spec.glow_z, wall_sparks, 1, 0.8);
        scene.play_at(.glowy_wall, ground[0]);
        return;
    }
    if (!out and !shots.homing(i)) return;

    const weight: fight_combat.Weight = if (out) spec.weight else .light;
    const damage = if (out) shots.damage[i] else shots.damage[i] / EntitiesShots.home_share;
    while (target(scene, shots.box(i), shots.struck[i])) |body| {
        switch (body) {
            .object => |object| {
                if (!out) return;
                _ = hits.hit_object(scene, object);
            },
            .dummy => {
                const side: i8 = if (shots.dir[i][0] < 0) -1 else 1;
                hits.hit_dummy(scene, side, damage, weight);
                shots.struck[i].set(EntitiesShots.dummy_bit);
            },
            .mob => |mob| {
                const bite: recipes.Id = if (out) .glowy_stick else spec.hit.?;
                _ = hits.hit_mob(scene, mob, weight, damage, spec.poise, shots.back(i), bite);
                shots.struck[i].set(mob);
                // Glowy's level 3: what the thrown blade strikes burns
                if (scene.skilltree.has_class_art(.glowy)) {
                    scrolls_fire.ignite(scene, mob, art_burn);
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
fn strike_player(scene: Scene, i: usize, spec: EntitiesShots.Spec) bool {
    const shots = scene.shots;
    const bounds = shots.box(i);
    const ground = [4]f32{ bounds[0], bounds[1] + spec.up, bounds[2], bounds[3] };
    if (!engine.vecmath.overlaps(ground, scene.player.feet())) return false;
    if (!hurt.open(scene)) return false;

    hurt.by_mob(scene, shots.damage[i], shots.back(i));
    if (spec.status) |status| scene.statuses.add(.player, status.kind, status.ticks, status.max);
    return true;
}

/// whether the mob took the status (an immune one does not)
fn inflict(scene: Scene, mob: usize, spec: EntitiesShots.Spec) bool {
    const status = spec.status orelse return false;
    if (!scene.mobs.alive(mob)) return false;
    const most = EntitiesStatus.max_of(scene.mobs.kind[mob], status.kind, status.max);
    scene.statuses.add(.mob(mob), status.kind, status.ticks, most);
    return most > 0;
}

// a cloud over mobs: each takes its status once, heard as it settles; the dummy and
// objects are passed by
fn settle(scene: Scene, i: usize, spec: EntitiesShots.Spec) void {
    const shots = scene.shots;
    const area = shots.box(i);
    for (0..scene.mobs.n) |mob| {
        if (shots.struck[i].isSet(mob) or !scene.mobs.alive(mob)) continue;
        if (!engine.vecmath.overlaps(area, scene.mobs.body_of(mob))) continue;
        shots.struck[i].set(mob);
        if (!inflict(scene, mob, spec)) continue;
        if (spec.hit) |sound| scene.play_at(sound, scene.mobs.middle(mob)[0]);
    }
}

/// the first body in `area` the shot has not hit yet: the dummy, a mob, a standing object
pub fn target(scene: Scene, area: [4]f32, struck: EntitiesShots.Struck) ?hits.Target {
    const on_dummy = !struck.isSet(EntitiesShots.dummy_bit) and
        engine.vecmath.overlaps(area, EntitiesDummy.body(world_overworld.baked.dummy));
    if (on_dummy) return .dummy;

    for (0..scene.mobs.n) |mob| {
        if (struck.isSet(mob) or !scene.mobs.alive(mob)) continue;
        const meets = engine.vecmath.overlaps(area, scene.mobs.body_of(mob));
        if (meets) return .{ .mob = @intCast(mob) };
    }
    for (world_overworld.baked.obj_pos, 0..) |spot, object| {
        if (scene.progress.gone.isSet(object)) continue;
        if (engine.vecmath.overlaps(area, hits.object_box(spot))) {
            return .{ .object = @intCast(object) };
        }
    }
    return null;
}

const t = std.testing;

const test_util = @import("../test_util.zig");
const recipes = @import("recipes");
const engine = @import("engine");
const scrolls_fire = @import("../scrolls/fire.zig");
const world_overworld_grid = @import("../../world/overworld/grid.zig");
const fight_combat = @import("../../fight/combat.zig");

fn two_grazers(game: *Game) @Vector(2, f32) {
    const mob_at = test_util.mob_target(game, 70);
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(game, 1);
    game.mobs.pos[1] = .{ game.mobs.pos[0][0] + 24, game.mobs.pos[0][1] };
    return mob_at;
}

test "shots: the moon slash passes two mobs, hits each once and slows them" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.moon, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
    for (0..EntitiesShots.specs.get(.moon).speeds.len) |_| step(game.make_scene());
    for (0..2) |mob| {
        try t.expectEqual(hp - 10, game.mobs.hp[mob]);
        const most = EntitiesStatus.max_for(game.mobs.kind[mob], .slow);
        try t.expectEqual(@min(most, 1), game.statuses.stacks(.mob(mob), .slow));
    }
}

test "shots: the mist hisses as it slows a mob, never over one immune to it" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    game.mobs.kind[1] = .kite;
    try t.expectEqual(0, EntitiesStatus.max_for(.kite, .slow));
    game.shots.spawn(.mist, .player, game.mobs.middle(1), .{ 1, 0 }, 0);
    step(game.make_scene());
    try t.expect(!game.sounds.contains(.mist_hiss));

    game.shots.spawn(.mist, .player, mob_at, .{ 1, 0 }, 0);
    step(game.make_scene());
    try t.expect(game.sounds.contains(.mist_hiss));
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .slow));
}

test "shots: a fireball stops at the first mob" {
    var game = Game.init_plain();
    const mob_at = two_grazers(&game);
    const hp = game.mobs.hp[0];
    game.shots.spawn(.fire_ball, .player, .{ mob_at[0] - 40, mob_at[1] }, .{ 1, 0 }, 10);
    for (0..EntitiesShots.specs.get(.fire_ball).speeds.len) |_| step(game.make_scene());
    try t.expectEqual(hp - 10, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: a mob's shot hurts the player, not while the player is spared" {
    var game = Game.init_plain();
    const feet = game.player.feet_middle();
    const up = EntitiesShots.specs.get(.fire_ball).up;
    const health = game.vitals.health;
    game.vitals.hurt_cool = 60_000;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| step(game.make_scene());
    try t.expectEqual(health, game.vitals.health);
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.vitals.hurt_cool = 0;
    game.shots.n = 0;
    game.shots.spawn(.fire_ball, .mob, .{ feet[0] - 20, feet[1] - up }, .{ 1, 0 }, 20);
    for (0..12) |_| step(game.make_scene());
    try t.expectEqual(health - 20, game.vitals.health);
    try t.expectEqual(@as(usize, 0), game.shots.n);
}

test "shots: fuzz, a live shot's bodies hit and its pierce left always sum to its kind's pierce" {
    var game = Game.init_plain();
    var prng = std.Random.DefaultPrng.init(0x5407);
    const random = prng.random();
    const around = game.player.feet_middle();
    for (0..game.mobs.n) |mob| {
        test_util.still(&game, mob);
        const dx = random.float(f32) * 120 - 60;
        const dy = random.float(f32) * 80 - 40;
        game.mobs.pos[mob] = .{ around[0] + dx, around[1] + dy };
    }

    const kinds = std.enums.values(EntitiesShots.Kind);
    for (0..400) |tick| {
        if (tick % 3 == 0) {
            const angle = random.float(f32) * std.math.tau;
            const at = @Vector(2, f32){ around[0] + random.float(f32) * 40 - 20, around[1] - 10 };
            const kind = kinds[random.uintLessThan(usize, kinds.len)];
            game.shots.spawn(kind, .player, at, .{ @cos(angle), @sin(angle) }, 10);
        }
        step(game.make_scene());
        for (0..game.shots.n) |i| {
            const spec = EntitiesShots.specs.get(game.shots.kind[i]);
            if (spec.cloud or spec.home.len > 0) continue;
            const bodies = game.shots.struck[i].count();
            try t.expectEqual(spec.pierce, bodies + game.shots.pierce[i]);
        }
    }
}

test "shots: a wall beside the crescent's line lets it pass, a wall on the line stops it" {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.n = 0;
    const tile = engine.layout.tile_px;
    const row = 20;
    const ground_y = row * tile + tile / 2;
    const up = EntitiesShots.specs.get(.moon).up;
    const above = world_overworld.tile_index(.{ 10 * tile, (row - 1) * tile });
    game.solid[above] = true;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| step(game.make_scene());
    try t.expectEqual(@as(usize, 1), game.shots.n);

    game.solid[world_overworld.tile_index(.{ 10 * tile, row * tile })] = true;
    game.shots.n = 0;
    game.shots.spawn(.moon, .player, .{ 7 * tile, ground_y - up }, .{ 1, 0 }, 10);
    for (0..40) |_| step(game.make_scene());
    try t.expectEqual(@as(usize, 0), game.shots.n);
}
