//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");

/// a thing a blow, a chain or a shot can hit
pub const Target = union(enum) {
    dummy,
    mob: u8,
    object: u16,

    pub fn middle(self: Target, mobs: *const EntityMobs) engine_fixed.Vec {
        return switch (self) {
            .mob => |i| mobs.middle(i),
            .dummy => box_middle(EntityDummy.body(overworld.baked.dummy)),
            .object => |i| box_middle(object_box(overworld.baked.obj_pos[i])),
        };
    }
};

const half_tile = engine_shader_layout.tile_px / 2;
const overworld = @import("../../overworld.zig");
const recipe = @import("recipe");
const EntityMobs = @import("../../entity/Mobs.zig");
const EntityMobFatigue = @import("../../entity/mob/Fatigue.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_class = @import("../../fight/class.zig");
const FightSounds = @import("../../fight/Sounds.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const fx_particle = @import("../fx/particle.zig");
const fx_numbers = @import("../fx/numbers.zig");
const fx_combo = @import("../fx/combo.zig");
const FxNumbers = @import("../../fx/Numbers.zig");
const carry = @import("carry.zig");
const Scene = @import("../Scene.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entity_mob_cue = @import("../../entity/mob/cue.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");
const fight_hp = @import("../../fight/hp.zig");
const down_stop = 3;
pub const max_stop = 9;
const Feel = struct { stop: u8, shake: u8, flash: bool };
const feels = std.EnumArray(fight_combat.Weight, Feel).init(.{
    .graze = .{ .stop = 0, .shake = 0, .flash = false },
    .light = .{ .stop = hit_stop_ticks, .shake = shake_ticks, .flash = false },
    .heavy = .{ .stop = 5, .shake = 9, .flash = true },
    .big = .{ .stop = 7, .shake = 12, .flash = true },
});
const clink_stop_ticks = 2;
// an object's hit box in its tile, px
const object_inset = 2;
const object_size = 12;
const soda_every_mob = 2;
pub const crack_sparks = 3;
const snap_scrap = 6;

// the sounds of each weapon class (its fight file's `sounds`)
const weapon_sounds = blk: {
    var table: std.enums.EnumArray(fight_combat.Weapon, FightSounds) = undefined;
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        table.set(weapon, fight_class.files.get(weapon).sounds);
    }
    break :blk table;
};

pub fn sounds_of(weapon: fight_combat.Weapon) *const FightSounds {
    return weapon_sounds.getPtrConst(weapon);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(fight_combat.Motion, recipe.Id);
const swings = blk: {
    var table: std.enums.EnumArray(fight_combat.Weapon, Swings) = undefined;
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        const pick = weapon_sounds.get(weapon);
        var own: Swings = .initFill(pick.swing);
        for (std.meta.fieldNames(@TypeOf(pick.motions))) |motion| {
            if (@field(
                pick.motions,
                motion,
            )) |sound| own.set(@field(fight_combat.Motion, motion), sound);
        }
        table.set(weapon, own);
    }
    break :blk table;
};

pub fn swing_of(weapon: fight_combat.Weapon, motion: fight_combat.Motion) recipe.Id {
    return swings.getPtrConst(weapon).get(motion);
}

/// what the blade level adds under the class's swings and blows
pub fn layer_of(scene: Scene, weapon: fight_combat.Weapon) FightSounds.Layer {
    return sounds_of(weapon).levels[scene.skilltree.blade_gain(weapon)];
}

pub fn hit_dummy(scene: Scene, side: i8, damage: u16, weight: fight_combat.Weight) void {
    const dummy = overworld.baked.dummy;
    scene.dummy.hit(side);
    impact_by(scene, weight, false);
    const at = engine_fixed.from_floats(dummy + EntityDummy.hit_at);
    const foot = engine_fixed.from_float(dummy[1] + EntityDummy.foot_dy);
    const from = at - engine_fixed.from_px(.{ side * engine_shader_layout.tile_px, 0 });
    const halves = damage / fight_hp.half_heart;
    fx_particle.spray_off(scene.parts, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    fx_particle.spray_off(scene.parts, .chaff, at, foot, from, 3 + @as(usize, halves));
    scene.hit_cue(.thwack, scene.kit().hit.get(.dummy), scene.pan_at(at[0]));
    fx_combo.landed(scene, at[0]);
}

pub fn hit_mob(
    scene: Scene,
    i: usize,
    weight: fight_combat.Weight,
    damage: u16,
    poise: u8,
    from: engine_fixed.Vec,
    sound: recipe.Id,
) u16 {
    return hit_mob_plain(scene, i, .push, weight, damage, poise, from, sound);
}

pub fn hit_mob_plain(
    scene: Scene,
    i: usize,
    blow: EntityMobFatigue.Blow,
    weight: fight_combat.Weight,
    damage: u16,
    poise: u8,
    from: engine_fixed.Vec,
    sound: recipe.Id,
) u16 {
    const middle = scene.mobs.middle(i);
    const before = scene.mobs.hp[i];
    const hit = scene.mobs.hit_by(i, from, damage, poise, blow);
    const taken = before - scene.mobs.hp[i];
    fx_numbers.lost(scene, i, .blow, taken, engine_fixed.unit_or(middle - from, .{ 0, 0 }));
    const foot = scene.mobs.foot_y(i);
    if (hit == .clink) {
        const own = sounds_of(scene.player.fighter()).clink;
        const clink = own orelse scene.mobs.row(i).clink_sound;
        fx_particle.spark_off(scene.parts, middle, foot, from, 8);
        scene.play_at(clink, middle[0]);
        scene.juice.hit_stop = clink_stop_ticks;
        return 0;
    }
    const heard: ?recipe.Id = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        .none, .clink, .chip, .broke, .down, .wound, .cracked, .hauled => null,
    };
    if (heard) |heard_id| scene.play_at(heard_id, middle[0]);
    if (hit == .rolled) {
        const dust = engine_fixed.to_float(.{ middle[0], foot + engine_fixed.one });
        scene.parts.burst(.dust, dust, 1, 6, 1.0, 0.2);
        scene.juice.hit_stop = clink_stop_ticks;
        return 0;
    }
    fx_combo.landed(scene, middle[0]);
    const down = hit == .down;
    const plates = scene.mobs.fatigue[i];
    if (plates.ago == 0) plate_off(scene, plates.news, middle, foot, from);
    impact_by(scene, weight, down or hit == .broke);
    const halves = taken / fight_hp.half_heart;
    fx_particle.spark_off(scene.parts, middle, foot, from, 5 + @as(usize, halves));
    fx_particle.spray_off(scene.parts, .oil, middle, foot, from, 2 + @as(usize, halves));
    if (!down) {
        scene.hit_cue(sound, scene.kit().hit.get(.mob), scene.pan_at(middle[0]));
        return taken;
    }
    wreck(scene, i);
    return taken;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(scene: Scene, j: usize, harm: u16, from: engine_fixed.Vec, sparks: usize) void {
    const mobs = scene.mobs;
    if (!mobs.alive(j)) return;
    const at = mobs.middle(j);
    fx_particle.spark_off(scene.parts, at, mobs.foot_y(j), from, sparks);
    const before = mobs.hp[j];
    const hit = mobs.hit(j, from, harm, mobs.row(j).poise);
    const away = engine_fixed.unit_or(at - from, .{ 0, 0 });
    fx_numbers.lost(scene, j, .blow, before - mobs.hp[j], away);
    if (hit == .down) wreck(scene, j);
}

/// mob i drained of `hp` by `source` (no blow, no stagger); true when it fell
pub fn drain(scene: Scene, i: usize, hp: u16, source: FxNumbers.Source) bool {
    const before = scene.mobs.hp[i];
    const fell = scene.mobs.drain(i, hp);
    fx_numbers.lost(scene, i, source, before - scene.mobs.hp[i], .{ 0, 0 });
    if (fell) wreck(scene, i);
    return fell;
}

/// maybe a soda drops
pub fn wreck(scene: Scene, i: usize) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.numbers.end_mob(@intCast(i), engine_fixed.to_float(middle));
    scene.put(.mob_down, EngineAudioMixer.full, scene.pan_at(middle[0]), 0);
    fx_particle.burst_off(scene.parts, .scrap, middle, foot, 8, 1.4);
    fx_particle.burst_off(scene.parts, .oil, middle, foot, 4, 1.1);
    const at = engine_fixed.to_float(middle);
    const ground_y = engine_fixed.float_of(foot);
    scene.parts.burst(.spark, .{ at[0], ground_y + 1 }, ground_y - at[1], 10, 1.4, 1.6);
    const sound = entity_mob_cue.wreck_sound(scene.mobs.kind[i]);
    if (scene.mobs.row(i).beam != null) {
        const lens = entity_mob_tripod.lens_at(scene.mobs, i);
        const ground = engine_fixed.to_float(scene.mobs.feet(i));
        scene.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    scene.play_at(sound, middle[0]);
    const drop = middle - engine_fixed.from_px(@splat(8));
    if (i % soda_every_mob == 0) carry.spawn_drop(scene, drop, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(
    scene: Scene,
    news: EntityMobFatigue.Mark,
    middle: engine_fixed.Vec,
    foot: i32,
    from: engine_fixed.Vec,
) void {
    switch (news) {
        .cracked, .crazed => {
            scene.play_at(.plate_crack, middle[0]);
            fx_particle.spark_off(scene.parts, middle, foot, from, crack_sparks);
        },
        .snapped => {
            scene.play_at(.plate_snap, middle[0]);
            fx_particle.burst_off(scene.parts, .scrap, middle, foot, snap_scrap, 1.3);
        },
        .none, .loaded, .hardened, .softened, .bare => {},
    }
}

// a guard breaking class's heavy into a tucked or braced mob
pub fn breaks_guard(
    weapon: fight_combat.Weapon,
    move: fight_combat.Move,
    state: entity_mob.State,
) bool {
    const guarded = state == .guard or state == .brace;
    return fight_class.by_weapon.getPtrConst(weapon).guard_break and fight_combat.is_heavy(move) and
        guarded;
}

// a breaking blow takes the mob's whole bar and more than its guard holds
pub fn guard_break(scene: Scene, i: usize, breaks: bool, poise: u8) u8 {
    if (!breaks) return poise;
    const holds = if (scene.mobs.row(i).guard) |guard| guard.holds else 0;
    return @max(poise, scene.mobs.poise[i], holds);
}

pub const hit_stop_ticks = 3;
pub const impact_ticks = 2;
pub const shake_ticks = 6;
const deepen_shake = 2;

test "exhaustive: guard break: only a class's heavies into a tuck or brace break the bar" {
    const Game = @import("../../Game.zig");
    try @import("engine:dev/exhaustive.zig").optimized_only();
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    const holds = game.mobs.row(0).guard.?.holds;
    const weapons = std.enums.values(fight_combat.Weapon);
    const moves = std.enums.values(fight_combat.Move);
    const states = std.enums.values(entity_mob.State);
    for (weapons) |weapon| for (moves) |move| {
        for (states) |state| for (0..13) |poise| for (0..13) |bar| {
            const blow_poise: u8 = @intCast(poise);
            game.mobs.poise[0] = @intCast(bar);
            const breaks = breaks_guard(weapon, move, state);
            const out = guard_break(game.make_scene(), 0, breaks, blow_poise);
            const guarded = state == .guard or state == .brace;
            const class_breaks = fight_class.by_weapon.getPtrConst(weapon).guard_break;
            try std.testing.expectEqual(
                breaks,
                class_breaks and fight_combat.is_heavy(move) and guarded,
            );
            try std.testing.expect(out >= blow_poise);
            if (!breaks) try std.testing.expectEqual(blow_poise, out);
            if (breaks) try std.testing.expect(out >= bar and out >= holds);
        };
    };
    try std.testing.expect(fight_class.by_weapon.get(.bridgebreaker).guard_break);
}

/// the dummy, the mobs, the objects; returns the mobs still standing after it, as bits
pub fn burst_at(
    scene: Scene,
    at: engine_fixed.Vec,
    radius: i32,
    damage: u16,
    poise: u8,
    sound: recipe.Id,
) EntityMobs.Set {
    const dummy = engine_fixed.from_floats(EntityDummy.feet(overworld.baked.dummy));
    if (engine_fixed.within(dummy, at, radius)) {
        hit_dummy(scene, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: EntityMobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        const near = engine_fixed.within(scene.mobs.middle(i), at, radius);
        if (!scene.mobs.alive(i) or !near) continue;
        _ = hit_mob(scene, i, .heavy, damage, poise, at, sound);
        if (scene.mobs.alive(i)) standing.set(i);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const middle = engine_fixed.from_floats(spot) + engine_fixed.from_px(.{ half_tile, 10 });
        if (scene.progress.gone.isSet(i) or !engine_fixed.within(middle, at, radius)) continue;
        _ = hit_object(scene, i);
    }
    return standing;
}

/// a blow's impact held `ticks` longer than its weight's (Dreck's plunge by its level): the
/// freeze never past `max_stop`, the shake `deepen_shake` px a tick more, the flash only on a
/// weight that flashes
pub fn deepen(scene: Scene, weight: fight_combat.Weight, ticks: u8) void {
    const feel = feels.get(weight);
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @min(feel.stop + ticks, max_stop));
    scene.juice.shake = @max(scene.juice.shake, feel.shake + deepen_shake * ticks);
    if (feel.flash) scene.juice.impact = @max(scene.juice.impact, impact_ticks + ticks);
}

fn impact_by(scene: Scene, weight: fight_combat.Weight, felled: bool) void {
    const feel = feels.get(weight);
    const extra: u8 = if (felled) down_stop else 0;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @min(feel.stop + extra, max_stop));
    scene.juice.shake = @max(scene.juice.shake, feel.shake);
    if (feel.flash) scene.juice.impact = impact_ticks;
}

pub fn hit_object(scene: Scene, i: usize) bool {
    const spot = overworld.baked.obj_pos[i];
    const corner = engine_fixed.from_floats(spot);
    const foot = corner[1] + engine_fixed.from_px(.{ 0, engine_shader_layout.tile_px - 1 })[1];
    switch (overworld.baked.obj_kind[i]) {
        .bush => carry.cut_bush(scene, i),
        .pot => {
            carry.remove_object(scene, i);
            const shards = corner + engine_fixed.from_px(.{ half_tile, 10 });
            fx_particle.burst_off(scene.parts, .shard, shards, foot, 6, 1);
            const ground = [2]f32{ spot[0] + half_tile, spot[1] + engine_shader_layout.tile_px };
            scene.parts.burst(.dust, ground, 1, 3, 0.4, 0.2);
            scene.sounds.insert(.shatter);
        },
        .rock => {
            const at = corner + engine_fixed.from_px(@splat(half_tile));
            fx_particle.spark_off(scene.parts, at, foot, scene.player.feet_middle(), 8);
            scene.hit_cue(.clink, scene.kit().hit.get(.rock), scene.pan_at(at[0]));
            scene.juice.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

// shortcut: the dummy's and objects' boxes stay px floats until fp-boxes
fn box_middle(box: [4]f32) engine_fixed.Vec {
    return engine_fixed.from_floats(engine_vecmath.middle(box));
}

pub fn object_box(spot: @Vector(2, f32)) [4]f32 {
    return .{ spot[0] + object_inset, spot[1] + object_inset, object_size, object_size };
}

pub fn riposte_target(scene: Scene) ?usize {
    const box = scene.player.reach_box(fight_class.spec(scene.player.fighter(), .riposte));
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.open(i) and engine_vecmath.overlaps(box, scene.mobs.body_of(i))) return i;
    }
    return null;
}
