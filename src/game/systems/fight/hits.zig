//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");
const weapons = @import("../weapons.zig");
const perks = @import("../weapons/perks.zig");
const howl = @import("../forms/howl.zig");

/// a thing a blow, a chain or a shot can hit
pub const Target = union(enum) {
    dummy,
    mob: u8,
    object: u16,

    pub fn middle(self: Target, mobs: *const Mobs) @Vector(2, f32) {
        return switch (self) {
            .mob => |i| mobs.middle(i),
            .dummy => engine.vecmath.middle(Dummy.body(overworld.baked.dummy)),
            .object => |i| engine.vecmath.middle(object_box(overworld.baked.obj_pos[i])),
        };
    }
};

/// what the current swing has already hit, so a blade out for many ticks hits each thing once;
/// second: Shears' off hand cutting again (systems/weapons/shears.zig)
pub const Swing = struct {
    second: bool = false,
    landed: bool = false,
    rang: bool = false,
    kicked: bool = false,
    mobs: Mobs.Set = .empty,
};
const half_tile = engine.layout.tile_px / 2;
const overworld = @import("../../overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");
const Mobs = @import("../../entities/Mobs.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const tripod = @import("../../entities/mobs/tripod.zig");
const particles = @import("../fx/particles.zig");
const shears = @import("../weapons/shears.zig");
const Reach = @import("../weapons/Reach.zig");
const fire = @import("../scrolls/fire.zig");
const Thunder = @import("../scrolls/Thunder.zig");
const carry = @import("carry.zig");
const Scene = @import("Scene.zig");
const Dummy = @import("../../entities/Dummy.zig");
const engine = @import("engine");
const mob_cues = @import("../../entities/mobs/cues.zig");
const clouds = @import("../world/clouds.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const test_util = @import("../test_util.zig");
const fight_hp = @import("../../fight/hp.zig");
const down_stop = 3;
pub const max_stop = 9;
const Feel = struct { stop: u8, shake: u8, flash: bool };
const feels = std.EnumArray(combat.Weight, Feel).init(.{
    .graze = .{ .stop = 0, .shake = 0, .flash = false },
    .light = .{ .stop = hit_stop_ticks, .shake = shake_ticks, .flash = false },
    .heavy = .{ .stop = 5, .shake = 9, .flash = true },
    .big = .{ .stop = 7, .shake = 12, .flash = true },
});
const clink_stop_ticks = 2;
// the nova reaches this far from the caster's feet
const object_inset = 2;
const object_size = 12;
const soda_every_mob = 2;
pub const crack_sparks = 3;
const snap_scrap = 6;

// the sounds of each weapon class (audio/recipes/weapons.zig, a row by the class's name)
const weapon_sounds = blk: {
    var table: std.enums.EnumArray(combat.Weapon, recipes.WeaponSounds) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        table.set(weapon, @field(recipes.weapon_sounds, @tagName(weapon)));
    }
    break :blk table;
};

pub fn sounds_of(weapon: combat.Weapon) recipes.WeaponSounds {
    return weapon_sounds.get(weapon);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(combat.Motion, recipes.Id);
const swings = blk: {
    var table: std.enums.EnumArray(combat.Weapon, Swings) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        const pick = weapon_sounds.get(weapon);
        var own: Swings = .initFill(pick.swing);
        for (std.meta.fieldNames(@TypeOf(pick.motions))) |motion| {
            if (@field(pick.motions, motion)) |sound| own.set(@field(combat.Motion, motion), sound);
        }
        table.set(weapon, own);
    }
    break :blk table;
};

pub fn swing_of(weapon: combat.Weapon, motion: combat.Motion) recipes.Id {
    return swings.get(weapon).get(motion);
}

pub fn strike(scene: Scene, runs: *weapons.Runs, box: [4]f32) void {
    const spec = scene.player.spec();
    const weapon = scene.player.fighter();
    const had = scene.swing.landed or scene.swing.mobs.count() != 0;
    const honed = combat.leveled(
        spec.damage,
        scene.skilltree.blade_gain(weapon),
    ) + scene.edge.bonus(weapon);
    if (!scene.swing.kicked) {
        scene.swing.kicked = true;
        particles.graze(scene, box);
        clouds.cut(scene, box);
    }
    if (!scene.swing.landed and engine.vecmath.overlaps(box, Dummy.body(overworld.baked.dummy))) {
        scene.swing.landed = true;
        const side: i8 = switch (scene.player.dir) {
            .left => -1,
            .right => 1,
            else => if (scene.dummy.hits % 2 == 0) -1 else 1,
        };
        const damage = shears.damage(honed, false, scene.swing.second);
        hit_dummy(scene, side, damage, combat.weight(scene.player.move));
        const dummy = overworld.baked.dummy;
        const at = dummy + Dummy.hit_at;
        particles.blade_hit(scene, at, dummy[1] + Dummy.foot_dy, scene.player.feet_middle());
        scene.player.landed = true;
    }
    var met = scene.mobs.meet(box, .body, &scene.swing.mobs);
    while (met.next()) |i| {
        const from = scene.player.feet_middle();
        const back = shears.behind(scene, i, from);
        const base = honed + fight_classes.by_weapon.get(weapon).mob_bonus;
        const damage = shears.damage(base, back, scene.swing.second);
        const breaks = breaks_guard(weapon, scene.player.move, scene.mobs.state[i]);
        const poise = guard_break(scene, i, breaks, spec.poise);
        const sound = Reach.hit_sound(scene) orelse sounds_of(weapon).hit;
        const blow = Fatigue.blow_of(spec.motion, scene.player.move);
        const middle = scene.mobs.middle(i);
        particles.blade_hit(scene, middle, scene.mobs.foot_y(i), from);
        const weight = combat.weight(scene.player.move);
        const taken = hit_mob_plain(scene, i, blow, weight, damage, poise, from, sound);
        if (taken > 0) if (Reach.bell_under(scene)) |bell| scene.play_at(bell, middle[0]);
        if (scene.player.move == .riposte) {
            const left: u16 = @intCast(spec.total() - scene.player.mode_ticks);
            scene.mobs.keep_down(i, left + combat.riposte_lead);
        }
        const collapses = breaks and scene.mobs.open(i) and perks.long_collapse(scene, weapon);
        if (collapses) perks.collapse(scene, i);
        scene.player.landed = true;
        if (taken > 0) weapons.cut(scene, runs, weapon, i, from, back);
        if (taken > 0) runs.knocks.struck(scene, i, spec, from);
    }
    const first_landed = !had and (scene.swing.landed or scene.swing.mobs.count() != 0);
    if (first_landed) {
        scene.edge.landed(weapon, scene.player.move);
        if (scene.edge.honed and perks.hedge_wall(scene, weapon)) runs.hedge.raise(scene, box);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const missed = scene.progress.gone.isSet(i) or
            !engine.vecmath.overlaps(box, object_box(spot));
        if (missed) continue;
        if (overworld.baked.obj_kind[i] == .rock) {
            if (scene.swing.rang) continue;
            scene.swing.rang = true;
            const foot = spot[1] + engine.layout.tile_px - 1;
            const middle = spot + @as(@Vector(2, f32), @splat(half_tile));
            particles.blade_hit(scene, middle, foot, scene.player.feet_middle());
        }
        _ = hit_object(scene, i);
    }
}

pub fn hit_dummy(scene: Scene, side: i8, damage: u16, weight: combat.Weight) void {
    const dummy = overworld.baked.dummy;
    scene.dummy.hit(side);
    impact_by(scene, weight, false);
    const at = dummy + Dummy.hit_at;
    const foot = dummy[1] + Dummy.foot_dy;
    const from = @Vector(2, f32){
        at[0] - @as(f32, @floatFromInt(side)) * engine.layout.tile_px,
        at[1],
    };
    const halves = damage / fight_hp.half_heart;
    particles.spray_off(scene.parts, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    particles.spray_off(scene.parts, .chaff, at, foot, from, 3 + @as(usize, halves));
    const pan = sfx.pan_of(at[0] - scene.player.feet_middle()[0]);
    scene.hit_cue(.thwack, scene.kit().hit.get(.dummy), pan);
}

pub fn hit_mob(
    scene: Scene,
    i: usize,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    return hit_mob_plain(scene, i, .push, weight, damage, poise, from, sound);
}

pub fn hit_mob_plain(
    scene: Scene,
    i: usize,
    blow: Fatigue.Blow,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, f32),
    sound: recipes.Id,
) u16 {
    const middle = scene.mobs.middle(i);
    const before = scene.mobs.hp[i];
    const hit = scene.mobs.hit_by(i, from, damage, poise, blow);
    const taken = before - scene.mobs.hp[i];
    const foot = scene.mobs.foot_y(i);
    if (hit == .clink) {
        const own = sounds_of(scene.player.fighter()).clink;
        const mob_clink: recipes.Id = if (scene.mobs.kind[i] == .crab) .crab_clink else .clink;
        const clink = own orelse mob_clink;
        particles.spark_off(scene.parts, middle, foot, from, 8);
        scene.play_at(clink, middle[0]);
        scene.juice.hit_stop = clink_stop_ticks;
        return 0;
    }
    const heard: ?recipes.Id = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        else => null,
    };
    if (heard) |heard_id| scene.play_at(heard_id, middle[0]);
    if (hit == .rolled) {
        scene.parts.burst(.dust, .{ middle[0], foot + 1 }, 1, 6, 1.0, 0.2);
        scene.juice.hit_stop = clink_stop_ticks;
        return 0;
    }
    const down = hit == .down;
    const plates = scene.mobs.fatigue[i];
    if (plates.ago == 0) plate_off(scene, plates.news, middle, foot, from);
    impact_by(scene, weight, down or hit == .broke);
    const halves = taken / fight_hp.half_heart;
    particles.spark_off(scene.parts, middle, foot, from, 5 + @as(usize, halves));
    particles.spray_off(scene.parts, .oil, middle, foot, from, 2 + @as(usize, halves));
    const pan = sfx.pan_of(middle[0] - scene.player.feet_middle()[0]);
    if (!down) {
        scene.hit_cue(sound, scene.kit().hit.get(.mob), pan);
        return taken;
    }
    wreck(scene, i);
    return taken;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(scene: Scene, j: usize, harm: u16, from: @Vector(2, f32), sparks: usize) void {
    const mobs = scene.mobs;
    if (!mobs.alive(j)) return;
    const at = mobs.middle(j);
    particles.spark_off(scene.parts, at, mobs.foot_y(j), from, sparks);
    if (mobs.hit(j, from, harm, mobs.row(j).poise) == .down) wreck(scene, j);
}

/// mob i falls: the down sound, scrap and oil burst off, its wreck sound, maybe a soda
pub fn wreck(scene: Scene, i: usize) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const pan = sfx.pan_of(middle[0] - scene.player.feet_middle()[0]);
    scene.put(.mob_down, engine.Mixer.full, pan, 0);
    particles.burst_off(scene.parts, .scrap, middle, foot, 8, 1.4);
    particles.burst_off(scene.parts, .oil, middle, foot, 4, 1.1);
    scene.parts.burst(.spark, .{ middle[0], foot + 1 }, foot - middle[1], 10, 1.4, 1.6);
    const sound = mob_cues.wreck_sound(scene.mobs.kind[i]);
    if (scene.mobs.kind[i] == .tripod) {
        const lens = tripod.lens_at(scene.mobs, i);
        const ground = scene.mobs.feet(i);
        scene.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    scene.play_at(sound, middle[0]);
    if (i % soda_every_mob == 0) carry.spawn_drop(scene, .{ middle[0] - 8, middle[1] - 8 }, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(
    scene: Scene,
    news: Fatigue.Mark,
    middle: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
) void {
    switch (news) {
        .cracked, .crazed => {
            scene.play_at(.plate_crack, middle[0]);
            particles.spark_off(scene.parts, middle, foot, from, crack_sparks);
        },
        .snapped => {
            scene.play_at(.plate_snap, middle[0]);
            particles.burst_off(scene.parts, .scrap, middle, foot, snap_scrap, 1.3);
        },
        else => {},
    }
}

// a guard breaking class's heavy into a tucked or braced mob
fn breaks_guard(weapon: combat.Weapon, move: combat.Move, state: mob_types.State) bool {
    const guarded = state == .guard or state == .brace;
    return fight_classes.by_weapon.get(weapon).guard_break and combat.is_heavy(move) and guarded;
}

// a breaking blow takes the mob's whole bar and more than its guard holds
fn guard_break(scene: Scene, i: usize, breaks: bool, poise: u8) u8 {
    if (!breaks) return poise;
    const holds = if (scene.mobs.row(i).guard) |guard| guard.holds else 0;
    return @max(poise, scene.mobs.poise[i], holds);
}

// Hedge wall, the Hedgecutter's level 3 perk (kb/design/weapons.txt class perks)
pub const hit_stop_ticks = 3;
pub const impact_ticks = 2;
pub const shake_ticks = 6;

test "exhaustive: guard break: only a class's heavies into a tuck or brace break the bar" {
    const Game = @import("../../Game.zig");
    try @import("engine").exhaustive.optimized_only();
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    const holds = game.mobs.row(0).guard.?.holds;
    for (std.enums.values(combat.Weapon)) |weapon| for (std.enums.values(combat.Move)) |move| {
        for (std.enums.values(mob_types.State)) |state| for (0..13) |poise| for (0..13) |bar| {
            const blow_poise: u8 = @intCast(poise);
            game.mobs.poise[0] = @intCast(bar);
            const breaks = breaks_guard(weapon, move, state);
            const out = guard_break(game.make_scene(), 0, breaks, blow_poise);
            const guarded = state == .guard or state == .brace;
            const class_breaks = fight_classes.by_weapon.get(weapon).guard_break;
            try std.testing.expectEqual(breaks, class_breaks and combat.is_heavy(move) and guarded);
            try std.testing.expect(out >= blow_poise);
            if (!breaks) try std.testing.expectEqual(blow_poise, out);
            if (breaks) try std.testing.expect(out >= bar and out >= holds);
        };
    };
    try std.testing.expect(fight_classes.by_weapon.get(.bridgebreaker).guard_break);
}

/// every body within `radius` of `at` takes a blast: the dummy, the mobs, the objects; the
/// mobs still standing after it, as bits
pub fn burst_at(scene: Scene, at: @Vector(2, f32), radius: f32, damage: u16, poise: u8) Mobs.Set {
    const dummy = Dummy.feet(overworld.baked.dummy);
    if (engine.vecmath.near(dummy, at, radius)) {
        hit_dummy(scene, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: Mobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !engine.vecmath.near(
            scene.mobs.middle(i),
            at,
            radius,
        )) continue;
        _ = hit_mob(scene, i, .heavy, damage, poise, at, .clank);
        if (scene.mobs.alive(i)) standing.set(i);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const middle = @Vector(2, f32){ spot[0] + half_tile, spot[1] + 10 };
        if (scene.progress.gone.isSet(i) or !engine.vecmath.near(middle, at, radius)) continue;
        _ = hit_object(scene, i);
    }
    return standing;
}

pub fn impact_by(scene: Scene, weight: combat.Weight, felled: bool) void {
    const feel = feels.get(weight);
    const extra: u8 = if (felled) down_stop else 0;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @min(feel.stop + extra, max_stop));
    scene.juice.shake = @max(scene.juice.shake, feel.shake);
    if (feel.flash) scene.juice.impact = impact_ticks;
}

pub fn hit_object(scene: Scene, i: usize) bool {
    const spot = overworld.baked.obj_pos[i];
    switch (overworld.baked.obj_kind[i]) {
        .bush => carry.cut_bush(scene, i),
        .pot => {
            carry.remove_object(scene, i);
            const foot = spot[1] + engine.layout.tile_px - 1;
            particles.burst_off(
                scene.parts,
                .shard,
                .{ spot[0] + half_tile, spot[1] + 10 },
                foot,
                6,
                1,
            );
            const ground = [2]f32{ spot[0] + half_tile, spot[1] + engine.layout.tile_px };
            scene.parts.burst(.dust, ground, 1, 3, 0.4, 0.2);
            scene.sounds.insert(.shatter);
        },
        .rock => {
            const at = spot + @as(@Vector(2, f32), @splat(half_tile));
            const foot = spot[1] + engine.layout.tile_px - 1;
            particles.spark_off(scene.parts, at, foot, scene.player.feet_middle(), 8);
            const pan = sfx.pan_of(spot[0] + half_tile - scene.player.feet_middle()[0]);
            scene.hit_cue(.clink, scene.kit().hit.get(.rock), pan);
            scene.juice.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

pub fn cast(scene: Scene, runs: *weapons.Runs, spell: combat.Cast) void {
    switch (spell) {
        // the cannon's shot flies with its art (forms/cyborg.zig drawn); until then no arm casts it
        .none, .shot => {},
        .fork => Thunder.fork(scene, &runs.zaps, 1),
        .fork_big => Thunder.fork(scene, &runs.zaps, 2),
        .strike, .strike_big => runs.thunder.call(scene, spell == .strike_big),
        .twin_balls => fire.twin(scene),
        .fire_circle => fire.toggle(&runs.fire_circle, scene),
        .inferno => fire.throw(scene),
        .howl => howl.cast(scene),
    }
}

pub fn object_box(spot: @Vector(2, f32)) [4]f32 {
    return .{ spot[0] + object_inset, spot[1] + object_inset, object_size, object_size };
}

pub fn riposte_target(scene: Scene) ?usize {
    const box = scene.player.reach_box(fight_classes.spec(scene.player.fighter(), .riposte));
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.open(i) and engine.vecmath.overlaps(box, scene.mobs.body_of(i))) return i;
    }
    return null;
}
