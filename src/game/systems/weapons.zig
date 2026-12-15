//! the weapon and scroll systems in their step order: each tick, the blade's strike, a landed
// blow, a cast, a respawn; a new weapon is its file, its run state in Runs, its lines in step,
// strike, cut and reset

const Scene = @import("Scene.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hits = @import("fight/hits.zig");
const weapons_shears = @import("weapons/shears.zig");
const WeaponsWellchain = @import("weapons/Wellchain.zig");
const WeaponsGlowy = @import("weapons/Glowy.zig");
const WeaponsBoulderhead = @import("weapons/Boulderhead.zig");
const WeaponsReach = @import("weapons/Reach.zig");
const WeaponsHedge = @import("weapons/Hedge.zig");
const WeaponsKnocks = @import("weapons/Knocks.zig");
const weapons_moon = @import("weapons/moon.zig");
const weapons_fallow = @import("weapons/fallow.zig");
const weapons_dreck = @import("weapons/dreck.zig");
const scrolls_fire = @import("scrolls/fire.zig");
const ScrollsThunder = @import("scrolls/Thunder.zig");
const ScrollsZaps = @import("scrolls/Zaps.zig");
const weapons_perks = @import("weapons/perks.zig");
const forms_howl = @import("forms/howl.zig");
const fx_particles = @import("fx/particles.zig");
const world_clouds = @import("world/clouds.zig");
const fight_classes = @import("../fight/classes.zig");
const EntitiesDummy = @import("../entities/Dummy.zig");
const EntitiesMobsFatigue = @import("../entities/mobs/Fatigue.zig");
const overworld = @import("../overworld.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const half_tile = engine_shaders_layout.tile_px / 2;

/// the run state of each weapon and scroll system
pub const Runs = struct {
    shears: weapons_shears.Run = .{},
    well: WeaponsWellchain = .{},
    glowy: WeaponsGlowy = .{},
    boulder: WeaponsBoulderhead = .{},
    reach: WeaponsReach = .{},
    hedge: WeaponsHedge = .{},
    knocks: WeaponsKnocks = .{},
    fire_circle: scrolls_fire.Circle = .{},
    thunder: ScrollsThunder = .{},
    zaps: ScrollsZaps = .{},
};

/// the blade the player's swing holds out this tick, struck before the systems step
pub fn step(scene: Scene, runs: *Runs) ?[4]f32 {
    weapons_shears.lead(&runs.shears, scene);
    var blade = scene.player.sword_box();
    blade = runs.well.blade(scene, blade);
    blade = runs.glowy.blade(scene, blade);
    blade = runs.reach.blade(scene, blade);
    if (blade) |box| strike(scene, runs, box);
    runs.well.step(scene, blade);
    runs.glowy.step(scene, blade);
    runs.boulder.step(scene, &runs.knocks, blade);
    runs.reach.step(scene);
    weapons_moon.step(scene, blade);
    weapons_fallow.step(scene);
    weapons_dreck.step(scene);
    scrolls_fire.step(&runs.fire_circle, scene);
    runs.thunder.step(scene, &runs.zaps);
    return blade;
}

/// the blade `box` out this tick lands on the dummy, the mobs and the objects it meets
pub fn strike(scene: Scene, runs: *Runs, box: [4]f32) void {
    const spec = scene.player.spec();
    const weapon = scene.player.fighter();
    const had = scene.swing.landed or scene.swing.mobs.count() != 0;
    const honed = fight_combat.leveled(
        spec.damage,
        scene.skilltree.blade_gain(weapon),
    ) + scene.edge.bonus(weapon);
    if (!scene.swing.kicked) {
        scene.swing.kicked = true;
        fx_particles.graze(scene, box);
        world_clouds.cut(scene, box);
    }
    const on_dummy = engine_vecmath.overlaps(box, EntitiesDummy.body(overworld.baked.dummy));
    if (!scene.swing.landed and on_dummy) {
        scene.swing.landed = true;
        const side: i8 = switch (scene.player.dir) {
            .left => -1,
            .right => 1,
            else => if (scene.dummy.hits % 2 == 0) -1 else 1,
        };
        const damage = weapons_shears.damage(honed, false, scene.swing.second);
        fight_hits.hit_dummy(scene, side, damage, fight_combat.weight(scene.player.move));
        const dummy = overworld.baked.dummy;
        const at = dummy + EntitiesDummy.hit_at;
        const foot = dummy[1] + EntitiesDummy.foot_dy;
        fx_particles.blade_hit(scene, at, foot, scene.player.feet_middle());
        scene.player.landed = true;
    }
    var met = scene.mobs.meet(box, .body, &scene.swing.mobs);
    while (met.next()) |i| {
        const from = scene.player.feet_middle();
        const back = weapons_shears.behind(scene, i, from);
        const base = honed + fight_classes.by_weapon.get(weapon).mob_bonus;
        const damage = weapons_shears.damage(base, back, scene.swing.second);
        const breaks = fight_hits.breaks_guard(weapon, scene.player.move, scene.mobs.state[i]);
        const poise = fight_hits.guard_break(scene, i, breaks, spec.poise);
        const sound = WeaponsReach.hit_sound(scene) orelse fight_hits.sounds_of(weapon).hit;
        const blow = EntitiesMobsFatigue.blow_of(spec.motion, scene.player.move);
        const middle = scene.mobs.middle(i);
        fx_particles.blade_hit(scene, middle, scene.mobs.foot_y(i), from);
        const weight = fight_combat.weight(scene.player.move);
        const taken = fight_hits.hit_mob_plain(scene, i, blow, weight, damage, poise, from, sound);
        if (taken > 0) if (WeaponsReach.bell_under(scene)) |bell| scene.play_at(bell, middle[0]);
        if (scene.player.move == .riposte) {
            const left: u16 = @intCast(spec.total() - scene.player.mode_ticks);
            scene.mobs.keep_down(i, left + fight_combat.riposte_lead);
        }
        const collapses = breaks and scene.mobs.open(i) and
            weapons_perks.long_collapse(scene, weapon);
        if (collapses) weapons_perks.collapse(scene, i);
        scene.player.landed = true;
        if (taken > 0) cut(scene, runs, weapon, i, from, back);
        if (taken > 0) runs.knocks.struck(scene, i, spec, from);
    }
    const first_landed = !had and (scene.swing.landed or scene.swing.mobs.count() != 0);
    if (first_landed) {
        scene.edge.landed(weapon, scene.player.move);
        const walls = scene.edge.honed and weapons_perks.hedge_wall(scene, weapon);
        if (walls) runs.hedge.raise(scene, box);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine_vecmath.overlaps(box, fight_hits.object_box(spot));
        if (missed) continue;
        if (overworld.baked.obj_kind[i] == .rock) {
            if (scene.swing.rang) continue;
            scene.swing.rang = true;
            const foot = spot[1] + engine_shaders_layout.tile_px - 1;
            const middle = spot + @as(@Vector(2, f32), @splat(half_tile));
            fx_particles.blade_hit(scene, middle, foot, scene.player.feet_middle());
        }
        _ = fight_hits.hit_object(scene, i);
    }
}

/// mob i took a landed blow of `weapon`: that weapon's own cut
pub fn cut(
    scene: Scene,
    runs: *Runs,
    weapon: fight_combat.Weapon,
    i: usize,
    from: @Vector(2, f32),
    back: bool,
) void {
    switch (weapon) {
        .shears => weapons_shears.cut(scene, i, from, back),
        .reach => runs.reach.cut(scene, &runs.knocks, i),
        .fallow => weapons_fallow.cut(scene, i, from),
        .dreck => weapons_dreck.cut(scene, i),
        else => {},
    }
}

pub fn reset(scene: Scene, runs: *Runs) void {
    runs.glowy.reset(scene);
    runs.boulder.reset();
}

/// a spell cast this tick: its scroll or form plays it
pub fn cast(scene: Scene, runs: *Runs, spell: fight_combat.Cast) void {
    switch (spell) {
        // the cannon's shot flies with its art (forms/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => ScrollsThunder.fork(scene, &runs.zaps, 1),
        .fork_big => ScrollsThunder.fork(scene, &runs.zaps, 2),
        .strike, .strike_big => runs.thunder.call(scene, spell == .strike_big),
        .twin_balls => scrolls_fire.twin(scene),
        .fire_circle => scrolls_fire.toggle(&runs.fire_circle, scene),
        .inferno => scrolls_fire.throw(scene),
        .howl => forms_howl.cast(scene),
    }
}
