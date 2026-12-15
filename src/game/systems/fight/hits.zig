//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");

/// a thing a blow, a chain or a shot can hit
pub const Target = union(enum) {
    dummy,
    mob: u8,
    object: u16,

    pub fn middle(self: Target, mobs: *const EntitiesMobs) @Vector(2, f32) {
        return switch (self) {
            .mob => |i| mobs.middle(i),
            .dummy => engine_vecmath.middle(EntitiesDummy.body(overworld.baked.dummy)),
            .object => |i| engine_vecmath.middle(object_box(overworld.baked.obj_pos[i])),
        };
    }
};

const half_tile = engine_shaders_layout.tile_px / 2;
const overworld = @import("../../overworld.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const EntitiesMobsFatigue = @import("../../entities/mobs/Fatigue.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const FightSounds = @import("../../fight/Sounds.zig");
const entities_mobs_tripod = @import("../../entities/mobs/tripod.zig");
const fx_particles = @import("../fx/particles.zig");
const carry = @import("carry.zig");
const Scene = @import("../Scene.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const entities_mobs_cues = @import("../../entities/mobs/cues.zig");
const entities_mobs_types = @import("../../entities/mobs/types.zig");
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
// the nova reaches this far from the caster's feet
const object_inset = 2;
const object_size = 12;
const soda_every_mob = 2;
pub const crack_sparks = 3;
const snap_scrap = 6;

// the sounds of each weapon class (its fight file's `sounds`)
const weapon_sounds = blk: {
    var table: std.enums.EnumArray(fight_combat.Weapon, FightSounds) = undefined;
    for (std.enums.values(fight_combat.Weapon)) |weapon| {
        table.set(weapon, fight_classes.files.get(weapon).sounds);
    }
    break :blk table;
};

pub fn sounds_of(weapon: fight_combat.Weapon) FightSounds {
    return weapon_sounds.get(weapon);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(fight_combat.Motion, recipes.Id);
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

pub fn swing_of(weapon: fight_combat.Weapon, motion: fight_combat.Motion) recipes.Id {
    return swings.get(weapon).get(motion);
}

pub fn hit_dummy(scene: Scene, side: i8, damage: u16, weight: fight_combat.Weight) void {
    const dummy = overworld.baked.dummy;
    scene.dummy.hit(side);
    impact_by(scene, weight, false);
    const at = dummy + EntitiesDummy.hit_at;
    const foot = dummy[1] + EntitiesDummy.foot_dy;
    const from = @Vector(2, f32){
        at[0] - @as(f32, @floatFromInt(side)) * engine_shaders_layout.tile_px,
        at[1],
    };
    const halves = damage / fight_hp.half_heart;
    fx_particles.spray_off(scene.parts, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    fx_particles.spray_off(scene.parts, .chaff, at, foot, from, 3 + @as(usize, halves));
    const pan = audio_sfx.pan_of(at[0] - scene.player.feet_middle()[0]);
    scene.hit_cue(.thwack, scene.kit().hit.get(.dummy), pan);
}

pub fn hit_mob(
    scene: Scene,
    i: usize,
    weight: fight_combat.Weight,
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
    blow: EntitiesMobsFatigue.Blow,
    weight: fight_combat.Weight,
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
        fx_particles.spark_off(scene.parts, middle, foot, from, 8);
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
    fx_particles.spark_off(scene.parts, middle, foot, from, 5 + @as(usize, halves));
    fx_particles.spray_off(scene.parts, .oil, middle, foot, from, 2 + @as(usize, halves));
    const pan = audio_sfx.pan_of(middle[0] - scene.player.feet_middle()[0]);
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
    fx_particles.spark_off(scene.parts, at, mobs.foot_y(j), from, sparks);
    if (mobs.hit(j, from, harm, mobs.row(j).poise) == .down) wreck(scene, j);
}

/// mob i falls: the down sound, scrap and oil burst off, its wreck sound, maybe a soda
pub fn wreck(scene: Scene, i: usize) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const pan = audio_sfx.pan_of(middle[0] - scene.player.feet_middle()[0]);
    scene.put(.mob_down, EngineAudioMixer.full, pan, 0);
    fx_particles.burst_off(scene.parts, .scrap, middle, foot, 8, 1.4);
    fx_particles.burst_off(scene.parts, .oil, middle, foot, 4, 1.1);
    scene.parts.burst(.spark, .{ middle[0], foot + 1 }, foot - middle[1], 10, 1.4, 1.6);
    const sound = entities_mobs_cues.wreck_sound(scene.mobs.kind[i]);
    if (scene.mobs.kind[i] == .tripod) {
        const lens = entities_mobs_tripod.lens_at(scene.mobs, i);
        const ground = scene.mobs.feet(i);
        scene.parts.burst(.fleck, ground, ground[1] - lens[1], 9, 1.3, 1.2);
    }
    scene.play_at(sound, middle[0]);
    if (i % soda_every_mob == 0) carry.spawn_drop(scene, .{ middle[0] - 8, middle[1] - 8 }, .soda);
}

// a crack ticks and sheds a few sparks, a snap cracks loud and throws the plate's scrap
fn plate_off(
    scene: Scene,
    news: EntitiesMobsFatigue.Mark,
    middle: @Vector(2, f32),
    foot: f32,
    from: @Vector(2, f32),
) void {
    switch (news) {
        .cracked, .crazed => {
            scene.play_at(.plate_crack, middle[0]);
            fx_particles.spark_off(scene.parts, middle, foot, from, crack_sparks);
        },
        .snapped => {
            scene.play_at(.plate_snap, middle[0]);
            fx_particles.burst_off(scene.parts, .scrap, middle, foot, snap_scrap, 1.3);
        },
        else => {},
    }
}

// a guard breaking class's heavy into a tucked or braced mob
pub fn breaks_guard(
    weapon: fight_combat.Weapon,
    move: fight_combat.Move,
    state: entities_mobs_types.State,
) bool {
    const guarded = state == .guard or state == .brace;
    return fight_classes.by_weapon.get(weapon).guard_break and fight_combat.is_heavy(move) and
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

test "exhaustive: guard break: only a class's heavies into a tuck or brace break the bar" {
    const Game = @import("../../Game.zig");
    try @import("engine:dev/exhaustive.zig").optimized_only();
    var game = Game.init_plain();
    test_util.arena(&game, overworld.baked.mob_homes[0..1], &.{.crab});
    const holds = game.mobs.row(0).guard.?.holds;
    const weapons = std.enums.values(fight_combat.Weapon);
    const moves = std.enums.values(fight_combat.Move);
    const states = std.enums.values(entities_mobs_types.State);
    for (weapons) |weapon| for (moves) |move| {
        for (states) |state| for (0..13) |poise| for (0..13) |bar| {
            const blow_poise: u8 = @intCast(poise);
            game.mobs.poise[0] = @intCast(bar);
            const breaks = breaks_guard(weapon, move, state);
            const out = guard_break(game.make_scene(), 0, breaks, blow_poise);
            const guarded = state == .guard or state == .brace;
            const class_breaks = fight_classes.by_weapon.get(weapon).guard_break;
            try std.testing.expectEqual(
                breaks,
                class_breaks and fight_combat.is_heavy(move) and guarded,
            );
            try std.testing.expect(out >= blow_poise);
            if (!breaks) try std.testing.expectEqual(blow_poise, out);
            if (breaks) try std.testing.expect(out >= bar and out >= holds);
        };
    };
    try std.testing.expect(fight_classes.by_weapon.get(.bridgebreaker).guard_break);
}

/// every body within `radius` of `at` takes a blast: the dummy, the mobs, the objects; the
/// mobs still standing after it, as bits
pub fn burst_at(
    scene: Scene,
    at: @Vector(2, f32),
    radius: f32,
    damage: u16,
    poise: u8,
) EntitiesMobs.Set {
    const dummy = EntitiesDummy.feet(overworld.baked.dummy);
    if (engine_vecmath.near(dummy, at, radius)) {
        hit_dummy(scene, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: EntitiesMobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !engine_vecmath.near(
            scene.mobs.middle(i),
            at,
            radius,
        )) continue;
        _ = hit_mob(scene, i, .heavy, damage, poise, at, .clank);
        if (scene.mobs.alive(i)) standing.set(i);
    }
    for (overworld.baked.obj_pos, 0..) |spot, i| {
        const middle = @Vector(2, f32){ spot[0] + half_tile, spot[1] + 10 };
        if (scene.progress.gone.isSet(i) or !engine_vecmath.near(middle, at, radius)) continue;
        _ = hit_object(scene, i);
    }
    return standing;
}

pub fn impact_by(scene: Scene, weight: fight_combat.Weight, felled: bool) void {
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
            const foot = spot[1] + engine_shaders_layout.tile_px - 1;
            fx_particles.burst_off(
                scene.parts,
                .shard,
                .{ spot[0] + half_tile, spot[1] + 10 },
                foot,
                6,
                1,
            );
            const ground = [2]f32{ spot[0] + half_tile, spot[1] + engine_shaders_layout.tile_px };
            scene.parts.burst(.dust, ground, 1, 3, 0.4, 0.2);
            scene.sounds.insert(.shatter);
        },
        .rock => {
            const at = spot + @as(@Vector(2, f32), @splat(half_tile));
            const foot = spot[1] + engine_shaders_layout.tile_px - 1;
            fx_particles.spark_off(scene.parts, at, foot, scene.player.feet_middle(), 8);
            const pan = audio_sfx.pan_of(spot[0] + half_tile - scene.player.feet_middle()[0]);
            scene.hit_cue(.clink, scene.kit().hit.get(.rock), pan);
            scene.juice.hit_stop = clink_stop_ticks;
            return false;
        },
    }
    return true;
}

pub fn object_box(spot: @Vector(2, f32)) [4]f32 {
    return .{ spot[0] + object_inset, spot[1] + object_inset, object_size, object_size };
}

pub fn riposte_target(scene: Scene) ?usize {
    const box = scene.player.reach_box(fight_classes.spec(scene.player.fighter(), .riposte));
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.open(i) and engine_vecmath.overlaps(box, scene.mobs.body_of(i))) return i;
    }
    return null;
}
