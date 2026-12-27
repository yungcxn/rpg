//! weapon and scroll systems: each roster class's state and hooks (strike, blow, cast, respawn)

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Scene = @import("Scene.zig");
const Player = @import("../Player.zig");
const combat = @import("../fight/combat.zig");
const fight_hit = @import("fight/hit.zig");
const fight_mob_headless = @import("fight/mob/headless.zig");
const fight_mob_imp = @import("fight/mob/imp.zig");
const fight_mob_hellhound = @import("fight/mob/hellhound.zig");
const fight_mob_gunslinger = @import("fight/mob/gunslinger.zig");
const fight_mob_cowboy = @import("fight/mob/cowboy.zig");
const Swap = @import("weapon/Swap.zig");
const Knocks = @import("weapon/Knocks.zig");
const Context = @import("weapon/Context.zig");
const Blow = @import("weapon/Blow.zig");
const Rockets = @import("weapon/Rockets.zig");
const Thunder = @import("weapon/Thunder.zig");
const Fire = @import("weapon/Fire.zig");
const Glove = @import("weapon/Glove.zig");
const Bite = @import("weapon/Bite.zig");
const system_fx_particle = @import("fx/particle.zig");
const system_world_cloud = @import("world/cloud.zig");
const class = @import("../fight/class.zig");
const Dummy = @import("../entity/Dummy.zig");
const game_overworld = @import("../overworld.zig");
const layout = @import("engine:shader/layout.zig");

const half_tile = layout.tile_px / 2;

// the system file of each class: its fields are its run state; its hooks blade, bite, cut,
// landed, press, step, after_mobs and reset take a Context, each optional (q and a 2026-12-15: a
// misspelled hook is a pub fn nothing names, the dead gate fails it)
pub const files = std.EnumArray(combat.Weapon, type).init(.{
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
    .thunder = Thunder,
    .fire = Fire,
    .glove = Glove,
    .claws = @import("weapon/Claws.zig"),
    .night = @import("weapon/Night.zig"),
    .jaw = @import("weapon/Jaw.zig"),
    .tree = @import("weapon/Tree.zig"),
    .bone = @import("weapon/Bone.zig"),
    .howl = @import("weapon/Howl.zig"),
    .ring = @import("weapon/Ring.zig"),
    .talons = @import("weapon/Talons.zig"),
    .bats = @import("weapon/Bats.zig"),
    .vein = @import("weapon/Vein.zig"),
    .shadow = @import("weapon/Shadow.zig"),
    .bloodslash = @import("weapon/Bloodslash.zig"),
    .saber = @import("weapon/Saber.zig"),
    .buster = @import("weapon/Buster.zig"),
    .punch = @import("weapon/Punch.zig"),
    .staff = @import("weapon/Staff.zig"),
    .fangs = @import("weapon/Fangs.zig"),
    .iron = @import("weapon/Iron.zig"),
    .wheel = @import("weapon/Wheel.zig"),
    .umbrella = @import("weapon/Umbrella.zig"),
    .thrower = @import("weapon/Thrower.zig"),
    .pipe = @import("weapon/Pipe.zig"),
    .drill = @import("weapon/Drill.zig"),
    .fork = @import("weapon/Fork.zig"),
    .flag = @import("weapon/Flag.zig"),
    .gun = @import("weapon/Gun.zig"),
    .anchor = @import("weapon/Anchor.zig"),
    .cutlass = @import("weapon/Cutlass.zig"),
    .captain = @import("weapon/Captain.zig"),
    .redarms = @import("weapon/RedArms.zig"),
    .driven = @import("weapon/Driven.zig"),
    .door = @import("weapon/Door.zig"),
    .shovel = @import("weapon/Shovel.zig"),
    .telly = @import("weapon/Telly.zig"),
});

const weapons = std.enums.values(combat.Weapon);

// the classes with no system of their own (the form classes)
const none = struct {};

fn has(comptime weapon: combat.Weapon, comptime hook: []const u8) bool {
    return @hasDecl(files.get(weapon), hook);
}

// `mob` null: the dummy
fn bite(
    runs: *Runs,
    hooks: Context,
    weapon: combat.Weapon,
    base: u16,
    mob: ?usize,
    from: @Vector(2, i32),
) Bite {
    return switch (weapon) {
        inline else => |held| if (comptime has(held, "bite"))
            @field(runs, @tagName(held)).bite(hooks, base, mob, from)
        else
            .{ .damage = base },
    };
}

/// one field a class named by its tag, plus the bodies knocked flying, the werewolf's change and
/// the rockets all arms feed
pub const Runs = runs: {
    var names: [weapons.len + 3][]const u8 = undefined;
    var types: [weapons.len + 3]type = undefined;
    var attrs: [weapons.len + 3]std.lang.Type.Struct.FieldAttributes = undefined;
    for (weapons, 0..) |weapon, i| {
        const Run = files.get(weapon);
        const default: Run = .{};
        names[i] = @tagName(weapon);
        types[i] = Run;
        attrs[i] = .{ .default_value_ptr = &default };
    }
    const knocks: Knocks = .{};
    names[weapons.len] = "knocks";
    types[weapons.len] = Knocks;
    attrs[weapons.len] = .{ .default_value_ptr = &knocks };
    const swap: Swap = .{};
    names[weapons.len + 1] = "swap";
    types[weapons.len + 1] = Swap;
    attrs[weapons.len + 1] = .{ .default_value_ptr = &swap };
    const rockets: Rockets = .{};
    names[weapons.len + 2] = "rockets";
    types[weapons.len + 2] = Rockets;
    attrs[weapons.len + 2] = .{ .default_value_ptr = &rockets };
    break :runs @Struct(.auto, null, &names, &types, &attrs);
};

/// the blade the player's swing holds out this tick (each class may move or reshape it), struck
/// before the systems step
pub fn step(scene: Scene, runs: *Runs) ?[4]i32 {
    const hooks: Context = .of(scene, &runs.knocks);
    if (scene.player.events.pressed) |pressed| pass_press(runs, hooks, pressed);
    drain(scene);
    var blade = scene.player.sword_box();
    inline for (weapons) |weapon| {
        if (comptime !has(weapon, "blade")) continue;
        blade = @field(runs, @tagName(weapon)).blade(hooks, blade);
    }
    if (blade) |box| strike(runs, hooks, box);
    runs.swap.step(scene, &runs.tree, &runs.ring);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "step")) @field(runs, @tagName(weapon)).step(hooks, blade);
    }
    return blade;
}

// an attack key pressed while a move runs, the held class's first: taken (true), it starts nothing
fn pass_press(runs: *Runs, hooks: Context, pressed: Player.Pressed) void {
    const taken = switch (hooks.held) {
        inline else => |held| if (comptime has(held, "press"))
            @field(runs, @tagName(held)).press(hooks, pressed)
        else
            false,
    };
    if (taken) hooks.scene.player.buffered = .none;
}

// what the running move costs a tick (combat.Niche.drain)
fn drain(scene: Scene) void {
    if (scene.player.mode != .attack) return;
    const cost = scene.player.spec().niche.drain;
    if (cost > 0) scene.vitals.stamina -|= cost;
}

fn strike(runs: *Runs, hooks: Context, box: [4]i32) void {
    const scene = hooks.scene;
    const spec = scene.player.spec();
    const weapon = hooks.held;
    const had = scene.swing.landed or scene.swing.mobs.count() != 0;
    // an arm's own table holds its levels' damage
    const by_table = class.by_weapon.getPtrConst(weapon).keys != null;
    const gain = if (by_table) 0 else scene.skilltree.blade_gain(weapon);
    const honed = combat.leveled(spec.damage, gain) + scene.edge.bonus(weapon);
    if (!scene.swing.kicked) {
        scene.swing.kicked = true;
        system_fx_particle.graze(scene, box);
        system_world_cloud.cut(scene, box);
    }
    fight_mob_headless.cut_back(scene, box);
    fight_mob_imp.cut_back(scene, box);
    fight_mob_hellhound.cut(scene, box);
    fight_mob_gunslinger.cut_back(scene, box);
    fight_mob_cowboy.cut_back(scene, box);
    const on_dummy = fixed.overlaps(box, Dummy.body(game_overworld.built.dummy));
    if (!scene.swing.landed and on_dummy) {
        scene.swing.landed = true;
        const side: i8 = switch (scene.player.dir) {
            .left => -1,
            .right => 1,
            .down, .up => if (scene.dummy.hits % 2 == 0) -1 else 1,
        };
        const from = scene.player.feet_middle();
        const damage = bite(runs, hooks, weapon, honed, null, from).damage;
        fight_hit.hit_dummy(scene, side, damage, combat.weight(scene.player.move));
        const dummy = game_overworld.built.dummy;
        system_fx_particle.blade_hit(scene, Dummy.hit_point(dummy), Dummy.ground(dummy), from);
        scene.player.landed = true;
    }
    var met = scene.mobs.meet(box, .body, &scene.swing.mobs);
    while (met.next()) |i| {
        const from = scene.player.feet_middle();
        const base = honed + class.by_weapon.getPtrConst(weapon).mob_bonus;
        const bitten = bite(runs, hooks, weapon, base, i, from);
        const breaks = fight_hit.breaks_guard(weapon, scene.player.move, scene.mobs.state[i]);
        const poise = fight_hit.guard_break(scene, i, breaks, spec.poise);
        const sound = bitten.sound orelse fight_hit.sounds_of(weapon).hit;
        const middle = scene.mobs.middle(i);
        system_fx_particle.blade_hit(scene, middle, scene.mobs.foot_y(i), from);
        const later = had and class.by_weapon.getPtrConst(weapon).stop.once;
        const weight = if (later) .flown else combat.weight(scene.player.move);
        const went_in = fight_hit.hit_mob(scene, i, weight, bitten.damage, poise, from, sound);
        if (scene.player.move == .riposte) {
            const left: u16 = @intCast(spec.total() - scene.player.mode_ticks);
            scene.mobs.keep_down(i, left + combat.riposte_lead);
        }
        scene.player.landed = true;
        const landed_blow: Blow = .{
            .mob = @intCast(i),
            .from = from,
            .back = bitten.back,
            .went_in = went_in,
            .breaks = breaks,
        };
        switch (weapon) {
            inline else => |held| if (comptime has(held, "cut"))
                @field(runs, @tagName(held)).cut(hooks, landed_blow),
        }
        if (went_in) {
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
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !fixed.overlaps(box, fight_hit.object_box(spot));
        if (missed) continue;
        if (game_overworld.built.obj_kind[i] == .rock) {
            if (scene.swing.rang) continue;
            scene.swing.rang = true;
            const corner = fixed.from_px(spot);
            const foot = corner[1] + (layout.tile_px - 1) * fixed.one;
            const middle = corner + fixed.from_px(@splat(half_tile));
            system_fx_particle.blade_hit(scene, middle, foot, scene.player.feet_middle());
        }
        _ = fight_hit.hit_object(scene, i);
    }
}

/// a respawn: every class's system starts over
pub fn reset(scene: Scene, runs: *Runs) void {
    const hooks: Context = .of(scene, &runs.knocks);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "reset"))
            @field(runs, @tagName(weapon)).reset(hooks);
    }
    runs.swap.reset();
    runs.rockets.reset();
}

/// after the mobs moved: what each class's system leaves standing in the world ages
pub fn after_mobs(scene: Scene, runs: *Runs) void {
    const hooks: Context = .of(scene, &runs.knocks);
    inline for (weapons) |weapon| {
        if (comptime has(weapon, "after_mobs"))
            @field(runs, @tagName(weapon)).after_mobs(hooks);
    }
    runs.rockets.step(hooks);
}

pub fn cast(scene: Scene, runs: *Runs, spell: combat.Cast) void {
    switch (spell) {
        .none, .own => {},
        .fork => Thunder.fork(scene, &runs.thunder.zaps, 1),
        .fork_big => Thunder.fork(scene, &runs.thunder.zaps, 2),
        .strike, .strike_big => runs.thunder.call(scene, spell == .strike_big),
        .twin_balls => Fire.twin(scene),
        .fire_circle => runs.fire.toggle(scene),
        .inferno => Fire.throw(scene),
        .slap => runs.glove.send(scene, .slap, false),
        .flick => runs.glove.send(scene, .flick, false),
        .stomp => runs.glove.send(scene, .stomp, false),
        .stomp_full => runs.glove.send(scene, .stomp, true),
    }
}

test {
    _ = @import("weapon/foe.zig");
}
