//! the hellhound in play: the heads he shoots off himself, his necks' clocks, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_hellhound = @import("../../../entity/mob/hellhound.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const hurt = @import("../hurt.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const burn = Status.rules.get(.burn);
const necks = entity_mob_hellhound.necks;

/// a neck glows so long, then a bud sits on it until its clock runs out
pub const glows_ticks = 130;
const neck_high = 24;
const neck_out = fixed.sub(16);

/// what a head alone is of (its thing's look): the neck it left and the way it looks
const Snout = packed struct(u8) {
    neck: u2,
    way: SheetStrip.Dir,
    _: u4 = 0,
};

pub fn snout_of(things: *const Loose, k: usize) Snout {
    return @bitCast(things.look[k]);
}

// by the necks shut, then what he did last: two takes that take turns
const barks_inside = [necks][2]recipe.Id{
    .{ .hellhound_inside_1, .hellhound_inside_1_b },
    .{ .hellhound_inside_2, .hellhound_inside_2_b },
    .{ .hellhound_inside_3, .hellhound_inside_3_b },
};
const barks_outside = [necks][2]recipe.Id{
    .{ .hellhound_outside_1, .hellhound_outside_1_b },
    .{ .hellhound_outside_2, .hellhound_outside_2_b },
    .{ .hellhound_outside_3, .hellhound_outside_3_b },
};
const seared = [necks]recipe.Id{ .hellhound_seared_1, .hellhound_seared_2, .hellhound_seared_3 };
const gapes = [_]recipe.Id{ .hellhound_gapes, .hellhound_gapes_b };
const shoots = [_]recipe.Id{ .hellhound_shoots, .hellhound_shoots_b };
const lands = [_]recipe.Id{ .hellhound_lands, .hellhound_lands_b };
const snaps = [_]recipe.Id{ .hellhound_snaps, .hellhound_snaps_b };
// shut, then with a neck open
const coils = [2][2]recipe.Id{
    .{ .hellhound_coils, .hellhound_coils_b }, .{ .hellhound_coils_ajar, .hellhound_coils_ajar_b },
};
const leaps = [2][2]recipe.Id{
    .{ .hellhound_leaps, .hellhound_leaps_b }, .{ .hellhound_leaps_ajar, .hellhound_leaps_ajar_b },
};
const hops = [_]recipe.Id{
    .hellhound_hop_1, .hellhound_hop_2, .hellhound_hop_3, .hellhound_hop_4,
};
// ticks after the door fell shut for good until they throw themselves at it
const stunned_ticks = 18;
const drips_every = 3;
const step_ticks = 9;
const hind_px = fixed.sub(12);

/// after his turn: a head leaves him or all of him leaps, his necks smoke, the last fire swells;
/// `target` the ground a head is shot at
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    if (event == .alert) mob_voice.say(scene, i, .hellhound_notice);
    barks(scene, i, event);
    if (event == .lunge) {
        if (mobs.strike(i).thrown) shoot(scene, i, target) else springs(scene, i);
    }
    keep_lit(scene, i);
    for (0..necks) |which| {
        const off = switch (entity_mob_hellhound.neck(mobs, i, which)) {
            .whole, .shut => false,
            .glows, .buds => true,
        };
        // its clock found no room among the things: it grows at once
        if (off and !has_clock(scene, i, which))
            entity_mob_hellhound.becomes(mobs, i, which, .whole);
    }
    if (entity_mob_hellhound.glowing(mobs, i) > 0 and scene.tick % drips_every == 0)
        scene.parts.emit(.ember_mote, neck_at(scene, i), neck_high, .{ 0, 0, 0.6 });
    if (mobs.walked[i] and scene.tick % step_ticks == 0) {
        const hind = mobs.feet(i) - fixed.scale(mobs.face[i], hind_px);
        scene.parts.burst(.dust, hind, 1, 2, 0.6, 0.15);
    }
    if (mobs.shield[i].fresh(.cracked)) cut_shut(scene, i);
    if (entity_mob_hellhound.does(mobs, i, .swells)) swells(scene, i);
}

// a pack in there: heard while he waits, still before he strikes
fn barks(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const open = @intFromBool(entity_mob_hellhound.glowing(mobs, i) > 0);
    const thrown = mobs.strike(i).thrown;
    if (event == .windup) mob_voice.say_one(scene, i, if (thrown) &gapes else &coils[open]);
    if (event == .lunge and !thrown) mob_voice.say_one(scene, i, &leaps[open]);
    const stands = mobs.state[i] == .recover and mobs.timer[i] == mobs.strike(i).recover;
    if (stands and !thrown) mob_voice.say_one(scene, i, &lands);
    if (!entity_mob_hellhound.waits(mobs, i)) return;
    const takes = if (open == 1) &barks_outside else &barks_inside;
    const leapt = entity_mob_hellhound.phase_of(mobs, i) == .leapt;
    const sound = takes[mobs.shield[i].cracks][@intFromBool(leapt)];
    mob_voice.hold(scene, i, sound, .over);
}

fn neck_at(scene: Scene, i: usize) @Vector(2, i32) {
    return scene.mobs.feet(i) + fixed.scale(scene.mobs.face[i], neck_out);
}

fn has_clock(scene: Scene, i: usize, which: usize) bool {
    const things = scene.loose;
    for (0..things.n) |k| {
        const his = things.kind[k] == .neck and things.by[k] == i;
        if (his and things.look[k] == which) return true;
    }
    return false;
}

// each glowing neck is a stack on the shared table
fn keep_lit(scene: Scene, i: usize) void {
    const carrier = Status.Carrier.mob(i);
    const glow = entity_mob_hellhound.glowing(scene.mobs, i);
    const lit: u8 = scene.statuses.stacks(carrier, .burn);
    for (glow..@max(glow, lit)) |_| _ = scene.statuses.spend(carrier, .burn);
    for (lit..@max(glow, lit)) |_| scene.statuses.add(carrier, .burn, Status.kept, necks);
}

fn cut_shut(scene: Scene, i: usize) void {
    const at = neck_at(scene, i);
    scene.parts.burst(.ember_mote, at, neck_high, 14, 2.2, 1.4);
    scene.parts.burst(.huff, at, neck_high, 6, 0.8, 1);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = 2 * fight_hit.shake_ticks;
    mob_voice.say(scene, i, seared[scene.mobs.shield[i].cracks - 1]);
}

fn springs(scene: Scene, i: usize) void {
    scene.parts.burst(.dust, scene.mobs.feet(i), 1, 8, 1.4, 0.2);
    scene.parts.burst(.clod, scene.mobs.feet(i), 1, 5, 1.4, 1.2);
}

fn shoot(scene: Scene, i: usize, target: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const which = entity_mob_hellhound.shoots(mobs, i) orelse return;
    const at = neck_at(scene, i);
    const look: Snout = .{
        .neck = @intCast(which),
        .way = SheetStrip.facing(target - at),
    };
    scene.loose.add(.{ .kind = .neck, .at = mobs.feet(i), .by = i, .look = @intCast(which) });
    scene.loose.add(.{
        .kind = .snout_flies,
        .at = at,
        .step = Loose.step_to(.snout_flies, at, target),
        .by = i,
        .look = @bitCast(look),
    });
    scene.parts.burst(.ember_mote, at, neck_high, 12, 2, 1);
    scene.parts.burst(.blood, at, neck_high, 8, 1.6, 1);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say_one(scene, i, &shoots);
}

// a head leaps so high and so far in so many ticks, then crouches till its hop is over
const hop_arc = 7;
const hop_air = 6;
const hop_step = fixed.sub(2);
const flies_high = 6;
const squats_within = fixed.sub(18);
const snap_step = fixed.sub(1.5);
const snap_arc = 4;
const snap_harm = 10;
const head_box: @Vector(2, i32) = .{ 14, 10 };
const cut_box: @Vector(2, i32) = .{ 20, 20 };

/// px a head alone is over its spot of ground
pub fn high_of(kind: Loose.Hellhound, age: u16) f32 {
    const gone: f32 = @floatFromInt(age);
    return switch (kind) {
        .snout_flies => {
            const share = gone / @as(f32, comptime Loose.life.get(.snout_flies));
            return flies_high + (neck_high - flies_high) * (1 - share * share);
        },
        .snout_hops => arc(@min(1, gone / hop_air)) * hop_arc,
        .snout_snaps => arc(gone / @as(f32, comptime Loose.life.get(.snout_snaps))) * snap_arc,
        .snout_squats, .snout_rests, .snout_dead, .neck => 0,
    };
}

fn arc(share: f32) f32 {
    return 4 * share * (1 - share);
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Hellhound, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .neck => return ticks_down(scene, k, lives),
        .snout_dead => return lives,
        .snout_flies, .snout_hops, .snout_squats, .snout_snaps, .snout_rests => {},
    }
    if (!has_neck(scene, k)) {
        dies(scene, k);
        return true;
    }
    switch (kind) {
        .snout_flies => flies(scene, k, lives),
        .snout_hops => {
            const down = things.age[k] == hop_air;
            if (down or walled(scene, k)) things.step[k] = .{ 0, 0 };
            if (down) {
                const sound = mob_voice.one_of(scene, k, &hops);
                scene.play_from(sound, things.at[k], scene.wander(5));
            }
            if (!lives) looks_about(scene, k);
        },
        .snout_squats => if (!lives) {
            things.become(k, .snout_snaps);
            const sound = mob_voice.one_of(scene, k, &snaps);
            scene.play_from(sound, things.at[k], scene.wander(5));
            heads_for(scene, k, snap_step);
        },
        .snout_snaps => {
            _ = bites(scene, k, snap_harm);
            if (walled(scene, k)) things.step[k] = .{ 0, 0 };
            if (!lives) things.become(k, .snout_rests);
        },
        .snout_rests => if (!lives) looks_about(scene, k),
        .snout_dead, .neck => unreachable,
    }
    return true;
}

// the clock of a neck: glowing, a bud, a new head; its hound gone or the neck shut it stops
fn ticks_down(scene: Scene, k: usize, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    const which = things.look[k];
    if (!hounds(scene, by)) return false;
    things.at[k] = mobs.feet(by);
    switch (entity_mob_hellhound.neck(mobs, by, which)) {
        .whole, .shut => return false,
        .glows => if (things.age[k] >= glows_ticks) {
            entity_mob_hellhound.becomes(mobs, by, which, .buds);
            scene.parts.burst(.blood, neck_at(scene, by), neck_high, 7, 1.2, 1.2);
            mob_voice.say(scene, by, .hellhound_buds);
        },
        .buds => if (!lives) entity_mob_hellhound.becomes(mobs, by, which, .whole),
    }
    return lives;
}

fn hounds(scene: Scene, by: usize) bool {
    return scene.mobs.kind[by] == .hellhound and scene.mobs.alive(by);
}

// it lives as long as its neck is open
fn has_neck(scene: Scene, k: usize) bool {
    const by = scene.loose.by[k];
    if (!hounds(scene, by)) return false;
    return switch (entity_mob_hellhound.neck(scene.mobs, by, snout_of(scene.loose, k).neck)) {
        .glows, .buds => true,
        .whole, .shut => false,
    };
}

fn walled(scene: Scene, k: usize) bool {
    const next = scene.loose.at[k] + scene.loose.step[k];
    return world_grid.Tiles.first_solid_in(scene.solid, fixed.box_about(next, .{ 2, 2 })) != null;
}

fn heads_for(scene: Scene, k: usize, speed: i32) void {
    const things = scene.loose;
    const to = scene.player.feet_middle() - things.at[k];
    var look = snout_of(things, k);
    look.way = SheetStrip.facing(to);
    things.look[k] = @bitCast(look);
    things.step[k] = fixed.scale(fixed.unit_or(to, .{ 0, 0 }), speed);
    if (walled(scene, k)) things.step[k] = .{ 0, 0 };
}

// near enough it squats, else it hops on after you
fn looks_about(scene: Scene, k: usize) void {
    const things = scene.loose;
    if (fixed.within(things.at[k], scene.player.feet_middle(), squats_within)) {
        things.become(k, .snout_squats);
        scene.play_from(.hellhound_squats, things.at[k], scene.wander(5));
        heads_for(scene, k, 0);
        return;
    }
    things.become(k, .snout_hops);
    heads_for(scene, k, hop_step);
}

fn flies(scene: Scene, k: usize, lives: bool) void {
    const things = scene.loose;
    const at = things.at[k];
    if (things.age[k] % 2 == 0)
        scene.parts.emit(.ember_mote, at, high_of(.snout_flies, things.age[k]), .{ 0, 0, 0.2 });
    const hurts = bites(scene, k, entity_mob_hellhound.shoot.harm);
    if (things.kind[k] == .snout_dead) return;
    if (hurts) hurt.afflict(scene, .burn, burn.ticks, burn.max);
    const stops = walled(scene, k);
    if (lives and !stops and !things.struck[k].isSet(Loose.player_bit)) return;
    scene.parts.burst(.dust, at, 1, 6, 1.1, 0.2);
    scene.play_from(.hellhound_drops, at, scene.wander(5));
    things.become(k, .snout_rests);
    // one that met nobody is after you at once
    if (!hurts) looks_about(scene, k);
}

// its jaws on whoever is there: true when they hurt you; into a parry it dies
fn bites(scene: Scene, k: usize, harm: u16) bool {
    const things = scene.loose;
    const box = fixed.box_about(things.at[k], head_box);
    if (scene.player.parrying() and fixed.overlaps(box, scene.player.feet())) {
        cuts_down(scene, k);
        return false;
    }
    if (fight_mob_loose.strike(scene, k, box, harm, .shot).player != .hurt) return false;
    scene.play_from(.hellhound_bites, things.at[k], 0);
    return true;
}

/// a blade ends a head that is off its neck, the neck grows another all the same
pub fn cut(scene: Scene, blade: [4]i32) void {
    const things = scene.loose;
    for (0..things.n) |k| {
        switch (things.kind[k]) {
            .snout_flies, .snout_hops, .snout_squats, .snout_snaps, .snout_rests => {},
            .snout_dead, .neck => continue,
            .stump, .chip, .tear, .rift, .hole, .glob, .pool, .rag, .bone, .trail => continue,
            .cloud, .fire, .blaze, .scorch, .arm, .furrow, .limb, .soul => continue,
            .head, .head_lies, .head_hops, .head_sent, .head_rid, .noise => continue,
            .passed, .hurled, .sent, .coal, .tongue => continue,
            .slug, .slug_sent, .hat, .eye, .iron => continue,
            .swarm, .swarm_lost, .swarm_home, .swarm_gone, .comb, .wax => continue,
            .bone_flies, .bone_creeps, .bone_leaps, .bone_dust, .bone_bit => continue,
            .shard, .veil, .stub => continue,
            .gash, .gore, .relic => continue,
            .gouge, .lump, .fallen => continue,
            .bike_runs, .bike_comes, .bike_waits, .bike_sent, .bike_lies => continue,
            .lasso, .rut, .ride_bit, .skull_rolls => continue,
            .husk_bit => continue,
        }
        const at = things.at[k] - fixed.from_px(.{ 0, flies_high });
        if (fixed.overlaps(blade, fixed.box_about(at, cut_box))) cuts_down(scene, k);
    }
}

fn cuts_down(scene: Scene, k: usize) void {
    scene.parts.burst(.spark, scene.loose.at[k], flies_high, 6, 1.6, 1.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.play_from(.hellhound_split, scene.loose.at[k], scene.wander(5));
    dies(scene, k);
}

fn dies(scene: Scene, k: usize) void {
    scene.loose.become(k, .snout_dead);
    scene.parts.burst(.blood, scene.loose.at[k], 4, 8, 1.4, 1.2);
    scene.parts.burst(.huff, scene.loose.at[k], 3, 3, 0.5, 0.6);
}

// the fire finds no way out of him: sooner and sooner a beat, then he bursts of it himself
fn swells(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const left = mobs.timer[i];
    if (left == 0) {
        _ = fight_hit.drain(scene, i, std.math.maxInt(u16), .burn);
        return;
    }
    if (left == entity_mob_hellhound.swells_ticks - stunned_ticks)
        mob_voice.say(scene, i, .hellhound_swells);
    const parts = scene.parts;
    const aside = fixed.from_floats(.{ parts.range(-body_out, body_out), 0 });
    if (scene.tick % 2 == 0)
        parts.emit(.ember_mote, mobs.feet(i) + aside, parts.range(8, 26), .{ 0, 0, 0.8 });
}

/// ticks of his end: he goes down on his chest, bursts, his ribs lie there
pub const End = struct {
    pub const bursts = 24;

    pub fn gone(left: u16) u16 {
        return entity_mob_hellhound.row.death - left;
    }
};

const body_out = 18;
const smokes_until = 90;

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] == 0) return;
    const gone = End.gone(mobs.timer[i]);
    const feet = mobs.feet(i);
    const parts = scene.parts;
    const aside = fixed.from_floats(.{ parts.range(-body_out, body_out), 0 });
    if (gone == 1) {
        parts.burst(.dust, feet, 1, 10, 1.6, 0.2);
        scene.statuses.clear(.mob(i));
    }
    if (gone < End.bursts) parts.emit(.ember_mote, feet + aside, parts.range(4, 18), .{ 0, 0, 1 });
    if (gone == End.bursts) {
        scene.loose.add(.{ .kind = .scorch, .at = feet, .by = i, .look = 1 });
        parts.burst(.flame, feet, 12, 30, 3, 2);
        parts.burst(.ember_mote, feet, 12, 26, 3.2, 2.4);
        parts.burst(.blood, feet, 12, 16, 2.4, 1.8);
        scene.juice.shake = 3 * fight_hit.shake_ticks;
        scene.juice.hit_stop = fight_hit.hit_stop_ticks;
        mob_voice.say(scene, i, .hellhound_scorch);
    }
    if (gone > End.bursts and gone < smokes_until and gone % 6 == 0)
        parts.emit(.huff, feet + aside, 4, .{ 0, 0, 0.6 });
}
