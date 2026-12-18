//! tests: the mobs' senses in the air round them: smoke, scent, chaff on a tripod's lock

const std = @import("std");
const t = std.testing;
const Mobs = @import("../Mobs.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const world_grid = @import("../../world/grid.zig");
const mob = @import("../mob.zig");
const kind = @import("kind.zig");

const home = @Vector(2, f32){ 400, 400 };
const open_ground: world_grid.Tiles.Solid = @splat(false);

fn lone(mob_kind: mob.Kind) Mobs {
    return Mobs.init(&.{home}, &.{mob_kind});
}

// one patrol tick with the target `dx` px east of the mob's middle, in the given air
fn patrol_once(
    mob_kind: mob.Kind,
    dx: f32,
    own: WorldClouds.Air,
    target: WorldClouds.Air,
) struct {
    state: mob.State,
    event: ?mob.Event,
} {
    var mobs = lone(mob_kind);
    mobs.air[0] = own;
    mobs.target_air = target;
    const mid = mobs.middle(0);
    const event = mobs.update(0, .{ mid[0] + dx, mid[1] }, 0, &open_ground, &open_ground);
    return .{ .state = mobs.state[0], .event = event };
}

const smoked: WorldClouds.Air = .{ .smoked = true };
const tracked: WorldClouds.Air = .{ .tracked = true };

test "smoke round either body halves the spot range, past it the mob stays on patrol" {
    for ([_]mob.Kind{ .grazer, .crab, .kite, .pigeonhole }) |mob_kind| {
        const spot = kind.table.get(mob_kind).senses.spot;
        const between = spot * 0.75;
        try t.expectEqual(mob.State.alert, patrol_once(mob_kind, between, .{}, .{}).state);
        try t.expectEqual(mob.State.patrol, patrol_once(mob_kind, between, smoked, .{}).state);
        try t.expectEqual(mob.State.patrol, patrol_once(mob_kind, between, .{}, smoked).state);
        const near = spot * 0.45;
        try t.expectEqual(mob.State.alert, patrol_once(mob_kind, near, smoked, smoked).state);
    }
}

test "a nose in the player's scent knows where they are, far past its spot; no nose, no smell" {
    const far = kind.table.get(.grazer).senses.give_up * 1.5;
    const sniffed = patrol_once(.grazer, far, tracked, .{});
    try t.expectEqual(mob.State.alert, sniffed.state);
    try t.expectEqual(@as(?mob.Event, .scent), sniffed.event);
    try t.expectEqual(mob.State.patrol, patrol_once(.grazer, far, .{}, .{}).state);
    try t.expectEqual(mob.State.patrol, patrol_once(.grazer, far, .{}, tracked).state);
    for ([_]mob.Kind{ .crab, .kite, .pigeonhole }) |mob_kind| {
        try t.expect(!kind.table.get(mob_kind).senses.nose);
        try t.expectEqual(mob.State.patrol, patrol_once(mob_kind, far, tracked, .{}).state);
    }
    try t.expect(kind.table.get(.collie).senses.nose);
}

test "a tracked nose keeps the chase past its give up; out of the scent it lets go" {
    var mobs = lone(.grazer);
    mobs.state[0] = .chase;
    mobs.air[0] = tracked;
    const mid = mobs.middle(0);
    const far = @Vector(2, f32){ mid[0] + kind.table.get(.grazer).senses.give_up * 2, mid[1] };
    _ = mobs.update(0, far, 0, &open_ground, &open_ground);
    try t.expectEqual(mob.State.chase, mobs.state[0]);
    mobs.air[0] = .{};
    _ = mobs.update(0, far, 1, &open_ground, &open_ground);
    try t.expectEqual(mob.State.patrol, mobs.state[0]);
}

// a counting tripod's beam over `ticks` with the target still: how far it ends from it
fn lock_miss(chaff: u4, ticks: u32) f32 {
    var mobs = lone(.tripod);
    mobs.state[0] = .count;
    mobs.face[0] = .{ 1, 0 };
    mobs.air[0] = .{ .chaff = chaff };
    const feet = mobs.feet(0);
    const target = @Vector(2, f32){ feet[0] + 60, feet[1] };
    mobs.tripods.at(0).beam = target;
    var most: f32 = 0;
    for (0..ticks) |k| {
        mobs.tripods.at(0).count = 1;
        _ = mobs.update(0, target, @intCast(k), &open_ground, &open_ground);
        const beam_end = mobs.tripods.of(0).beam;
        most = @max(most, @abs(beam_end[0] - target[0]) + @abs(beam_end[1] - target[1]));
    }
    return most;
}

test "chaff scatters a counting tripod's lock round the target; clear air holds it on" {
    try t.expectEqual(@as(f32, 0), lock_miss(0, 60));
    try t.expectEqual(@as(f32, 0), lock_miss(WorldClouds.chaffed_at - 1, 60));
    const thick = lock_miss(WorldClouds.most, 60);
    try t.expect(thick > 8);
    try t.expect(thick <= WorldClouds.most * 2 * 2);
    var mobs = lone(.grazer);
    mobs.air[0] = .{ .chaff = WorldClouds.most };
    try t.expect(!mobs.chaffed(0));
}

test "a tripod's plan picks the same tile with the casts bounded by the best as with every score" {
    var cover: world_grid.Tiles.Solid = @splat(false);
    for (0..world_grid.w) |x| if (x % 5 != 0) {
        cover[27 * world_grid.w + x] = true;
    };
    var mobs = lone(.tripod);
    var scores: world_grid.Sight.Scores = undefined;
    const spots = [_]@Vector(2, f32){ .{ 400, 340 }, .{ 470, 520 }, .{ 300, 480 }, .{ 520, 400 } };
    for (spots) |target| {
        const full = mobs.plan(0, target, &open_ground, &cover, &scores);
        try t.expectEqual(full, mobs.plan(0, target, &open_ground, &cover, null));
    }
}
