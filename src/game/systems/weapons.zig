//! the weapon and scroll systems: each class's file (the roster) holds its run state and its
// hooks; each tick the blade's strike, a landed blow, a cast, a respawn run them in roster order

const std = @import("std");
const Scene = @import("Scene.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hits = @import("fight/hits.zig");
const WeaponsKnocks = @import("weapons/Knocks.zig");
const WeaponsContext = @import("weapons/Context.zig");
const WeaponsBlow = @import("weapons/Blow.zig");
const WeaponsThunder = @import("weapons/Thunder.zig");
const WeaponsFire = @import("weapons/Fire.zig");
const weapons_plain = @import("weapons/plain.zig");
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

// the system file of each class: its fields are its run state; its hooks blade, bite, cut,
// landed, step, after_mobs and reset take a Context (weapons/plain.zig: the classes with none)
pub const files = std.EnumArray(fight_combat.Weapon, type).init(.{
    .hedgecutter = @import("weapons/Hedgecutter.zig"),
    .bridgebreaker = @import("weapons/bridgebreaker.zig"),
    .glowy = @import("weapons/Glowy.zig"),
    .moon = @import("weapons/moon.zig"),
    .fallow = @import("weapons/fallow.zig"),
    .dreck = @import("weapons/dreck.zig"),
    .reach = @import("weapons/Reach.zig"),
    .shears = @import("weapons/Shears.zig"),
    .boulderhead = @import("weapons/Boulderhead.zig"),
    .wellchain = @import("weapons/Wellchain.zig"),
    .thunder = WeaponsThunder,
    .fire = WeaponsFire,
    .claws = weapons_plain,
    .strikes = weapons_plain,
    .beam_blue = weapons_plain,
    .beam_red = weapons_plain,
    .beam_green = weapons_plain,
    .cannon = weapons_plain,
    .punch = weapons_plain,
});

const weapons = std.enums.values(fight_combat.Weapon);

/// the run state of every class's system, one field a class named by its tag, and the bodies
/// knocked flying
pub const Runs = runs: {
    var names: [weapons.len + 1][]const u8 = undefined;
    var types: [weapons.len + 1]type = undefined;
    var attrs: [weapons.len + 1]std.lang.Type.Struct.FieldAttributes = undefined;
    for (weapons, 0..) |weapon, i| {
        const Run = files.get(weapon);
        const default: Run = .{};
        names[i] = @tagName(weapon);
        types[i] = Run;
        attrs[i] = .{ .default_value_ptr = &default };
    }
    const knocks: WeaponsKnocks = .{};
    names[weapons.len] = "knocks";
    types[weapons.len] = WeaponsKnocks;
    attrs[weapons.len] = .{ .default_value_ptr = &knocks };
    break :runs @Struct(.auto, null, &names, &types, &attrs);
};

fn context(scene: Scene, runs: *Runs) WeaponsContext {
    return .{ .scene = scene, .knocks = &runs.knocks };
}

/// the blade the player's swing holds out this tick (each class may move or reshape it), struck
/// before the systems step
pub fn step(scene: Scene, runs: *Runs) ?[4]f32 {
    const hooks = context(scene, runs);
    var blade = scene.player.sword_box();
    inline for (weapons) |weapon| blade = @field(runs, @tagName(weapon)).blade(hooks, blade);
    if (blade) |box| strike(scene, runs, box);
    inline for (weapons) |weapon| @field(runs, @tagName(weapon)).step(hooks, blade);
    return blade;
}

/// the blade `box` out this tick lands on the dummy, the mobs and the objects it meets
pub fn strike(scene: Scene, runs: *Runs, box: [4]f32) void {
    const hooks = context(scene, runs);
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
        const from = scene.player.feet_middle();
        const damage = switch (weapon) {
            inline else => |held| @field(runs, @tagName(held)).bite(hooks, honed, null, from),
        }.damage;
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
        const base = honed + fight_classes.by_weapon.get(weapon).mob_bonus;
        const bite = switch (weapon) {
            inline else => |held| @field(runs, @tagName(held)).bite(hooks, base, i, from),
        };
        const breaks = fight_hits.breaks_guard(weapon, scene.player.move, scene.mobs.state[i]);
        const poise = fight_hits.guard_break(scene, i, breaks, spec.poise);
        const sound = bite.sound orelse fight_hits.sounds_of(weapon).hit;
        const blow = EntitiesMobsFatigue.blow_of(spec.motion, scene.player.move);
        const middle = scene.mobs.middle(i);
        fx_particles.blade_hit(scene, middle, scene.mobs.foot_y(i), from);
        const weight = fight_combat.weight(scene.player.move);
        const taken =
            fight_hits.hit_mob_plain(scene, i, blow, weight, bite.damage, poise, from, sound);
        if (scene.player.move == .riposte) {
            const left: u16 = @intCast(spec.total() - scene.player.mode_ticks);
            scene.mobs.keep_down(i, left + fight_combat.riposte_lead);
        }
        scene.player.landed = true;
        const landed_blow: WeaponsBlow = .{
            .mob = i,
            .from = from,
            .back = bite.back,
            .taken = taken,
            .breaks = breaks,
        };
        switch (weapon) {
            inline else => |held| @field(runs, @tagName(held)).cut(hooks, landed_blow),
        }
        if (taken > 0) runs.knocks.struck(scene, i, spec, from);
    }
    const first_landed = !had and (scene.swing.landed or scene.swing.mobs.count() != 0);
    if (first_landed) {
        scene.edge.landed(weapon, scene.player.move);
        switch (weapon) {
            inline else => |held| @field(runs, @tagName(held)).landed(hooks, box),
        }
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

/// a respawn: every class's system starts over
pub fn reset(scene: Scene, runs: *Runs) void {
    inline for (weapons) |weapon| @field(runs, @tagName(weapon)).reset(context(scene, runs));
}

/// after the mobs moved: what each class's system leaves standing in the world ages
pub fn after_mobs(scene: Scene, runs: *Runs) void {
    inline for (weapons) |weapon| @field(runs, @tagName(weapon)).after_mobs(context(scene, runs));
}

/// a spell cast this tick: its scroll or form plays it
pub fn cast(scene: Scene, runs: *Runs, spell: fight_combat.Cast) void {
    switch (spell) {
        // the cannon's shot flies with its art (forms/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => WeaponsThunder.fork(scene, &runs.thunder.zaps, 1),
        .fork_big => WeaponsThunder.fork(scene, &runs.thunder.zaps, 2),
        .strike, .strike_big => runs.thunder.call(scene, spell == .strike_big),
        .twin_balls => WeaponsFire.twin(scene),
        .fire_circle => runs.fire.toggle(scene),
        .inferno => WeaponsFire.throw(scene),
        .howl => forms_howl.cast(scene),
    }
}
