//! tests: the mob specialties, each rule on one scene

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const grid = @import("../../world/overworld/grid.zig");

const specials = @import("specials.zig");
const decoy = @import("decoy.zig");
const kinds = @import("kinds.zig");
const types = @import("types.zig");
const t = std.testing;

const open_field: grid.Tiles.Solid = @splat(false);
const far = @Vector(2, f32){ 400, 400 };
const grazer = kinds.table.get(.grazer);
const crab = kinds.table.get(.crab);
const collie = kinds.table.get(.collie);
const lawn = grazer.lawn.?;
const roll = crab.freewheel.?;
const shed = collie.shed.?;

fn at_x(r: *const Mobs, dx: f32) @Vector(2, f32) {
    const m = r.middle(0);
    return .{ m[0] + dx, m[1] };
}

fn ring_distance(r: *const Mobs, i: usize) f32 {
    const ring = specials.lawn(r, i);
    const m = r.middle(i);
    return std.math.hypot(m[0] - ring.center[0], m[1] - ring.center[1]);
}

test "a grazer never leaves its lawn by itself: a lunge at the line brakes and stands open 30" {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    const player = at_x(&r, 70);
    var brakes: u32 = 0;
    var reach: f32 = 0;
    for (0..600) |k| {
        const e = r.update(0, player, @intCast(k), &open_field);
        reach = @max(reach, ring_distance(&r, 0));
        if (e != types.Event.brake) continue;
        brakes += 1;
        try t.expectEqual(types.State.open, r.state[0]);
        try t.expectEqual(lawn.brake, r.timer[0]);
        try t.expect(r.open(0));
    }
    try t.expect(brakes >= 2);
    try t.expect(reach <= lawn.lone_px);
}

test "a grazer knocked over the line is blind 60, turns in place, then crawls back" {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.grazer});
    r.pos[0][0] += lawn.lone_px - 4;
    r.state[0] = .open;
    r.timer[0] = 50;
    try t.expectEqual(types.Hit.chip, r.hit(0, at_x(&r, -30), 10, 1));
    var blind_at: ?usize = null;
    for (0..40) |k| {
        if (r.update(0, far, @intCast(k), &open_field) == types.Event.blind) {
            blind_at = k;
            break;
        }
    }
    try t.expect(blind_at != null);
    try t.expectEqual(lawn.blind, r.timer[0]);
    try t.expect(r.open(0) and ring_distance(&r, 0) > lawn.lone_px);
    const face = r.face[0];
    for (0..lawn.turn_ticks) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expect(!std.meta.eql(face, r.face[0]));
    for (0..lawn.blind) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expectEqual(types.State.patrol, r.state[0]);
    for (0..1500) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expect(ring_distance(&r, 0) <= lawn.lone_px);
}

fn tucked_crab(other: ?types.Kind) Mobs {
    var r = Mobs.init(&.{ .{ 200, 200 }, .{ 200, 262 } }, &.{ .crab, other orelse .grazer });
    r.n = if (other == null) 1 else 2;
    r.state[0] = .guard;
    r.timer[0] = 40;
    r.face[0] = .{ 1, 0 };
    return r;
}

fn rolled(r: *Mobs, solid: *const grid.Tiles.Solid) struct { ?types.Event, u32 } {
    for (0..roll.ticks + 2) |k| {
        const e = r.update(0, far, @intCast(k), solid);
        if (e != null) return .{ e, @intCast(k + 1) };
        if (r.state[0] != .roll) return .{ null, @intCast(k + 1) };
    }
    return .{ null, roll.ticks };
}

test "a tucked crab: a front hit still clinks, a side hit on the rim stands it on edge" {
    var front = tucked_crab(null);
    try t.expectEqual(types.Hit.clink, front.hit(0, at_x(&front, 30), 10, 1));
    try t.expectEqual(types.State.guard, front.state[0]);
    var side = tucked_crab(null);
    const m = side.middle(0);
    try t.expectEqual(types.Hit.rolled, side.hit(0, .{ m[0], m[1] - 30 }, 10, 1));
    try t.expectEqual(types.State.roll, side.state[0]);
    try t.expectEqual(@as(f32, 0), side.aim[0][0]);
    try t.expectEqual(roll.speed, side.aim[0][1]);
    try t.expectEqual(crab.hp, side.hp[0]);
    var back = tucked_crab(null);
    try t.expect(back.hit(0, at_x(&back, -30), 10, 1) != types.Hit.rolled);
}

test "a rolling crab clinks every hit and takes no harm" {
    var r = tucked_crab(null);
    const m = r.middle(0);
    _ = r.hit(0, .{ m[0], m[1] - 30 }, 10, 1);
    try t.expectEqual(types.Hit.clink, r.hit(0, at_x(&r, 30), 30, 3));
    try t.expectEqual(types.Hit.clink, r.hit(0, at_x(&r, -30), 30, 3));
    try t.expectEqual(types.State.roll, r.state[0]);
    try t.expectEqual(crab.hp, r.hp[0]);
}

test "a bowled crab rolls 2 px a tick along the hit line and runs out after 120 ticks" {
    var r = tucked_crab(null);
    const m = r.middle(0);
    _ = r.hit(0, .{ m[0], m[1] - 30 }, 10, 1);
    const from = r.pos[0][1];
    const end, const ticks = rolled(&r, &open_field);
    try t.expectEqual(@as(?types.Event, null), end);
    try t.expectEqual(@as(u32, roll.ticks), ticks);
    try t.expectEqual(roll.speed * @as(f32, roll.ticks), r.pos[0][1] - from);
    try t.expectEqual(types.State.recover, r.state[0]);
}

test "a bowled crab into a wall stops flush, both take the slam and it stands open" {
    var solid: grid.Tiles.Solid = @splat(false);
    for (10..16) |tx| solid[15 * grid.w + tx] = true;
    var r = tucked_crab(null);
    const m = r.middle(0);
    _ = r.hit(0, .{ m[0], m[1] - 30 }, 10, 1);
    const end, _ = rolled(&r, &solid);
    try t.expectEqual(@as(?types.Event, .slam), end);
    const base = r.base_of(0);
    try t.expectEqual(@as(f32, 15 * 16), base[1] + base[3]);
    try t.expectEqual(crab.hp - roll.slam_harm, r.hp[0]);
    try t.expectEqual(types.State.open, r.state[0]);
    try t.expectEqual(roll.stun, r.timer[0]);
}

test "a bowled crab into a mob: both take the slam, the mob breaks open, the crab stops" {
    var r = tucked_crab(.grazer);
    const m = r.middle(0);
    _ = r.hit(0, .{ m[0], m[1] - 30 }, 10, 1);
    const end, _ = rolled(&r, &open_field);
    try t.expectEqual(@as(?types.Event, .bump), end);
    try t.expectEqual(@as(u8, 1), r.bump[0]);
    try t.expectEqual(grazer.hp - roll.slam_harm, r.hp[1]);
    try t.expectEqual(types.State.open, r.state[1]);
    try t.expectEqual(crab.hp - roll.slam_harm, r.hp[0]);
    try t.expectEqual(types.State.open, r.state[0]);
}

const herd_homes = [_][2]f32{ .{ 200, 200 }, .{ 260, 200 }, .{ 170, 260 } };

fn with_strays() Mobs {
    var r = Mobs.init(&herd_homes, &.{ .collie, .grazer, .grazer });
    r.state[1] = .blind;
    r.timer[1] = 40;
    r.pos[1][0] = 200 + lawn.herd_px + 20;
    r.herd.set_stray(1, true);
    return r;
}

test "a collie fetches a stray: out at a gallop, a drive into it, both take damage, it goes home" {
    var r = with_strays();
    var event: ?types.Event = null;
    var fetched = false;
    for (0..shed.ticks) |k| {
        event = r.update(0, far, @intCast(k), &open_field);
        if (event == types.Event.fetch) fetched = true;
        if (event == types.Event.bump) break;
    }
    try t.expect(fetched and event == types.Event.bump);
    try t.expectEqual(@as(u8, 1), r.bump[0]);
    try t.expectEqual(grazer.hp - shed.stray_harm, r.hp[1]);
    try t.expectEqual(collie.hp - shed.self_harm, r.hp[0]);
    try t.expect(!r.herd.is_stray(1));
    try t.expectEqual(types.State.patrol, r.state[1]);
    try t.expect(r.herd.scatter_of(1) > 0);
    try t.expectEqual(types.State.recover, r.state[0]);
    try t.expect(r.aim[1][0] < 0);
}

test "with two strays the collie fetches the nearer, the other goes off as a lone grazer" {
    var r = with_strays();
    r.state[2] = .blind;
    r.pos[2][0] = 200 - lawn.herd_px - 60;
    r.herd.set_stray(2, true);
    try t.expectEqual(@as(?types.Event, .fetch), r.update(0, far, 0, &open_field));
    try t.expectEqual(@as(?usize, 0), r.herd.leader(&r, 1));
    try t.expectEqual(@as(?usize, null), r.herd.leader(&r, 2));
    try t.expect(!r.herd.is_stray(2));
}

test "a fetch that never reaches its stray ends after its time, the stray goes lone" {
    var r = with_strays();
    r.pos[1] = .{ 200 + 2000, 200 };
    _ = r.update(0, far, 0, &open_field);
    try t.expectEqual(types.State.fetch, r.state[0]);
    for (1..shed.ticks + 3) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expect(r.state[0] != .fetch);
    try t.expectEqual(@as(?usize, null), r.herd.leader(&r, 1));
}

fn side_of_banger(r: *const Mobs, from_east: bool) @Vector(2, f32) {
    const m = r.middle(0);
    return .{ m[0] + if (from_east) @as(f32, 30) else -30, m[1] };
}

fn braced_banger() Mobs {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.banger});
    _ = r.update(0, far, 0, &open_field);
    return r;
}

test "a side hit turns a braced banger away from the hitter, a front hit does not" {
    var east = braced_banger();
    try t.expectEqual(types.Hit.turned, east.hit(0, side_of_banger(&east, true), 10, 1));
    try t.expectEqual(@as(@Vector(2, f32), .{ -1, 0 }), east.blasters.cone(0));
    try t.expectEqual(types.State.turn, east.state[0]);
    var west = braced_banger();
    try t.expectEqual(types.Hit.turned, west.hit(0, side_of_banger(&west, false), 10, 1));
    try t.expectEqual(@as(@Vector(2, f32), .{ 1, 0 }), west.blasters.cone(0));
    var front = braced_banger();
    const m = front.middle(0);
    try t.expectEqual(types.Hit.chip, front.hit(0, .{ m[0], m[1] + 30 }, 10, 1));
    var venting = braced_banger();
    venting.state[0] = .vent;
    try t.expectEqual(types.Hit.chip, venting.hit(0, side_of_banger(&venting, true), 10, 1));
}

test "a turned banger keeps its new face through the turn and braces again" {
    var r = braced_banger();
    _ = r.hit(0, side_of_banger(&r, true), 10, 1);
    const turn_ticks = kinds.table.get(.banger).blast.?.turn;
    for (0..turn_ticks + 2) |k| _ = r.update(0, far, @intCast(k), &open_field);
    try t.expectEqual(types.State.brace, r.state[0]);
    try t.expectEqual(@as(@Vector(2, f32), .{ -1, 0 }), r.blasters.cone(0));
}

fn walking_tripod() Mobs {
    var r = Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
    r.walked[0] = true;
    return r;
}

test "a tripod knocked off its feet while stepping: one leg slips, a second in 90 topples it" {
    const footing = kinds.table.get(.tripod).footing.?;
    const tripod = kinds.table.get(.tripod);
    var r = walking_tripod();
    const from = at_x(&r, 30);
    try t.expectEqual(types.Hit.slipped, r.hit(0, from, 10, 1));
    try t.expectEqual(@as(u8, 1), r.tripods.of(0).legs);
    r.walked[0] = true;
    try t.expectEqual(types.Hit.toppled, r.hit(0, from, 10, 1));
    try t.expectEqual(types.State.flipped, r.state[0]);
    try t.expectEqual(tripod.flip, r.timer[0]);
    try t.expectEqual(@as(u8, 0), r.tripods.of(0).legs);
    var late = walking_tripod();
    _ = late.hit(0, from, 10, 1);
    for (0..footing.window + 1) |k| _ = late.update(0, far, @intCast(k), &open_field);
    late.walked[0] = true;
    try t.expectEqual(types.Hit.slipped, late.hit(0, from, 10, 1));
    var planted = Mobs.init(&.{.{ 200, 200 }}, &.{.tripod});
    try t.expectEqual(types.Hit.chip, planted.hit(0, from, 10, 1));
}

const pigeonhole = kinds.table.get(.pigeonhole).decoy.?;
const post = kinds.table.get(.pigeonhole).attacks[0];

test "the V shut: a pot thrown at a rolling pigeonhole is not caught" {
    var r = Mobs.init(&.{.{ 100, 100 }}, &.{.pigeonhole});
    r.face[0] = .{ 0, 1 };
    r.state[0] = .chase;
    try t.expect(decoy.catches(&r, 0, decoy.mouth(&r, 0, pigeonhole), .{ 0, 0 }) == null);
    try t.expectEqual(types.State.chase, r.state[0]);
}

test "a knocked grazer flying into the V jams the tongs: open for the jam's time" {
    var r = Mobs.init(&.{ .{ 100, 100 }, .{ 100, 140 } }, &.{ .pigeonhole, .grazer });
    r.face[0] = .{ 0, 1 };
    r.state[0] = .windup;
    r.timer[0] = post.windup;
    r.pos[1] += decoy.mouth(&r, 0, pigeonhole) - r.middle(1);
    r.state[1] = .stagger;
    r.timer[1] = 10;
    r.aim[1] = .{ 0, -1.8 };
    try t.expectEqual(types.Event.jammed, r.update(0, .{ 100, 200 }, 0, &open_field).?);
    try t.expectEqual(types.State.open, r.state[0]);
    try t.expectEqual(pigeonhole.jam, r.timer[0]);
}
