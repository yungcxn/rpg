//! what the player's blows, bolts and spells hit: dummy, mobs and objects

const std = @import("std");
const fixed = @import("engine:fixed.zig");

/// a thing a blow, a chain or a shot can hit
pub const Target = union(enum) {
    dummy,
    mob: u8,
    object: u16,

    pub fn middle(self: Target, mobs: *const Mobs) @Vector(2, i32) {
        return switch (self) {
            .mob => |i| mobs.middle(i),
            .dummy => fixed.middle(Dummy.body(game_overworld.built.dummy)),
            .object => |i| fixed.middle(object_box(game_overworld.built.obj_pos[i])),
        };
    }
};

const half_tile = layout.tile_px / 2;
const game_overworld = @import("../../overworld.zig");
const recipe = @import("recipe");
const Mobs = @import("../../entity/Mobs.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const Sounds = @import("../../fight/Sounds.zig");
const entity_mob_tripod = @import("../../entity/mob/tripod.zig");
const system_fx_particle = @import("../fx/particle.zig");
const fx_numbers = @import("../fx/numbers.zig");
const fx_combo = @import("../fx/combo.zig");
const Numbers = @import("../../fx/Numbers.zig");
const fight_carry = @import("carry.zig");
const statue = @import("statue.zig");
const Scene = @import("../Scene.zig");
const Dummy = @import("../../entity/Dummy.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const layout = @import("engine:shader/layout.zig");
const cue = @import("../../entity/mob/cue.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");
const hp = @import("../../fight/hp.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const down_stop = 3;
const Feel = struct { stop: u8, shake: u8, flash: bool };
const feels = std.EnumArray(combat.Weight, Feel).init(.{
    .graze = .{ .stop = 0, .shake = 0, .flash = false },
    .flown = .{ .stop = 0, .shake = flown_shake, .flash = false },
    .light = .{ .stop = hit_stop_ticks, .shake = shake_ticks, .flash = false },
    .heavy = .{ .stop = 5, .shake = 9, .flash = true },
    .big = .{ .stop = 7, .shake = 12, .flash = true },
});
const flown_shake = 3;
const clink_stop_ticks = 2;
// a thing is met before its solid tile stops what comes at it: a px more than the tile all round
const object_over = 1;
const object_size = layout.tile_px + 2 * object_over;
const soda_every_mob = 2;
pub const crack_sparks = 3;
const split_scrap = 6;

// the sounds of each weapon class (its fight file's `sounds`)
const weapon_sounds = blk: {
    var table: std.enums.EnumArray(combat.Weapon, Sounds) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        table.set(weapon, class.files.get(weapon).sounds);
    }
    break :blk table;
};

pub fn sounds_of(weapon: combat.Weapon) *const Sounds {
    return weapon_sounds.getPtrConst(weapon);
}

// the swing a class's move starts with: its motion's own (a row field by the motion's name),
// else the class's plain swing
const Swings = std.enums.EnumArray(combat.Motion, recipe.Id);
const swings = blk: {
    @setEvalBranchQuota(10_000);
    var table: std.enums.EnumArray(combat.Weapon, Swings) = undefined;
    for (std.enums.values(combat.Weapon)) |weapon| {
        const pick = weapon_sounds.get(weapon);
        var own: Swings = .initFill(pick.swing);
        for (std.meta.fieldNames(@TypeOf(pick.motions))) |motion| {
            if (@field(
                pick.motions,
                motion,
            )) |sound| own.set(@field(combat.Motion, motion), sound);
        }
        table.set(weapon, own);
    }
    break :blk table;
};

pub fn swing_of(weapon: combat.Weapon, motion: combat.Motion) recipe.Id {
    return swings.getPtrConst(weapon).get(motion);
}

/// what the blade level adds under the class's swings and blows
pub fn layer_of(scene: Scene, weapon: combat.Weapon) Sounds.Layer {
    return sounds_of(weapon).levels[scene.skilltree.blade_gain(weapon)];
}

pub fn hit_dummy(scene: Scene, side: i8, damage: u16, weight: combat.Weight) void {
    const dummy = game_overworld.built.dummy;
    scene.dummy.hit(side);
    if (whitens(scene)) scene.dummy.whitened.strike(scene.tick);
    impact_by(scene, weight, false);
    const at = Dummy.hit_point(dummy);
    const foot = Dummy.ground(dummy);
    const from = at - fixed.from_px(.{ side * layout.tile_px, 0 });
    const halves = damage / hp.half_heart;
    system_fx_particle.spray_off(scene.parts, .straw, at, foot, from, 4 + 2 * @as(usize, halves));
    system_fx_particle.spray_off(scene.parts, .chaff, at, foot, from, 3 + @as(usize, halves));
    scene.hit_cue(.thwack, scene.kit().hit.get(.dummy), scene.pan_at(at[0]));
    fx_combo.landed(scene, at[0]);
}

/// a player's blow on mob i; true when it went in, also into the sliver a shield holds
pub fn hit_mob(
    scene: Scene,
    i: usize,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, i32),
    sound: ?recipe.Id,
) bool {
    return goes_in(scene, i, weight, damage, poise, from, sound) and damage > 0;
}

/// as hit_mob, true for a blow of no harm too: what kills may fall due later
pub fn goes_in(
    scene: Scene,
    i: usize,
    weight: combat.Weight,
    damage: u16,
    poise: u8,
    from: @Vector(2, i32),
    sound: ?recipe.Id,
) bool {
    if (scene.mobs.aloft(i)) return false;
    const middle = scene.mobs.middle(i);
    const before = scene.mobs.hp[i];
    const hit = scene.mobs.hit(i, from, damage, poise);
    const taken = before - scene.mobs.hp[i];
    fx_numbers.lost(scene, i, .blow, taken, fixed.unit_or(middle - from, .{ 0, 0 }));
    const foot = scene.mobs.foot_y(i);
    if (hit == .clink) {
        const own = sounds_of(scene.player.fighter()).clink;
        const clink = own orelse scene.mobs.row(i).clink_sound;
        system_fx_particle.spark_off(scene.parts, middle, foot, from, 8);
        scene.play_at(clink, middle[0]);
        if (weight != .flown) scene.juice.hit_stop = clink_stop_ticks;
        return false;
    }
    const heard: ?recipe.Id = switch (hit) {
        .rolled => .wheel_roll,
        .turned => .banger_turn,
        .slipped, .toppled => .tripod_slip,
        .none, .clink, .chip, .broke, .down, .wound, .cracked, .hauled => null,
    };
    if (heard) |heard_id| scene.play_at(heard_id, middle[0]);
    if (hit == .rolled) {
        scene.parts.burst(.dust, .{ middle[0], foot + fixed.one }, 1, 6, 1.0, 0.2);
        if (weight != .flown) scene.juice.hit_stop = clink_stop_ticks;
        return false;
    }
    fx_combo.landed(scene, middle[0]);
    if (whitens(scene)) scene.mobs.whitened[i].strike(scene.tick);
    const down = hit == .down;
    impact_by(scene, weight, down or hit == .broke);
    if (weight == .flown) scene.mobs.jolted[i] = scene.tick;
    // a hot shield's end takes all its hp at once: it sheds no more than the blow was worth
    const halves = @min(taken, damage) / hp.half_heart;
    if (!draws_own_hits(scene)) {
        system_fx_particle.spark_off(scene.parts, middle, foot, from, 5 + @as(usize, halves));
        const drops = 2 + @as(usize, halves);
        system_fx_particle.spray_off(scene.parts, bled(scene, i), middle, foot, from, drops);
    }
    if (!down) {
        if (sound) |own| scene.hit_cue(own, scene.kit().hit.get(.mob), scene.pan_at(middle[0]));
    } else wreck(scene, i);
    return true;
}

/// mob j struck by another's blow, blast or beam from `from`: a full hit through its poise;
/// felled it falls as a player's blow would fell it
pub fn mob_blow(scene: Scene, j: usize, harm: u16, from: @Vector(2, i32), sparks: usize) void {
    knocked(scene, j, harm, scene.mobs.row(j).poise, from, sparks);
}

/// as `mob_blow`, its poise holds
pub fn mob_bump(scene: Scene, j: usize, harm: u16, from: @Vector(2, i32), sparks: usize) void {
    knocked(scene, j, harm, 0, from, sparks);
}

fn knocked(
    scene: Scene,
    j: usize,
    harm: u16,
    poise: u8,
    from: @Vector(2, i32),
    sparks: usize,
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(j) or mobs.aloft(j)) return;
    const at = mobs.middle(j);
    system_fx_particle.spark_off(scene.parts, at, mobs.foot_y(j), from, sparks);
    const before = mobs.hp[j];
    const hit = mobs.hit(j, from, harm, poise);
    const away = fixed.unit_or(at - from, .{ 0, 0 });
    fx_numbers.lost(scene, j, .blow, before - mobs.hp[j], away);
    if (hit == .down) wreck(scene, j);
}

/// mob i drained of `hp` by `source` (no blow, no stagger); true when it fell
pub fn drain(scene: Scene, i: usize, drained: u16, source: Numbers.Source) bool {
    const before = scene.mobs.hp[i];
    const fell = scene.mobs.drain(i, drained);
    fx_numbers.lost(scene, i, source, before - scene.mobs.hp[i], .{ 0, 0 });
    if (fell) wreck(scene, i);
    return fell;
}

// every arm of the cyborg and his rockets (the user 2026-12-26), the cutlass as its strips do
fn whitens(scene: Scene) bool {
    return scene.player.form == .cyborg or scene.player.fighter() == .cutlass;
}

fn draws_own_hits(scene: Scene) bool {
    return class.by_weapon.getPtrConst(scene.player.fighter()).own_hit_look;
}

/// maybe a soda drops
pub fn wreck(scene: Scene, i: usize) void {
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    scene.numbers.end_mob(@intCast(i), scene.mobs.drawn_middle(i));
    scene.put(.mob_down, Mixer.full, scene.pan_at(middle[0]), 0);
    // a class drawing its own hits bursts what it felled itself (kb/design/forms.txt)
    if (!draws_own_hits(scene)) {
        const machine = scene.mobs.row(i).bleeds == .oil;
        if (machine) system_fx_particle.burst_off(scene.parts, .scrap, middle, foot, 8, 1.4);
        const drops: usize = if (machine) 4 else 10;
        system_fx_particle.burst_off(scene.parts, bled(scene, i), middle, foot, drops, 1.1);
        const height = fixed.float_of(foot - middle[1]);
        scene.parts.burst(.spark, .{ middle[0], foot + fixed.one }, height, 10, 1.4, 1.6);
    }
    const sound = cue.last_word(scene.mobs, i);
    if (scene.mobs.row(i).beam != null) {
        const lens = entity_mob_tripod.lens_at(scene.mobs, i);
        const ground = scene.mobs.feet(i);
        scene.parts.burst(.fleck, ground, fixed.px_float(ground)[1] - lens[1], 9, 1.3, 1.2);
    }
    if (sound) |last| scene.play_at(last, middle[0]);
    const drop = middle - fixed.from_px(@splat(8));
    if (i % soda_every_mob == 0) fight_carry.spawn_drop(scene, drop, .soda);
}

/// the drops mob i's body throws when it is cut
pub fn bled(scene: Scene, i: usize) particle_kind.Id {
    return switch (scene.mobs.row(i).bleeds) {
        .oil => .oil,
        .blood => .blood,
        .bone => .bone_chip,
    };
}

/// the shields' news since the last tick, once each wherever it came from: a crack ticks and sheds
/// a few sparks, the split cracks loud and throws scrap; heard as far as the mob is
pub fn shields(scene: Scene) void {
    for (scene.mobs.shield[0..scene.mobs.n], 0..) |*shield, i| {
        defer shield.tick();
        const split = shield.fresh(.split);
        if (!split and !shield.fresh(.cracked)) continue;
        const middle = scene.mobs.middle(i);
        const foot = scene.mobs.foot_y(i);
        scene.play_from(if (split) .plate_snap else .plate_crack, middle, 0);
        if (split and !draws_own_hits(scene)) {
            system_fx_particle.burst_off(scene.parts, .scrap, middle, foot, split_scrap, 1.3);
        } else system_fx_particle.spark_off(scene.parts, middle, foot, middle, crack_sparks);
    }
}

// a guard breaking class's heavy into a tucked or braced mob
pub fn breaks_guard(
    weapon: combat.Weapon,
    move: combat.Move,
    state: entity_mob.State,
) bool {
    const guarded = state == .guard or state == .brace;
    return class.by_weapon.getPtrConst(weapon).guard_break and combat.is_heavy(move) and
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
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.crab});
    const holds = game.mobs.row(0).guard.?.holds;
    const weapons = std.enums.values(combat.Weapon);
    const moves = std.enums.values(combat.Move);
    const states = std.enums.values(entity_mob.State);
    for (weapons) |weapon| for (moves) |move| {
        for (states) |state| for (0..13) |poise| for (0..13) |bar| {
            const blow_poise: u8 = @intCast(poise);
            game.mobs.poise[0] = @intCast(bar);
            const breaks = breaks_guard(weapon, move, state);
            const out = guard_break(game.make_scene(), 0, breaks, blow_poise);
            const guarded = state == .guard or state == .brace;
            const class_breaks = class.by_weapon.getPtrConst(weapon).guard_break;
            try std.testing.expectEqual(
                breaks,
                class_breaks and combat.is_heavy(move) and guarded,
            );
            try std.testing.expect(out >= blow_poise);
            if (!breaks) try std.testing.expectEqual(blow_poise, out);
            if (breaks) try std.testing.expect(out >= bar and out >= holds);
        };
    };
    try std.testing.expect(class.by_weapon.get(.bridgebreaker).guard_break);
}

/// the dummy, the mobs, the objects; returns the mobs still standing after it, as bits
pub fn burst_at(
    scene: Scene,
    at: @Vector(2, i32),
    radius: i32,
    damage: u16,
    poise: u8,
    sound: ?recipe.Id,
) Mobs.Set {
    const dummy = Dummy.feet(game_overworld.built.dummy);
    if (fixed.within(dummy, at, radius)) {
        hit_dummy(scene, if (dummy[0] > at[0]) 1 else -1, damage, .heavy);
    }
    var standing: Mobs.Set = .empty;
    for (0..scene.mobs.n) |i| {
        const near = fixed.within(scene.mobs.middle(i), at, radius);
        if (!scene.mobs.alive(i) or !near) continue;
        _ = hit_mob(scene, i, .heavy, damage, poise, at, sound);
        if (scene.mobs.alive(i)) standing.set(i);
    }
    hit_objects_near(scene, at, radius, .heavy);
    return standing;
}

/// a blow's impact held `ticks` longer than its weight's (Dreck's plunge by its level): the
/// freeze never past `combat.max_stop`, the shake `deepen_shake` px a tick more, the flash only
/// on a weight that flashes
pub fn deepen(scene: Scene, weight: combat.Weight, ticks: u8) void {
    const feel = feels.get(weight);
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @min(feel.stop + ticks, combat.max_stop));
    scene.juice.shake = @max(scene.juice.shake, feel.shake + deepen_shake * ticks);
    if (feel.flash) scene.juice.impact = @max(scene.juice.impact, impact_ticks + ticks);
}

/// the shake and flash of `weight` for a blow that flew: felt, the world never held
pub fn jar(scene: Scene, weight: combat.Weight) void {
    const feel = feels.get(weight);
    scene.juice.shake = @max(scene.juice.shake, feel.shake);
    if (feel.flash) scene.juice.impact = @max(scene.juice.impact, impact_ticks);
}

fn impact_by(scene: Scene, weight: combat.Weight, felled: bool) void {
    const feel = feels.get(weight);
    const extra: u8 = if (felled and weight != .flown) down_stop else 0;
    const most = class.by_weapon.getPtrConst(scene.player.fighter()).stop.most;
    scene.juice.hit_stop = @max(scene.juice.hit_stop, @min(feel.stop + extra, most));
    scene.juice.shake = @max(scene.juice.shake, feel.shake);
    if (feel.flash) scene.juice.impact = impact_ticks;
}

/// object `i` struck: true, it broke; a rock only rings, the world held by no blow that flew
pub fn hit_object(scene: Scene, i: usize, weight: combat.Weight) bool {
    const spot = game_overworld.built.obj_pos[i];
    const corner = fixed.from_px(spot);
    const foot = corner[1] + (layout.tile_px - 1) * fixed.one;
    switch (game_overworld.built.obj_kind[i]) {
        .bush => fight_carry.cut_bush(scene, i),
        .pot => {
            fight_carry.remove_object(scene, i);
            const shards = corner + fixed.from_px(.{ half_tile, 10 });
            system_fx_particle.burst_off(scene.parts, .shard, shards, foot, 6, 1);
            const ground = fixed.from_px(spot + @Vector(2, i32){ half_tile, layout.tile_px });
            scene.parts.burst(.dust, ground, 1, 3, 0.4, 0.2);
            scene.sounds.insert(.shatter);
        },
        .rock => {
            const at = corner + fixed.from_px(@splat(half_tile));
            const from = scene.player.feet_middle();
            system_fx_particle.spark_off(scene.parts, at, foot, from, 8);
            system_fx_particle.blade_hit(scene, at, foot, from);
            scene.hit_cue(.clink, scene.kit().hit.get(.rock), scene.pan_at(at[0]));
            const held: u8 = if (holds_world(weight)) clink_stop_ticks else 0;
            scene.juice.hit_stop = @max(scene.juice.hit_stop, held);
            return false;
        },
        .statue => return statue.struck(scene, i),
    }
    return true;
}

/// what a blow meets besides the living, its `box` in whole px: every blow, shot and held move of
/// every weapon calls it wherever it looks for foes, as often as it likes (kb/design/combat.txt
/// attacks break things)
pub fn hit_objects(scene: Scene, box: [4]i32, weight: combat.Weight) void {
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i) or !fixed.overlaps(box, object_box(spot))) continue;
        meet_object(scene, i, weight);
    }
}

/// the first object standing in `box` (whole px)
pub fn object_in(scene: Scene, box: [4]i32) ?usize {
    return for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, object_box(spot))) break i;
    } else null;
}

/// a wall in `box` that is only a thing a blow breaks: what cuts its way goes on through it
pub fn gives_way(scene: Scene, box: [4]i32) bool {
    const i = object_in(scene, box) orelse return false;
    return !stays_whole(scene, i);
}

fn stays_whole(scene: Scene, i: usize) bool {
    return switch (game_overworld.built.obj_kind[i]) {
        .pot, .bush => false,
        .rock => true,
        .statue => statue.holds_him(scene.mobs, i),
    };
}

/// the ground object `i` stands on
pub fn object_ground(i: usize) @Vector(2, i32) {
    return fixed.from_px(game_overworld.built.obj_pos[i] + object_foot);
}

/// as `hit_objects`, round `at`
pub fn hit_objects_near(
    scene: Scene,
    at: @Vector(2, i32),
    radius: i32,
    weight: combat.Weight,
) void {
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        const middle = fixed.from_px(spot + @Vector(2, i32){ half_tile, 10 });
        if (scene.progress.gone.isSet(i) or !fixed.within(middle, at, radius)) continue;
        meet_object(scene, i, weight);
    }
}

/// as `hit_objects`, for an area no box is: those on whose ground, px, `by` is by `meets`
pub fn hit_objects_where(
    scene: Scene,
    weight: combat.Weight,
    by: anytype,
    comptime meets: fn (@TypeOf(by), [2]f32) bool,
) void {
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        const ground: @Vector(2, f32) = @floatFromInt(spot + object_foot);
        if (meets(by, ground)) meet_object(scene, i, weight);
    }
}
const object_foot = @Vector(2, i32){ half_tile, 12 };

fn holds_world(weight: combat.Weight) bool {
    return feels.get(weight).stop > 0;
}

// what does not break rings once a swing, under a blow that stays on it now and then
fn meet_object(scene: Scene, i: usize, weight: combat.Weight) void {
    if (stays_whole(scene, i)) {
        const rang = &scene.swing.rang[@intFromBool(holds_world(weight))];
        if (rang.*) |tick| if (scene.tick -| tick < rings_apart) return;
        rang.* = scene.tick;
    }
    _ = hit_object(scene, i, weight);
}
const rings_apart = 30;

/// the box of an object at the baked whole px `spot`
pub fn object_box(spot: @Vector(2, i32)) [4]i32 {
    const corner = spot - @as(@Vector(2, i32), @splat(object_over));
    return .{ corner[0], corner[1], object_size, object_size };
}

pub fn riposte_target(scene: Scene) ?usize {
    const box = scene.player.reach_box(class.spec(scene.player.fighter(), .riposte));
    for (0..scene.mobs.n) |i| {
        if (scene.mobs.open(i) and fixed.overlaps(box, scene.mobs.body_of(i))) return i;
    }
    return null;
}
