//! the skeleton in play: his bones flung wide, hitching home, trodden to dust; his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Rng = @import("engine:Rng.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_skeleton = @import("../../../entity/mob/skeleton.zig");
const world_grid = @import("../../../world/grid.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");

const Part = entity_mob_skeleton.Part;

// by the bones that are dust: with each one pitch less blows across him
const steps_by = [_][2]recipe.Id{
    .{ .skeleton_step_1, .skeleton_step_1_b }, .{ .skeleton_step_2, .skeleton_step_2_b },
    .{ .skeleton_step_3, .skeleton_step_3_b }, .{ .skeleton_step_4, .skeleton_step_4_b },
};
const winds = [_]recipe.Id{
    .skeleton_winds_1_quick, .skeleton_winds_2, .skeleton_winds_3, .skeleton_winds_4,
};
const cuts = [_][2]recipe.Id{
    .{ .skeleton_cuts_1, .skeleton_cuts_1_b },
    .{ .skeleton_cuts_2, .skeleton_cuts_2_b },
    .{ .skeleton_cuts_3, .skeleton_cuts_3_b },
};
const bites = [_]recipe.Id{ .skeleton_bites_1, .skeleton_bites_2, .skeleton_bites_3 };
const jolts = [_][2]recipe.Id{
    .{ .skeleton_jolts_1, .skeleton_jolts_1_b }, .{ .skeleton_jolts_2, .skeleton_jolts_2 },
    .{ .skeleton_jolts_3, .skeleton_jolts_3 },
};
const falls = [_]recipe.Id{ .skeleton_falls_1, .skeleton_falls_2, .skeleton_falls_3 };
const trod = [_]recipe.Id{ .skeleton_trod_1, .skeleton_trod_2, .skeleton_trod_3 };
const rises = [_]recipe.Id{
    .skeleton_rises_1, .skeleton_rises_2, .skeleton_rises_3, .skeleton_rises_4,
};
// by which of those he still has
const knocks = [_]recipe.Id{ .skeleton_lands_1, .skeleton_lands_2, .skeleton_lands_3 };
const creeps = [_][2]recipe.Id{
    .{ .skeleton_creeps_1, .skeleton_creeps_1_near },
    .{ .skeleton_creeps_2, .skeleton_creeps_2_near },
    .{ .skeleton_creeps_3, .skeleton_creeps_3_near },
};
const homes = [_]recipe.Id{ .skeleton_homes_1, .skeleton_homes_2, .skeleton_homes_3 };
// a bone nearer home than this is heard to hurry
const sounds_near = fixed.sub(50);

fn gone(mobs: *const Mobs, i: usize) usize {
    return entity_mob_skeleton.dust(mobs, i).count();
}

// the how many-eth of those he still has `part` is: its pitch
fn nth(mobs: *const Mobs, i: usize, part: Part) usize {
    var before: usize = 0;
    for (std.enums.values(Part)) |other| {
        if (other == part) break;
        before += @intFromBool(entity_mob_skeleton.has(mobs, i, other));
    }
    return before;
}

pub const step_ticks = 12;
const foot_px = 6;
const heap_high = 8;

/// after his turn: the bones fly as he falls, he gets up quicker; his steps, his blade
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
) void {
    const mobs = scene.mobs;
    if (!mobs.alive(i)) return ends(scene, i);
    if (event == .alert) mob_voice.say(scene, i, .skeleton_notice);
    if (event == .windup) {
        // until he fell once he is a step slower, and tells it longer
        const slow = scene.statuses.stacks(.mob(i), .agility) == 0;
        const first = slow and gone(mobs, i) == 0;
        mob_voice.say(scene, i, if (first) .skeleton_winds_1 else winds[gone(mobs, i)]);
    }
    if (mobs.state[i] == .windup and entity_mob_skeleton.has(mobs, i, .arm)) shines(scene, i);
    if (event == .lunge) strikes(scene, i);
    switch (entity_mob_skeleton.phase_of(mobs, i)) {
        .stands => steps(scene, i),
        .felled => if (mobs.state[i] == .own) flings(scene, i),
        .heap => {
            const lain = entity_mob_skeleton.heap_ticks - mobs.timer[i];
            if (lain == falls_ticks) thuds(scene, i);
        },
        .rises => if (mobs.timer[i] == entity_mob_skeleton.rise_ticks) {
            // one step quicker, however often he gets up
            scene.statuses.add(.mob(i), .agility, Status.kept, 1);
            scene.parts.burst(.bone_chip, mobs.feet(i), heap_high, 8, 1.4, 1.2);
            mob_voice.say(scene, i, rises[gone(mobs, i)]);
        },
    }
}

/// ticks until the trunk is down
pub const falls_ticks = 14;

fn thuds(scene: Scene, i: usize) void {
    const feet = scene.mobs.feet(i);
    scene.parts.burst(.bone_chip, feet, 4, 10, 1.6, 1.4);
    scene.parts.burst(.dust, feet, 1, 10, 1.4, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .skeleton_heaps);
}

fn steps(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (!mobs.walked[i] or scene.tick % step_ticks != 0) return;
    const hops = !entity_mob_skeleton.has(mobs, i, .leg);
    const left = scene.tick / step_ticks % 2 == 0;
    const stride: i32 = if (left) -foot_px else foot_px;
    const side: i32 = if (hops) 0 else stride;
    const drops: usize = if (hops) 5 else 2;
    scene.parts.burst(.dust, mobs.feet(i) + fixed.from_px(.{ side, 0 }), 1, drops, 0.6, 0.15);
    mob_voice.say(scene, i, steps_by[gone(mobs, i)][@intFromBool(left)]);
}

// where the tip of the raised falchion is, px aside by the way he faces and up
const tip_high = 50;
const shines_every = 8;

// steel is black by night: its tip catches the light as long as it is up
fn shines(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (!mobs.quiet or mobs.timer[i] % shines_every != 0) return;
    const aside: i32 = switch (SheetStrip.facing(mobs.face[i])) {
        .right, .down => -9,
        .left => 9,
        .up => 5,
    };
    const tip = mobs.feet(i) + fixed.from_px(.{ aside, 1 });
    scene.parts.emit(.glint, tip, tip_high, .{ 0, 0, 0 });
}

const blade_out = [2]i32{ 28, 16 };

fn strikes(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (!entity_mob_skeleton.has(mobs, i, .arm)) {
        return mob_voice.say(scene, i, bites[gone(mobs, i) - 1]);
    }
    const aim = mobs.aim[i];
    const at = mobs.feet(i) + round(aim, blade_out);
    scene.parts.burst(.dust, at, 1, 9, 1.4, 0.4);
    scene.parts.burst(.spark, at, 1, 4, 1.2, 0.8);
    mob_voice.say_one(scene, i, &cuts[gone(mobs, i)]);
}

// the point that way on the ground of a round so wide and so deep, px
fn round(way: @Vector(2, i32), reach: [2]i32) @Vector(2, i32) {
    const across = fixed.scale(way, reach[0] * fixed.one)[0];
    return .{ across, fixed.scale(way, reach[1] * fixed.one)[1] };
}

/// a blow drives the air out of him; the heap, or he as he gets up, slides and clatters, no more
pub fn struck(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.state[i] != .own) return mob_voice.say_one(scene, i, &jolts[gone(mobs, i)]);
    const off = mobs.feet(i) - scene.player.feet_middle();
    entity_mob_skeleton.shoved(mobs, i, fixed.scale(fixed.unit(off), shove));
    scene.parts.burst(.bone_chip, mobs.feet(i), heap_high, 5, 1.3, 1);
}

const shove = fixed.sub(0.9);

// how far they fly, up and down as short as the ground is seen; a third of a turn apart
const wide = [2]i32{ 72, 50 };
// which bone goes which way changes from fall to fall
const fall_salt = 0x5e1;
const spins = [_]Part{ .arm, .board, .leg };
const third_cos = fixed.sub(-0.5);
const third_sin = fixed.sub(0.866);

fn flings(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const turned_by = Rng.hash(scene.tick, fall_salt) % spins.len;
    // how he comes down is drawn from the side alone
    mobs.face[i] = .{ if (mobs.face[i][0] < 0) -fixed.one else fixed.one, 0 };
    var out: std.EnumSet(Part) = .empty;
    // one flies on with the blow, two past who struck it on either side
    var way = fixed.unit_or(feet - mobs.own.of(i).place, mobs.face[i]);
    for (0..spins.len) |k| {
        const part = spins[(k + turned_by) % spins.len];
        const to = way;
        way = fixed.scale(way, third_cos) + fixed.scale(.{ -way[1], way[0] }, third_sin);
        if (!entity_mob_skeleton.has(mobs, i, part)) continue;
        // no room among the loose things: it stays with him
        if (scene.loose.n == Loose.max) continue;
        const lands = fixed.from_px(world_grid.Sight.last_clear(
            scene.solid,
            fixed.px(feet),
            fixed.px(feet + round(to, wide)),
        ));
        scene.loose.add(.{
            .kind = .bone_flies,
            .at = feet,
            .step = Loose.step_to(.bone_flies, feet, lands),
            .by = i,
            .look = @backingInt(part),
        });
        out.insert(part);
    }
    entity_mob_skeleton.flung(mobs, i, out);
    scene.parts.burst(.bone_chip, feet, 16, 14, 1.8, 1.6);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, falls[gone(mobs, i)]);
}

/// ticks each lies where it fell before it stirs
pub const lies = std.EnumArray(Part, u16).init(.{ .arm = 30, .board = 20, .leg = 12 });
/// it hitches: so many ticks of a round it moves
const hitch_round = 6;
const hitch_moves = 3;
const hitch_speed = fixed.sub(1.3);
/// so near the heap they leap the rest: who waits there treads on none
const leaps_at = fixed.sub(34);
const glints_every = 16;
const glint_high = 5;
const foot_on: @Vector(2, i32) = .{ 14, 10 };

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Skeleton, lives: bool) bool {
    const things = scene.loose;
    const mobs = scene.mobs;
    const by = things.by[k];
    switch (kind) {
        .bone_dust => return lives,
        .bone_bit => {
            if (things.age[k] == bit_flight) {
                things.step[k] = .{ 0, 0 };
                scene.parts.burst(.dust, things.at[k], 1, 2, 0.6, 0.15);
            }
            return lives;
        },
        .bone_flies, .bone_creeps, .bone_leaps => {},
    }
    const part: Part = @fromBackingInt(@as(u2, @intCast(things.look[k])));
    // he slept, or lay too long: it is on him already
    if (!mobs.alive(by) or !entity_mob_skeleton.away(mobs, by).contains(part)) return false;
    switch (kind) {
        .bone_flies => if (!lives) {
            things.become(k, .bone_creeps);
            scene.parts.burst(.dust, things.at[k], 1, 5, 0.9, 0.2);
            scene.play_from(knocks[nth(mobs, by, part)], things.at[k], scene.wander(5));
        },
        .bone_creeps => {
            if (trod_on(scene, things.at[k])) {
                crushes(scene, k, part);
                return true;
            }
            // a dark board on dark turf: by night it glints where it lies
            if (mobs.quiet and things.age[k] % glints_every == 1)
                scene.parts.emit(.glint, things.at[k], glint_high, .{ 0, 0, 0 });
            const to = mobs.feet(by) - things.at[k];
            if (!lives or fixed.within(to, .{ 0, 0 }, leaps_at)) {
                things.become(k, .bone_leaps);
                things.step[k] = Loose.step_to(.bone_leaps, things.at[k], mobs.feet(by));
                return true;
            }
            const stirs = hitches(part, things.age[k]);
            things.step[k] = if (stirs) fixed.scale(fixed.unit(to), hitch_speed) else .{ 0, 0 };
            if (stirs and things.age[k] % hitch_round == 0) {
                scene.parts.burst(.dust, things.at[k], 1, 1, 0.5, 0.2);
                // they take turns, so the one that is dust leaves a gap
                const which = nth(mobs, by, part);
                const near = fixed.within(to, .{ 0, 0 }, sounds_near);
                const sound = creeps[which][@intFromBool(near)];
                if (things.age[k] / hitch_round % entity_mob_skeleton.parts == which)
                    scene.play_from(sound, things.at[k], scene.wander(5));
            }
        },
        .bone_leaps => if (!lives) {
            const sound = homes[nth(mobs, by, part)];
            entity_mob_skeleton.comes_home(mobs, by, part);
            scene.parts.burst(.bone_chip, mobs.feet(by), 6, 2, 0.8, 0.8);
            scene.play_from(sound, things.at[k], scene.wander(5));
            return false;
        },
        .bone_dust, .bone_bit => unreachable,
    }
    return true;
}

/// a bone this old is on the move this tick
pub fn hitches(part: Part, age: u16) bool {
    return age > lies.get(part) and age % hitch_round < hitch_moves;
}

// a foot comes down on it: he walks or runs, no roll and no standing about
fn trod_on(scene: Scene, at: @Vector(2, i32)) bool {
    const player = scene.player;
    if (player.mode != .walk and player.mode != .run) return false;
    return fixed.overlaps(fixed.box_about(at, foot_on), player.feet());
}

fn crushes(scene: Scene, k: usize, part: Part) void {
    const things = scene.loose;
    const at = things.at[k];
    const sound = trod[gone(scene.mobs, things.by[k])];
    entity_mob_skeleton.trodden(scene.mobs, things.by[k], part);
    things.become(k, .bone_dust);
    scene.parts.burst(.bone_chip, at, 2, 18, 2, 1.5);
    scene.parts.burst(.dust, at, 1, 10, 1.6, 0.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(sound, at, 0);
}

/// ticks a lump of him is in the air at his end
pub const bit_flight = 26;
const Bit = struct { x: i32, y: i32, way: @Vector(2, i32) };
/// where each lump of him was, px right of his feet, and which way it goes
pub const bits = [_]Bit{
    .{ .x = -2, .y = 1, .way = .{ fixed.sub(-0.5), fixed.sub(0.3) } },
    .{ .x = -1, .y = 2, .way = .{ fixed.sub(0.3), fixed.sub(0.6) } },
    .{ .x = 8, .y = 0, .way = .{ fixed.sub(1.5), fixed.sub(-0.1) } },
    .{ .x = 8, .y = 1, .way = .{ fixed.sub(1.1), fixed.sub(0.4) } },
    .{ .x = -7, .y = 0, .way = .{ fixed.sub(-1.4), fixed.sub(0.1) } },
    .{ .x = 4, .y = -1, .way = .{ fixed.sub(0.7), fixed.sub(-0.5) } },
    .{ .x = 3, .y = 1, .way = .{ fixed.sub(-0.9), fixed.sub(-0.35) } },
};

fn ends(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.timer[i] + 1 != entity_mob_skeleton.row.death) return;
    const feet = mobs.feet(i);
    const left = SheetStrip.facing(mobs.face[i]) == .left;
    for (bits, 0..) |bit, which| {
        const mirror: i32 = if (left) -1 else 1;
        scene.loose.add(.{
            .kind = .bone_bit,
            .at = feet + fixed.from_px(.{ mirror * bit.x, bit.y }),
            .step = .{ mirror * bit.way[0], bit.way[1] },
            .by = i,
            .look = @intCast(which),
        });
    }
    scene.parts.burst(.bone_chip, feet, 16, 34, 2.4, 1.8);
    scene.parts.burst(.dust, feet, 1, 12, 1.5, 0.2);
    scene.juice.shake = 2 * fight_hit.shake_ticks;
}
