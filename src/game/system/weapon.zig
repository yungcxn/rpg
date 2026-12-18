//! weapon and scroll systems: each roster class's state and hooks (strike, blow, cast, respawn)

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("Scene.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hit = @import("fight/hit.zig");
const WeaponKnocks = @import("weapon/Knocks.zig");
const WeaponContext = @import("weapon/Context.zig");
const WeaponBlow = @import("weapon/Blow.zig");
const WeaponThunder = @import("weapon/Thunder.zig");
const WeaponFire = @import("weapon/Fire.zig");
const WeaponGlove = @import("weapon/Glove.zig");
const WeaponBite = @import("weapon/Bite.zig");
const form_wolf = @import("form/wolf.zig");
const fx_particle = @import("fx/particle.zig");
const world_cloud = @import("world/cloud.zig");
const fight_class = @import("../fight/class.zig");
const EntityDummy = @import("../entity/Dummy.zig");
const EntityMobFatigue = @import("../entity/mob/Fatigue.zig");
const overworld = @import("../overworld.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const half_tile = engine_shader_layout.tile_px / 2;

// the system file of each class: its fields are its run state; its hooks blade, bite, cut,
// landed, step, after_mobs and reset take a Context, each one optional (q and a 2026-12-15: a
// misspelled hook is a pub fn nothing names, the dead gate fails it)
pub const files = std.EnumArray(fight_combat.Weapon, type).init(.{
    .hedgecutter = @import("weapon/Hedgecutter.zig"),
    .bridgebreaker = @import("weapon/bridgebreaker.zig"),
    .glowy = @import("weapon/Glowy.zig"),
    .moon = @import("weapon/moon.zig"),
    .fallow = @import("weapon/fallow.zig"),
    .dreck = @import("weapon/Dreck.zig"),
    .reach = @import("weapon/Reach.zig"),
    .shears = @import("weapon/Shears.zig"),
    .boulderhead = @import("weapon/Boulderhead.zig"),
    .wellchain = @import("weapon/Wellchain.zig"),
    .kittygun = @import("weapon/Kittygun.zig"),
    .ebur = @import("weapon/Ebur.zig"),
    .thunder = WeaponThunder,
    .fire = WeaponFire,
    .glove = WeaponGlove,
    .claws = none,
    .strikes = none,
    .beam_blue = none,
    .beam_red = none,
    .beam_green = none,
    .cannon = none,
    .punch = none,
});

const weapons = std.enums.values(fight_combat.Weapon);

// the classes with no system of their own (the form classes)
const none = struct {};

fn has(comptime weapon: fight_combat.Weapon, comptime hook: []const u8) bool {
    return @hasDecl(files.get(weapon), hook);
}

// `mob` null: the dummy
fn bite(
    runs: *Runs,
    hooks: WeaponContext,
    weapon: fight_combat.Weapon,
    base: u16,
    mob: ?usize,
    from: engine_fixed.Vec,
) WeaponBite {
    return switch (weapon) {
        inline else => |held| if (comptime has(held, "bite"))
            @field(runs, @tagName(held)).bite(hooks, base, mob, from)
        else
            .{ .damage = base },
    };
}

/// one field a class named by its tag, plus the bodies knocked flying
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
    const knocks: WeaponKnocks = .{};
    names[weapons.len] = "knocks";
    types[weapons.len] = WeaponKnocks;
    attrs[weapons.len] = .{ .default_value_ptr = &knocks };
    break :runs @Struct(.auto, null, &names, &types, &attrs);
};

/// the blade the player's swing holds out this tick (each class may move or reshape it), struck
/// before the systems step
pub fn step(scene: Scene, runs: *Runs) ?[4]f32 {
    const hooks: WeaponContext = .of(scene, &runs.knocks);
    var blade = scene.player.sword_box();
    inline for (weapons) |weapon| {
        if (comptime !has(weapon, "blade")) continue;
        blade = @field(runs, @tagName(weapon)).blade(hooks, blade);
    }
    if (blade) |box| strike(scene, runs, box);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "step")) @field(runs, @tagName(weapon)).step(hooks, blade);
    }
    return blade;
}

pub fn strike(scene: Scene, runs: *Runs, box: [4]f32) void {
    const hooks: WeaponContext = .of(scene, &runs.knocks);
    const spec = scene.player.spec();
    const weapon = hooks.held;
    const had = scene.swing.landed or scene.swing.mobs.count() != 0;
    const honed = fight_combat.leveled(
        spec.damage,
        scene.skilltree.blade_gain(weapon),
    ) + scene.edge.bonus(weapon);
    if (!scene.swing.kicked) {
        scene.swing.kicked = true;
        fx_particle.graze(scene, box);
        world_cloud.cut(scene, box);
    }
    const on_dummy = engine_vecmath.overlaps(box, EntityDummy.body(overworld.baked.dummy));
    if (!scene.swing.landed and on_dummy) {
        scene.swing.landed = true;
        const side: i8 = switch (scene.player.dir) {
            .left => -1,
            .right => 1,
            .down, .up => if (scene.dummy.hits % 2 == 0) -1 else 1,
        };
        const from = scene.player.feet_middle();
        const damage = bite(runs, hooks, weapon, honed, null, from).damage;
        fight_hit.hit_dummy(scene, side, damage, fight_combat.weight(scene.player.move));
        const dummy = overworld.baked.dummy;
        const at = engine_fixed.from_floats(dummy + EntityDummy.hit_at);
        const foot = engine_fixed.from_float(dummy[1] + EntityDummy.foot_dy);
        fx_particle.blade_hit(scene, at, foot, from);
        scene.player.landed = true;
    }
    var met = scene.mobs.meet(box, .body, &scene.swing.mobs);
    while (met.next()) |i| {
        const from = scene.player.feet_middle();
        const base = honed + fight_class.by_weapon.getPtrConst(weapon).mob_bonus;
        const bitten = bite(runs, hooks, weapon, base, i, from);
        const breaks = fight_hit.breaks_guard(weapon, scene.player.move, scene.mobs.state[i]);
        const poise = fight_hit.guard_break(scene, i, breaks, spec.poise);
        const sound = bitten.sound orelse fight_hit.sounds_of(weapon).hit;
        const blow = EntityMobFatigue.blow_of(spec.motion, scene.player.move);
        const middle = scene.mobs.middle(i);
        fx_particle.blade_hit(scene, middle, scene.mobs.foot_y(i), from);
        const weight = fight_combat.weight(scene.player.move);
        const taken =
            fight_hit.hit_mob_plain(scene, i, blow, weight, bitten.damage, poise, from, sound);
        if (scene.player.move == .riposte) {
            const left: u16 = @intCast(spec.total() - scene.player.mode_ticks);
            scene.mobs.keep_down(i, left + fight_combat.riposte_lead);
        }
        scene.player.landed = true;
        const landed_blow: WeaponBlow = .{
            .mob = @intCast(i),
            .from = from,
            .back = bitten.back,
            .taken = taken,
            .breaks = breaks,
        };
        switch (weapon) {
            inline else => |held| if (comptime has(held, "cut"))
                @field(runs, @tagName(held)).cut(hooks, landed_blow),
        }
        if (taken > 0) {
            runs.knocks.struck(scene, i, spec, from);
            const layer = fight_hit.layer_of(scene, weapon).hit;
            if (layer) |level_hit| scene.play_at(level_hit, middle[0]);
        }
    }
    const first_landed = !had and (scene.swing.landed or scene.swing.mobs.count() != 0);
    if (first_landed) {
        scene.edge.landed(weapon, scene.player.move);
        switch (weapon) {
            inline else => |held| if (comptime has(held, "landed"))
                @field(runs, @tagName(held)).landed(hooks, box),
        }
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine_vecmath.overlaps(box, fight_hit.object_box(spot));
        if (missed) continue;
        if (overworld.baked.obj_kind[i] == .rock) {
            if (scene.swing.rang) continue;
            scene.swing.rang = true;
            const corner = engine_fixed.from_floats(spot);
            const foot = corner[1] + (engine_shader_layout.tile_px - 1) * engine_fixed.one;
            const middle = corner + engine_fixed.from_px(@splat(half_tile));
            fx_particle.blade_hit(scene, middle, foot, scene.player.feet_middle());
        }
        _ = fight_hit.hit_object(scene, i);
    }
}

/// a respawn: every class's system starts over
pub fn reset(scene: Scene, runs: *Runs) void {
    const hooks: WeaponContext = .of(scene, &runs.knocks);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "reset"))
            @field(runs, @tagName(weapon)).reset(hooks);
    }
}

/// after the mobs moved: what each class's system leaves standing in the world ages
pub fn after_mobs(scene: Scene, runs: *Runs) void {
    const hooks: WeaponContext = .of(scene, &runs.knocks);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "after_mobs"))
            @field(runs, @tagName(weapon)).after_mobs(hooks);
    }
}

pub fn cast(scene: Scene, runs: *Runs, spell: fight_combat.Cast) void {
    switch (spell) {
        // the cannon's shot flies with its art (form/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => WeaponThunder.fork(scene, &runs.thunder.zaps, 1),
        .fork_big => WeaponThunder.fork(scene, &runs.thunder.zaps, 2),
        .strike, .strike_big => runs.thunder.call(scene, spell == .strike_big),
        .twin_balls => WeaponFire.twin(scene),
        .fire_circle => runs.fire.toggle(scene),
        .inferno => WeaponFire.throw(scene),
        .howl => form_wolf.howl(scene),
        .slap => runs.glove.send(scene, .slap, false),
        .flick => runs.glove.send(scene, .flick, false),
        .stomp => runs.glove.send(scene, .stomp, false),
        .stomp_full => runs.glove.send(scene, .stomp, true),
    }
}
