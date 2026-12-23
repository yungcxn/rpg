//! tests: the mob specialties, each rule on one scene

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const world_grid = @import("../../world/grid.zig");
const fixed = @import("engine:fixed.zig");

const entity_mob_special = @import("special.zig");
const decoy = @import("decoy.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");
const t = std.testing;

const open_field: world_grid.Tiles.Solid = .empty;
const far = fixed.from_px(.{ 400, 400 });
const grazer = mob_kind.table.get(.grazer);
const crab = mob_kind.table.get(.crab);
const collie = mob_kind.table.get(.collie);
const lawn = grazer.lawn.?;
const roll = crab.freewheel.?;
const shed = collie.shed.?;

fn at_x(mobs: *const Mobs, px_away: i32) @Vector(2, i32) {
    return mobs.middle(0) + fixed.from_px(.{ px_away, 0 });
}

fn at_y(mobs: *const Mobs, px_away: i32) @Vector(2, i32) {
    return mobs.middle(0) + fixed.from_px(.{ 0, px_away });
}

fn ring_distance(mobs: *const Mobs, i: usize) i32 {
    return fixed.distance(mobs.middle(i), entity_mob_special.lawn(mobs, i).center);
}

test "a grazer never leaves its lawn by itself: a lunge at the line brakes and stands open 30" {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = at_x(&mobs, 70);
    var brakes: u32 = 0;
    var reach: i32 = 0;
    for (0..600) |k| {
        const event = mobs.update(0, player, @intCast(k), &open_field, &open_field);
        reach = @max(reach, ring_distance(&mobs, 0));
        if (event != entity_mob.Event.brake) continue;
        brakes += 1;
        try t.expectEqual(entity_mob.State.open, mobs.state[0]);
        try t.expectEqual(lawn.brake, mobs.timer[0]);
        try t.expect(mobs.open(0));
    }
    try t.expect(brakes >= 2);
    try t.expectEqual(@min(brakes, 3), mobs.shield[0].cracks);
    try t.expect(reach <= lawn.lone);
}

test "a grazer knocked over the line is blind 60, turns in place, then crawls back" {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    mobs.pos[0][0] += lawn.lone - fixed.sub(4);
    mobs.state[0] = .open;
    mobs.timer[0] = 50;
    try t.expectEqual(entity_mob.Hit.chip, mobs.hit(0, at_x(&mobs, -30), 10, 1));
    var blind_at: ?usize = null;
    for (0..40) |k| {
        if (mobs.update(0, far, @intCast(k), &open_field, &open_field) == entity_mob.Event.blind) {
            blind_at = k;
            break;
        }
    }
    try t.expect(blind_at != null);
    try t.expectEqual(lawn.blind, mobs.timer[0]);
    try t.expect(mobs.open(0) and ring_distance(&mobs, 0) > lawn.lone);
    const face = mobs.face[0];
    for (0..lawn.turn_ticks) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expect(@reduce(.Or, face != mobs.face[0]));
    for (0..lawn.blind) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expectEqual(entity_mob.State.patrol, mobs.state[0]);
    for (0..1500) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expect(ring_distance(&mobs, 0) <= lawn.lone);
}

fn tucked_crab(other: ?entity_mob.Kind) Mobs {
    var mobs = Mobs.init(&.{ .{ 200, 200 }, .{ 200, 262 } }, &.{ .crab, other orelse .grazer });
    mobs.n = if (other == null) 1 else 2;
    mobs.state[0] = .guard;
    mobs.timer[0] = 40;
    mobs.face[0] = .{ fixed.one, 0 };
    return mobs;
}

fn rolled(mobs: *Mobs, solid: *const world_grid.Tiles.Solid) struct { ?entity_mob.Event, u32 } {
    for (0..roll.ticks + 2) |k| {
        const event = mobs.update(0, far, @intCast(k), solid, &open_field);
        if (event != null) return .{ event, @intCast(k + 1) };
        if (mobs.state[0] != .roll) return .{ null, @intCast(k + 1) };
    }
    return .{ null, roll.ticks };
}

test "a tucked crab: a front hit still clinks, a side hit on the rim stands it on edge" {
    var front = tucked_crab(null);
    try t.expectEqual(entity_mob.Hit.clink, front.hit(0, at_x(&front, 30), 10, 1));
    try t.expectEqual(entity_mob.State.guard, front.state[0]);
    var side = tucked_crab(null);
    try t.expectEqual(entity_mob.Hit.rolled, side.hit(0, at_y(&side, -30), 10, 1));
    try t.expectEqual(entity_mob.State.roll, side.state[0]);
    try t.expectEqual(fixed.from_px(.{ 0, roll.speed }), side.aim[0]);
    try t.expectEqual(crab.hp, side.hp[0]);
    var back = tucked_crab(null);
    try t.expect(back.hit(0, at_x(&back, -30), 10, 1) != entity_mob.Hit.rolled);
}

test "a rolling crab clinks every hit and takes no harm" {
    var mobs = tucked_crab(null);
    _ = mobs.hit(0, at_y(&mobs, -30), 10, 1);
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, at_x(&mobs, 30), 30, 3));
    try t.expectEqual(entity_mob.Hit.clink, mobs.hit(0, at_x(&mobs, -30), 30, 3));
    try t.expectEqual(entity_mob.State.roll, mobs.state[0]);
    try t.expectEqual(crab.hp, mobs.hp[0]);
}

test "a bowled crab rolls 2 px a tick along the hit line and runs out after 120 ticks" {
    var mobs = tucked_crab(null);
    _ = mobs.hit(0, at_y(&mobs, -30), 10, 1);
    const from = mobs.pos[0][1];
    const end, const ticks = rolled(&mobs, &open_field);
    try t.expectEqual(@as(?entity_mob.Event, null), end);
    try t.expectEqual(@as(u32, roll.ticks), ticks);
    try t.expectEqual(fixed.sub(roll.speed * roll.ticks), mobs.pos[0][1] - from);
    try t.expectEqual(entity_mob.State.recover, mobs.state[0]);
    try t.expectEqual(0, mobs.shield[0].cracks);
}

test "a bowled crab into a wall stops flush, both take the slam and it stands open" {
    var solid: world_grid.Tiles.Solid = .empty;
    for (10..16) |column| solid.set(15 * world_grid.w + column);
    var mobs = tucked_crab(null);
    _ = mobs.hit(0, at_y(&mobs, -30), 10, 1);
    const end, _ = rolled(&mobs, &solid);
    try t.expectEqual(@as(?entity_mob.Event, .slam), end);
    const base = mobs.base_of(0);
    try t.expectEqual(15 * 16, base[1] + base[3]);
    try t.expectEqual(crab.hp - roll.slam_harm, mobs.hp[0]);
    try t.expectEqual(entity_mob.State.open, mobs.state[0]);
    try t.expectEqual(roll.stun, mobs.timer[0]);
    try t.expectEqual(1, mobs.shield[0].cracks);
}

test "a bowled crab into a mob: both take the slam, the mob breaks open, the crab stops" {
    var mobs = tucked_crab(.grazer);
    _ = mobs.hit(0, at_y(&mobs, -30), 10, 1);
    const end, _ = rolled(&mobs, &open_field);
    try t.expectEqual(@as(?entity_mob.Event, .bump), end);
    try t.expectEqual(@as(u8, 1), mobs.bump[0]);
    try t.expectEqual(grazer.hp - roll.slam_harm, mobs.hp[1]);
    try t.expectEqual(entity_mob.State.open, mobs.state[1]);
    try t.expectEqual(crab.hp - roll.slam_harm, mobs.hp[0]);
    try t.expectEqual(entity_mob.State.open, mobs.state[0]);
    try t.expectEqual(1, mobs.shield[0].cracks);
}

const herd_homes = [_][2]i32{ .{ 200, 200 }, .{ 260, 200 }, .{ 170, 260 } };

fn with_strays() Mobs {
    var mobs = Mobs.init(&herd_homes, &.{ .collie, .grazer, .grazer });
    mobs.state[1] = .blind;
    mobs.timer[1] = 40;
    mobs.pos[1][0] = fixed.sub(200 + 20) + lawn.herd;
    mobs.herd.set_stray(1, true);
    return mobs;
}

test "a collie fetches a stray: out at a gallop, a drive into it, both take damage, it goes home" {
    var mobs = with_strays();
    var event: ?entity_mob.Event = null;
    var fetched = false;
    for (0..shed.ticks) |k| {
        event = mobs.update(0, far, @intCast(k), &open_field, &open_field);
        if (event == entity_mob.Event.fetch) fetched = true;
        if (event == entity_mob.Event.bump) break;
    }
    try t.expect(fetched and event == entity_mob.Event.bump);
    try t.expectEqual(@as(u8, 1), mobs.bump[0]);
    try t.expectEqual(grazer.hp - shed.stray_harm, mobs.hp[1]);
    try t.expectEqual(collie.hp - shed.self_harm, mobs.hp[0]);
    try t.expect(!mobs.herd.is_stray(1));
    try t.expectEqual(entity_mob.State.patrol, mobs.state[1]);
    try t.expect(mobs.herd.scatter_of(1) > 0);
    try t.expectEqual(entity_mob.State.recover, mobs.state[0]);
    try t.expect(mobs.aim[1][0] < 0);
    try t.expectEqual(1, mobs.shield[0].cracks);
}

test "with two strays the collie fetches the nearer, the other goes off as a lone grazer" {
    var mobs = with_strays();
    mobs.state[2] = .blind;
    mobs.pos[2][0] = fixed.sub(200 - 60) - lawn.herd;
    mobs.herd.set_stray(2, true);
    try t.expectEqual(
        @as(?entity_mob.Event, .fetch),
        mobs.update(0, far, 0, &open_field, &open_field),
    );
    try t.expectEqual(@as(?usize, 0), mobs.herd.leader(&mobs, 1));
    try t.expectEqual(@as(?usize, null), mobs.herd.leader(&mobs, 2));
    try t.expect(!mobs.herd.is_stray(2));
}

test "a fetch that never reaches its stray ends after its time, the stray goes lone" {
    var mobs = with_strays();
    mobs.pos[1] = fixed.from_px(.{ 200 + 2000, 200 });
    _ = mobs.update(0, far, 0, &open_field, &open_field);
    try t.expectEqual(entity_mob.State.fetch, mobs.state[0]);
    for (1..shed.ticks + 3) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expect(mobs.state[0] != .fetch);
    try t.expectEqual(@as(?usize, null), mobs.herd.leader(&mobs, 1));
}

fn side_of_banger(mobs: *const Mobs, from_east: bool) @Vector(2, i32) {
    return at_x(mobs, if (from_east) 30 else -30);
}

fn braced_banger() Mobs {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.banger});
    _ = mobs.update(0, far, 0, &open_field, &open_field);
    return mobs;
}

test "a side hit turns a braced banger away from the hitter, a front hit does not" {
    var east = braced_banger();
    try t.expectEqual(entity_mob.Hit.turned, east.hit(0, side_of_banger(&east, true), 10, 1));
    try t.expectEqual(@Vector(2, i32){ -fixed.one, 0 }, east.blasters.cone(0));
    try t.expectEqual(entity_mob.State.turn, east.state[0]);
    var west = braced_banger();
    try t.expectEqual(entity_mob.Hit.turned, west.hit(0, side_of_banger(&west, false), 10, 1));
    try t.expectEqual(@Vector(2, i32){ fixed.one, 0 }, west.blasters.cone(0));
    var front = braced_banger();
    try t.expectEqual(entity_mob.Hit.chip, front.hit(0, at_y(&front, 30), 10, 1));
    var venting = braced_banger();
    venting.state[0] = .vent;
    try t.expectEqual(entity_mob.Hit.chip, venting.hit(0, side_of_banger(&venting, true), 10, 1));
}

test "a turned banger keeps its new face through the turn and braces again" {
    var mobs = braced_banger();
    _ = mobs.hit(0, side_of_banger(&mobs, true), 10, 1);
    const turn_ticks = mob_kind.table.get(.banger).blast.?.turn;
    for (0..turn_ticks + 2) |k| _ = mobs.update(0, far, @intCast(k), &open_field, &open_field);
    try t.expectEqual(entity_mob.State.brace, mobs.state[0]);
    try t.expectEqual(@Vector(2, i32){ -fixed.one, 0 }, mobs.blasters.cone(0));
}

fn walking_tripod() Mobs {
    var mobs = Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
    mobs.walked[0] = true;
    return mobs;
}

test "a tripod knocked off its feet while stepping: one leg slips, a second in 90 topples it" {
    const footing = mob_kind.table.get(.tripod).footing.?;
    const tripod = mob_kind.table.get(.tripod);
    var mobs = walking_tripod();
    const from = at_x(&mobs, 30);
    try t.expectEqual(entity_mob.Hit.slipped, mobs.hit(0, from, 10, 1));
    try t.expectEqual(@as(u8, 1), mobs.tripods.of(0).legs);
    mobs.walked[0] = true;
    try t.expectEqual(entity_mob.Hit.toppled, mobs.hit(0, from, 10, 1));
    try t.expectEqual(entity_mob.State.flipped, mobs.state[0]);
    try t.expectEqual(tripod.flip, mobs.timer[0]);
    try t.expectEqual(@as(u8, 0), mobs.tripods.of(0).legs);
    var late = walking_tripod();
    _ = late.hit(0, from, 10, 1);
    for (0..footing.window + 1) |k| _ = late.update(0, far, @intCast(k), &open_field, &open_field);
    late.walked[0] = true;
    try t.expectEqual(entity_mob.Hit.slipped, late.hit(0, from, 10, 1));
    var planted = Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
    try t.expectEqual(entity_mob.Hit.chip, planted.hit(0, from, 10, 1));
}

const pigeonhole = mob_kind.table.get(.pigeonhole).decoy.?;
const post = mob_kind.table.get(.pigeonhole).attacks[0];

test "the V shut: a pot thrown at a rolling pigeonhole is not caught" {
    var mobs = Mobs.init(&.{.{ 100, 100 }}, &.{.pigeonhole});
    mobs.face[0] = .{ 0, fixed.one };
    mobs.state[0] = .chase;
    try t.expect(decoy.catches(&mobs, 0, decoy.mouth(&mobs, 0, pigeonhole), .{ 0, 0 }) == null);
    try t.expectEqual(entity_mob.State.chase, mobs.state[0]);
}

test "a knocked grazer flying into the V jams the tongs: open for the jam's time" {
    var mobs = Mobs.init(&.{ .{ 100, 100 }, .{ 100, 140 } }, &.{ .pigeonhole, .grazer });
    mobs.face[0] = .{ 0, fixed.one };
    mobs.state[0] = .windup;
    mobs.timer[0] = post.windup;
    mobs.pos[1] += decoy.mouth(&mobs, 0, pigeonhole) - mobs.middle(1);
    mobs.state[1] = .stagger;
    mobs.timer[1] = 10;
    mobs.aim[1] = .{ 0, -fixed.sub(1.8) };
    try t.expectEqual(
        entity_mob.Event.jammed,
        mobs.update(0, fixed.from_px(.{ 100, 200 }), 0, &open_field, &open_field).?,
    );
    try t.expectEqual(entity_mob.State.open, mobs.state[0]);
    try t.expectEqual(pigeonhole.jam, mobs.timer[0]);
    try t.expectEqual(1, mobs.shield[0].cracks);
}
