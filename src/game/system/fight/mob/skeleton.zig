//! the skeleton in play: his bones flung wide, hitching home, trodden to dust; his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Rng = @import("engine:Rng.zig");
const Loose = @import("../../../entity/Loose.zig");
const Status = @import("../../../entity/Status.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_skeleton = @import("../../../entity/mob/skeleton.zig");
const world_grid = @import("../../../world/grid.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const mob_voice = @import("voice.zig");

const Part = entity_mob_skeleton.Part;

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
    if (event == .windup) mob_voice.say(scene, i, .creak);
    if (mobs.state[i] == .windup and entity_mob_skeleton.has(mobs, i, .arm)) shines(scene, i);
    if (event == .lunge) strikes(scene, i);
    switch (entity_mob_skeleton.phase_of(mobs, i)) {
        .stands => steps(scene, i),
        .felled => if (mobs.state[i] == .own) flings(scene, i),
        .heap => {
            const gone = entity_mob_skeleton.heap_ticks - mobs.timer[i];
            if (gone == falls_ticks) thuds(scene, i);
        },
        .rises => if (mobs.timer[i] == entity_mob_skeleton.rise_ticks) {
            // one step quicker, however often he gets up
            scene.statuses.add(.mob(i), .agility, Status.kept, 1);
            scene.parts.burst(.bone_chip, mobs.feet(i), heap_high, 8, 1.4, 1.2);
            mob_voice.say(scene, i, .boulder_hoop_rattle);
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
    mob_voice.say(scene, i, .long_collapse);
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
    if (hops) mob_voice.say(scene, i, .reach_tap_1);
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
    if (!entity_mob_skeleton.has(mobs, i, .arm)) return mob_voice.say(scene, i, .collie_snap);
    const aim = mobs.aim[i];
    const at = mobs.feet(i) + round(aim, blade_out);
    scene.parts.burst(.dust, at, 1, 9, 1.4, 0.4);
    scene.parts.burst(.spark, at, 1, 4, 1.2, 0.8);
    mob_voice.say(scene, i, .moon_swing);
}

// the point that way on the ground of a round so wide and so deep, px
fn round(way: @Vector(2, i32), reach: [2]i32) @Vector(2, i32) {
    const across = fixed.scale(way, reach[0] * fixed.one)[0];
    return .{ across, fixed.scale(way, reach[1] * fixed.one)[1] };
}

/// a blow on the heap or into him as he gets up: it slides and clatters, no more
pub fn struck(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    if (mobs.state[i] != .own) return;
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
    mob_voice.say(scene, i, .dreck_snap);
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
            scene.play_from(.boulder_hoop_clang, things.at[k], scene.wander(5));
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
                if (things.age[k] % (4 * hitch_round) == 0)
                    scene.play_from(.reach_tap_2, things.at[k], scene.wander(5));
            }
        },
        .bone_leaps => if (!lives) {
            entity_mob_skeleton.comes_home(mobs, by, part);
            scene.parts.burst(.bone_chip, mobs.feet(by), 6, 2, 0.8, 0.8);
            scene.play_from(.reach_tap_3, things.at[k], scene.wander(5));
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
    entity_mob_skeleton.trodden(scene.mobs, things.by[k], part);
    things.become(k, .bone_dust);
    scene.parts.burst(.bone_chip, at, 2, 18, 2, 1.5);
    scene.parts.burst(.dust, at, 1, 10, 1.6, 0.2);
    scene.juice.hit_stop = fight_hit.hit_stop_ticks;
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(.boulder_mill_crunch, at, 0);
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
    mob_voice.say(scene, i, .dreck_snap);
}
