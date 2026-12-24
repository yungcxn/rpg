//! the ogre in play: his club tears the ground open, his stump flies, the ground takes him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_ogre = @import("../../../entity/mob/ogre.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const fight_mob_loose = @import("loose.zig");
const mob_voice = @import("voice.zig");
const recipe = @import("recipe");
const Rng = @import("engine:Rng.zig");

const stump_harm = entity_mob_ogre.toss.harm;
pub const tear_harm = 15;
// px about the spot each strikes
const stump_box: @Vector(2, i32) = .{ 22, 14 };
const tear_box: @Vector(2, i32) = .{ 16, 12 };
// px a tick the tear runs, up and down as short as the ground is seen
const tear_speed = fixed.sub(5);
const tear_squash = 60;
const rift_every = 3;
const rift_looks = 2;
// where the stump leaves his hands, px from his feet
const hands = fixed.sub(8);
const foot_px = 9;
const step_dust = 3;
const split_ticks = 14;
const flail_every = 3;
const sinking_ticks = entity_mob_ogre.sinking_ticks;

const steps = [2][2]recipe.Id{
    .{ .ogre_step_left, .ogre_step_left_b },
    .{ .ogre_step_right, .ogre_step_right_b },
};
const breaths = [_]recipe.Id{ .ogre_breath, .ogre_breath_b };
const raises = [_]recipe.Id{ .ogre_raise, .ogre_raise_b };
// by the blows on one spot of ground
const blows = [_]recipe.Id{ .ogre_blow_1, .ogre_blow_2, .ogre_blow_3, .ogre_blow_4 };
const tears = [_]recipe.Id{ .ogre_tear_1, .ogre_tear_2, .ogre_tear_3 };
const rests = [_]recipe.Id{ .ogre_rest, .ogre_rest_b };
const pants = [_]recipe.Id{ .ogre_stuck, .ogre_stuck_b };
const bellies = [_]recipe.Id{ .ogre_belly, .ogre_belly_b };
const breath_every = 150;
const pant_every = 66;
// ticks before he moves again that he sighs over the club
const rest_left = 10;
// ticks after the club the tear is heard running
const tear_heard = 10;
// ticks of his end left as the earth comes in over him
const under_left = 28;

/// after his turn: what his club, his hands and his weight do to the ground
pub fn turned(
    scene: Scene,
    i: usize,
    event: ?entity_mob.Event,
    target: @Vector(2, i32),
) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const thrown = mobs.strike(i).thrown;
    if (event == .alert) mob_voice.say(scene, i, .ogre_notice);
    if (event == .windup) {
        if (thrown) mob_voice.say(scene, i, .ogre_grab) else {
            mob_voice.say_one(scene, i, &raises);
        }
    }
    if (event == .lunge) return if (thrown) toss(scene, i, target) else smash(scene, i);
    if (mobs.state[i] == .chase and scene.tick % breath_every == 0)
        mob_voice.say_one(scene, i, &breaths);
    if (mobs.state[i] == .recover and mobs.timer[i] == rest_left and !thrown)
        mob_voice.say_one(scene, i, &rests);
    if (mobs.walked[i] and scene.tick % entity_mob_ogre.step_ticks == 0) {
        const left = scene.tick / entity_mob_ogre.step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, step_dust, 0.5, 0.15);
        mob_voice.say_one(scene, i, &steps[@intFromBool(!left)]);
    }
    if (entity_mob_ogre.sunk(mobs, i)) return held(scene, i);
    if (mobs.state[i] == .down and mobs.timer[i] > 0) buried(scene, i);
}

pub fn struck(scene: Scene, i: usize) void {
    mob_voice.say_one(scene, i, &bellies);
}

// the blows on this spot of ground so far, 0 the first
fn stage_of(mobs: *const Mobs, i: usize) usize {
    return @intCast(@max(mobs.own.of(i).count, 1) - 1);
}

fn smash(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = mobs.feet(i) + mobs.claw_of(i);
    const way = fixed.scale(mobs.aim[i], tear_speed);
    mob_voice.say(scene, i, blows[stage_of(mobs, i)]);
    scene.parts.burst(.clod, at, 1, 14, 1.8, 1.5);
    scene.parts.burst(.blade, at, 1, 6, 1.4, 1.4);
    scene.parts.burst(.dust, at, 1, 6, 1.2, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    scene.loose.add(.{
        .kind = .tear,
        .at = at,
        .step = .{ way[0], fixed.hundredths(way, tear_squash)[1] },
        .by = i,
        .look = piece_along(mobs.aim[i]),
    });
}

fn toss(scene: Scene, i: usize, to: @Vector(2, i32)) void {
    const mobs = scene.mobs;
    const from = mobs.feet(i) + fixed.scale(mobs.aim[i], hands);
    const step = Loose.step_to(.stump, from, to);
    scene.loose.add(.{ .kind = .stump, .at = from, .step = step, .by = i });
    mob_voice.say(scene, i, .ogre_throw);
}

// it holds him to the belt: he comes down with a blow, then the turf flies as he flails
fn held(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const gone = entity_mob_ogre.sunk_ticks - mobs.timer[i];
    if (gone == 0) {
        mob_voice.say(scene, i, .ogre_sinks);
        scene.loose.add(.{ .kind = .hole, .at = feet, .by = i });
        scene.parts.burst(.clod, feet, 1, 18, 2, 1.7);
        scene.parts.burst(.dust, feet, 1, 8, 1.6, 0.2);
        scene.juice.shake = fight_hit.shake_ticks;
    }
    if (gone > 0 and gone % pant_every == 0) mob_voice.say_one(scene, i, &pants);
    if (scene.tick % flail_every != 0) return;
    const bit: particle_kind.Id = if (gone < sinking_ticks) .clod else .blade;
    scene.parts.burst(bit, feet, 1, 1, 1.4, 1.5);
}

fn buried(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const first = mobs.timer[i] == entity_mob_ogre.row.death - 1;
    if (first and entity_mob_ogre.phase_of(mobs, i) != .sunk)
        scene.loose.add(.{ .kind = .hole, .at = feet, .by = i });
    scene.parts.burst(.clod, feet, 1, 1, 1.4, 1.6);
    if (mobs.timer[i] == under_left) mob_voice.say(scene, i, .ogre_under);
    if (mobs.timer[i] != 1) return;
    scene.parts.burst(.clod, feet, 1, 16, 1.6, 1.6);
    scene.parts.burst(.dust, feet, 1, 8, 1.4, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    mob_voice.say(scene, i, .ogre_closed);
}

/// a tick of one of his things; false: it is gone
pub fn loose(scene: Scene, k: usize, kind: Loose.Ogre, lives: bool) bool {
    const things = scene.loose;
    switch (kind) {
        .stump => if (!lives) crash(scene, k),
        .chip => if (things.age[k] == split_ticks) {
            things.step[k] = .{ 0, 0 };
        },
        .tear => return lives and tear(scene, k),
        .rift, .hole => {},
    }
    return lives;
}

fn crash(scene: Scene, k: usize) void {
    const things = scene.loose;
    const at = things.at[k];
    _ = fight_mob_loose.strike(scene, k, fixed.box_about(at, stump_box), stump_harm, .shot);
    scene.parts.burst(.clod, at, 5, 12, 2, 1.7);
    scene.parts.burst(.dust, at, 1, 6, 1.4, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_from(.ogre_stump, at, 0);
    for (chip_ways, 0..) |way, look| {
        const step = fixed.from_floats(way);
        const chip: Loose.Thrown = .{
            .kind = .chip,
            .at = at,
            .step = step,
            .by = things.by[k],
            .look = @intCast(look),
        };
        things.add(chip);
    }
}

const chip_ways = [_][2]f32{ .{ -0.9, -0.35 }, .{ 0.8, -0.45 }, .{ -0.6, 0.4 }, .{ 1.1, 0.3 } };

// it runs until a wall, tearing the turf and whoever stands in it
fn tear(scene: Scene, k: usize) bool {
    const things = scene.loose;
    const at = things.at[k];
    const head = fixed.box_about(at, .{ 2, 2 });
    if (world_grid.Tiles.first_solid_in(scene.solid, head) != null) return false;
    const met = fight_mob_loose.strike(scene, k, fixed.box_about(at, tear_box), tear_harm, .blast);
    if (met.player != .missed) {
        scene.juice.shake = fight_hit.shake_ticks;
    }
    scene.parts.burst(.clod, at, 1, 1, 1, 1.7);
    scene.parts.burst(.blade, at, 1, 1, 1, 1.5);
    // the fourth blow has its own roots in it
    const stage = stage_of(scene.mobs, things.by[k]);
    if (things.age[k] == tear_heard and stage < tears.len) scene.play_from(tears[stage], at, 0);
    if (things.age[k] % rift_every == 1) things.add(.{
        .kind = .rift,
        .at = at,
        .by = things.by[k],
        .look = things.look[k] + pieces * @as(u8, @intCast(
            Rng.hash(scene.tick, @intCast(k)) % rift_looks,
        )),
    });
    return true;
}

/// a tear's piece lies along one of so many ways of the half turn
pub const pieces = 8;

fn piece_along(way: @Vector(2, i32)) u8 {
    const seen = fixed.angle_of(.{ way[0], fixed.hundredths(way, tear_squash)[1] });
    const turns = @round(seen / (std.math.pi / @as(f32, pieces)));
    return @intCast(@mod(@as(i32, @intFromFloat(turns)), pieces));
}

test "a tear's piece lies along the way it runs, one for a way and its reverse" {
    const t = std.testing;
    const one = fixed.one;
    try t.expectEqual(0, piece_along(.{ one, 0 }));
    try t.expectEqual(0, piece_along(.{ -one, 0 }));
    try t.expectEqual(4, piece_along(.{ 0, one }));
    try t.expectEqual(4, piece_along(.{ 0, -one }));
    try t.expectEqual(piece_along(.{ 180, 180 }), piece_along(.{ -180, -180 }));
    try t.expect(piece_along(.{ 180, 180 }) < 4 and piece_along(.{ 180, -180 }) > 4);
}
