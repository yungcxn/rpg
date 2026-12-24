//! the cobra in play: what she spits stays as pools, they eat who stands in them and her

const fixed = @import("engine:fixed.zig");
const Rng = @import("engine:Rng.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_cobra = @import("../../../entity/mob/cobra.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

/// a pool's look: whole, or once it had her
pub const Pool = enum(u8) { whole, shrunk };

/// who stands in a pool takes a stack each so many ticks
pub const beat = 45;
const poison = Status.rules.get(.poison);
// half of each across and down, px
const pool_half = [_][2]i32{ .{ 17, 7 }, .{ 12, 5 } };
const wreck_half = [2]i32{ 28, 11 };
// she is well on it before it has her
const eats_half = [2]i32{ 14, 8 };
const glob_box: @Vector(2, i32) = .{ 18, 12 };

/// px from her feet to her mouth as she spits, by the way she looks; then how high it is
pub const mouth_out = [2]i32{ 18, 3 };
pub const mouth_up = 28;
const trail_every = 16;
const rags_each = 6;
const rags_last = 9;
/// a rag's looks: three skins, each of them both ways round
const rag_looks = 6;
const rib_looks = 3;

// by the skins gone from her: the bones come nearer
const swells = [_]recipe.Id{ .cobra_swell_1, .cobra_swell_2, .cobra_swell_3, .cobra_swell_4 };
const coils = [_]recipe.Id{ .cobra_coil_1, .cobra_coil_2, .cobra_coil_3, .cobra_coil_4 };
const glides = [_]recipe.Id{ .cobra_glide_1, .cobra_glide_2, .cobra_glide_3, .cobra_glide_4 };
const spits = [_]recipe.Id{ .cobra_spit, .cobra_spit, .cobra_spit_b, .cobra_spit_b };
const climbs_her = [_]recipe.Id{ .cobra_eaten_1, .cobra_eaten_2, .cobra_eaten_3 };
const sheds = [_]recipe.Id{ .cobra_shed_1, .cobra_shed_2, .cobra_shed_3 };
const strikes = [_]recipe.Id{ .cobra_strike, .cobra_strike_b };
const strikes_bare = [_]recipe.Id{ .cobra_strike_bare, .cobra_strike_bare_b };
const splashes = [_]recipe.Id{ .cobra_splash, .cobra_splash_b, .cobra_splash_c };
const gashes = [_]recipe.Id{ .cobra_gash, .cobra_gash_b };
const shivers = [_]recipe.Id{ .cobra_bare, .cobra_bare_b };
const sinkings = [_]recipe.Id{ .cobra_sinks, .cobra_sinks_b };
const glide_every = 28;
const shiver_every = 52;

pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const skins_gone = mobs.shield[i].cracks;
    const thrown = mobs.strike(i).thrown;
    if (event == .windup)
        mob_voice.say(scene, i, if (thrown) swells[skins_gone] else coils[skins_gone]);
    if (event == .lunge) {
        if (thrown) return spit(scene, i, target);
        const bare = mobs.shield[i].hot();
        mob_voice.say_one(scene, i, if (bare) &strikes_bare else &strikes);
        scene.parts.burst(.clod, feet, 1, 6, 1.4, 1);
        scene.parts.burst(.dust, feet, 1, 5, 1.2, 0.2);
    }
    if (mobs.state[i] == .down) return falls(scene, i);
    if (mobs.state[i] == .own) return switch (entity_mob_cobra.phase_of(mobs, i)) {
        .eaten => eaten(scene, i),
        .bare => {
            if (mobs.timer[i] % shiver_every == 0) mob_voice.say_one(scene, i, &shivers);
            smokes(scene, i);
        },
        .hunts => {},
    };
    if (mobs.shield[i].hot()) smokes(scene, i);
    if (mobs.walked[i] and scene.tick % trail_every == 0)
        scene.loose.add(.{ .kind = .trail, .at = feet, .by = i });
    if (mobs.walked[i] and scene.tick % glide_every == 0)
        mob_voice.say(scene, i, glides[skins_gone]);
    meets_pool(scene, i);
}

pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say_one(scene, i, &gashes);
}

fn spit(scene: Scene, i: usize, to: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const way = mobs.aim[i] * @Vector(2, i32){ mouth_out[0], mouth_out[1] };
    const from = mobs.feet(i) + way;
    const step = Loose.step_to(.glob, from, to);
    scene.loose.add(.{ .kind = .glob, .at = from, .step = step, .by = i });
    scene.parts.burst(.poison_fleck, from, mouth_up, 10, 1.4, 0.8);
    mob_voice.say(scene, i, spits[mobs.shield[i].cracks]);
}

// a pool that has not had her: it holds her, and shrinks for good
fn meets_pool(scene: Scene, i: usize) void {
    const things = scene.loose;
    const feet = scene.mobs.feet(i);
    for (0..things.n) |k| {
        if (things.kind[k] != .pool or things.struck[k].isSet(i)) continue;
        if (!within(feet, things.at[k], eats_half)) continue;
        if (!entity_mob_cobra.eat(scene.mobs, i)) return;
        things.struck[k].set(i);
        things.look[k] = @backingInt(Pool.shrunk);
        mob_voice.say(scene, i, climbs_her[scene.mobs.shield[i].cracks]);
        return;
    }
}

// it climbs her, then the skin comes off
fn eaten(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    if (!entity_mob_cobra.sheds(mobs, i)) {
        const climbs = mobs.timer[i] > entity_mob_cobra.writhe_ticks;
        if (!climbs) return;
        const gone: f32 = @floatFromInt(entity_mob_cobra.eaten_ticks - mobs.timer[i]);
        scene.parts.burst(.poison_fleck, feet, gone, 2, 0.9, 0.7);
        return;
    }
    const last = mobs.shield[i].hot();
    // bare she is his to end, not her own poison's
    if (!last) scene.statuses.add(.mob(i), .poison, her_stack_ticks, poison.max);
    rags(scene, i, if (last) rags_last else rags_each);
    scene.parts.burst(.poison_fleck, feet, 18, 24, 1.8, 1.2);
    scene.parts.burst(.blood, feet, 16, 8, 1.2, 1.1);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, sheds[mobs.shield[i].cracks - 1]);
}

fn rags(scene: Scene, i: usize, count: u32) void {
    const feet = scene.mobs.feet(i);
    for (0..count) |k| {
        const roll = Rng.hash(scene.tick, @intCast(k + i * rags_last));
        const side: i32 = if (k % 2 == 0) 1 else -1;
        const out: i32 = @intCast(roll % 90 + 25);
        const down: i32 = @intCast(roll / 90 % 40);
        scene.loose.add(.{
            .kind = .rag,
            .at = feet + fixed.from_px(.{ side * @as(i32, @intCast(k)), 0 }),
            .step = .{ side * out, down - 10 },
            .by = i,
            .look = @intCast(k % rag_looks),
        });
    }
}

// shorter than another's: poisoned she is drawn green all over, and what was eaten has to show
const her_stack_ticks = 90;
const smoke_every = 8;

fn smokes(scene: Scene, i: usize) void {
    if (scene.tick % smoke_every != 0) return;
    const feet = scene.mobs.feet(i);
    const high: f32 = @floatFromInt(Rng.hash(scene.tick, @intCast(i)) % 26 + 4);
    scene.parts.burst(.dust, feet, high, 1, 0.4, 0.4);
    scene.parts.burst(.poison_fleck, feet, 3, 1, 0.8, 0.8);
}

const death = entity_mob_cobra.row.death;
/// ticks after her fall her coil has run out; then her bones come up
pub const melt_ticks = 60;

// the skull flies, the coil runs out, the bones rise in the pool that stays
fn falls(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    stands(scene, feet, wreck_half, scene.tick);
    if (mobs.timer[i] == 0) return;
    const gone = death - mobs.timer[i];
    if (gone == 1) {
        for (0..rib_looks + 1) |k| scene.loose.add(.{
            .kind = .bone,
            .at = feet,
            .step = bone_steps[k],
            .by = i,
            .look = @intCast(k),
        });
        scene.parts.burst(.poison_fleck, feet, 18, 18, 1.8, 1.2);
        scene.juice.shake = fight_hit.shake_ticks;
    }
    if (gone > melt_ticks) return;
    scene.parts.burst(.poison_fleck, feet, 2, 1, 1.2, 0.8);
    if (gone == 36 or gone == 44 or gone == 52) {
        scene.parts.burst(.poison_fleck, feet, 1, 8, 1.2, 1.2);
        mob_voice.say_one(scene, i, &sinkings);
    }
    if (gone != melt_ticks) return;
    scene.parts.burst(.poison_fleck, feet, 1, 24, 1.8, 1.4);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .cobra_bones);
}

const bone_steps = [rib_looks + 1]@Vector(2, i32){
    .{ -80, 0 }, .{ 70, 12 }, .{ -40, 20 }, .{ 30, -14 },
};
/// ticks a rag sails down, a bone flies; then they lie
pub const rag_falls = 44;
pub const bone_falls = 28;

/// a tick of one of her things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Cobra, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .glob => if (!lives) {
            lands(scene, k);
            return true;
        },
        .pool => {
            const half = pool_half[things.look[k]];
            stands(scene, things.at[k], half, things.age[k]);
        },
        .rag => if (things.age[k] == rag_falls) {
            things.step[k] = .{ 0, 0 };
        },
        .bone => if (things.age[k] == bone_falls) {
            things.step[k] = .{ 0, 0 };
        },
        .trail => {},
    }
    return lives;
}

// it splashes who stands under it, and is the pool it leaves
fn lands(scene: Scene, k: usize) void {
    const things = scene.loose;
    const at = things.at[k];
    const harm = entity_mob_cobra.spit.harm;
    const met = fight_mob_loose.strike(scene, k, fixed.box_about(at, glob_box), harm, .shot);
    if (met.player == .hurt) hurt.afflict(scene, .poison, poison.ticks, poison.max);
    scene.parts.burst(.poison_fleck, at, 1, 18, 1.5, 1.3);
    scene.parts.burst(.dust, at, 2, 4, 0.8, 0.3);
    scene.play_from(mob_voice.one_of(scene, k, &splashes), at, 0);
    things.kind[k] = .pool;
    things.age[k] = 0;
    things.step[k] = .{ 0, 0 };
    things.look[k] = @backingInt(Pool.whole);
    things.struck[k] = .empty;
}

// a stack at each beat to who stands within `half` px of `at`; her kind lives in it
fn stands(scene: Scene, at: @Vector(2, i32), half: [2]i32, ticks: u32) void {
    if (ticks % beat != 0) return;
    const player = scene.player;
    if (!player.invulnerable() and within(player.feet_middle(), at, half))
        hurt.afflict(scene, .poison, poison.ticks, poison.max);
    const mobs = scene.mobs;
    for (0..mobs.n) |i| {
        if (mobs.kind[i] == .cobra or !mobs.alive(i)) continue;
        if (!within(mobs.feet(i), at, half)) continue;
        _ = scene.statuses.inflict(i, .poison, Status.max_for(mobs.kind[i], .poison), 1);
    }
}

// a spot of ground in the round about `middle`, `half` px of it across and down
fn within(spot: @Vector(2, i32), middle: @Vector(2, i32), half: [2]i32) bool {
    const off = @abs(fixed.px(spot) - fixed.px(middle));
    if (off[0] > half[0] or off[1] > half[1]) return false;
    const across = off[0] * @abs(half[1]);
    const down = off[1] * @abs(half[0]);
    const rim = @abs(half[0] * half[1]);
    return across * across + down * down <= rim * rim;
}
