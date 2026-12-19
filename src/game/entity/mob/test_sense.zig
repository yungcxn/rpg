//! tests: the mobs' senses in the air round them: smoke, scent, chaff on a tripod's lock

const std = @import("std");
const t = std.testing;
const Mobs = @import("../Mobs.zig");
const Clouds = @import("../../world/Clouds.zig");
const world_grid = @import("../../world/grid.zig");
const entity_mob = @import("../mob.zig");
const mob_kind = @import("kind.zig");
const fixed = @import("engine:fixed.zig");

const home = [2]i32{ 400, 400 };
const open_ground: world_grid.Tiles.Solid = @splat(false);

fn lone(kind_of_mob: entity_mob.Kind) Mobs {
    return Mobs.init(&.{home}, &.{kind_of_mob});
}

// one patrol tick with the target `dx` subpixels east of the mob's middle, in the given air
fn patrol_once(
    kind_of_mob: entity_mob.Kind,
    dx: i32,
    own: Clouds.Air,
    target: Clouds.Air,
) struct {
    state: entity_mob.State,
    event: ?entity_mob.Event,
} {
    var mobs = lone(kind_of_mob);
    mobs.air[0] = own;
    mobs.target_air = target;
    const at = mobs.middle(0) + @Vector(2, i32){ dx, 0 };
    const event = mobs.update(0, at, 0, &open_ground, &open_ground);
    return .{ .state = mobs.state[0], .event = event };
}

const smoked: Clouds.Air = .{ .smoked = true };
const tracked: Clouds.Air = .{ .tracked = true };

test "smoke round either body halves the spot range, past it the mob stays on patrol" {
    for ([_]entity_mob.Kind{ .grazer, .crab, .kite, .pigeonhole }) |kind_of_mob| {
        const spot = mob_kind.table.get(kind_of_mob).senses.spot;
        const between = @divTrunc(spot * 3, 4);
        try t.expectEqual(
            entity_mob.State.alert,
            patrol_once(kind_of_mob, between, .{}, .{}).state,
        );
        try t.expectEqual(
            entity_mob.State.patrol,
            patrol_once(kind_of_mob, between, smoked, .{}).state,
        );
        try t.expectEqual(
            entity_mob.State.patrol,
            patrol_once(kind_of_mob, between, .{}, smoked).state,
        );
        const near = @divTrunc(spot * 45, 100);
        try t.expectEqual(
            entity_mob.State.alert,
            patrol_once(kind_of_mob, near, smoked, smoked).state,
        );
    }
}

test "a nose in the player's scent knows where they are, far past its spot; no nose, no smell" {
    const far = @divTrunc(mob_kind.table.get(.grazer).senses.give_up * 3, 2);
    const sniffed = patrol_once(.grazer, far, tracked, .{});
    try t.expectEqual(entity_mob.State.alert, sniffed.state);
    try t.expectEqual(@as(?entity_mob.Event, .scent), sniffed.event);
    try t.expectEqual(entity_mob.State.patrol, patrol_once(.grazer, far, .{}, .{}).state);
    try t.expectEqual(entity_mob.State.patrol, patrol_once(.grazer, far, .{}, tracked).state);
    for ([_]entity_mob.Kind{ .crab, .kite, .pigeonhole }) |kind_of_mob| {
        try t.expect(!mob_kind.table.get(kind_of_mob).senses.nose);
        try t.expectEqual(
            entity_mob.State.patrol,
            patrol_once(kind_of_mob, far, tracked, .{}).state,
        );
    }
    try t.expect(mob_kind.table.get(.collie).senses.nose);
}

test "a tracked nose keeps the chase past its give up; out of the scent it lets go" {
    var mobs = lone(.grazer);
    mobs.state[0] = .chase;
    mobs.air[0] = tracked;
    const far = mobs.middle(0) + @Vector(2, i32){
        mob_kind.table.get(.grazer).senses.give_up * 2,
        0,
    };
    _ = mobs.update(0, far, 0, &open_ground, &open_ground);
    try t.expectEqual(entity_mob.State.chase, mobs.state[0]);
    mobs.air[0] = .{};
    _ = mobs.update(0, far, 1, &open_ground, &open_ground);
    try t.expectEqual(entity_mob.State.patrol, mobs.state[0]);
}

// a counting tripod's beam over `ticks` with the target still: how far it ends from it
fn lock_miss(chaff: u4, ticks: u32) i32 {
    var mobs = lone(.tripod);
    mobs.state[0] = .count;
    mobs.face[0] = .{ fixed.one, 0 };
    mobs.air[0] = .{ .chaff = chaff };
    const target = mobs.feet(0) + fixed.from_px(.{ 60, 0 });
    mobs.tripods.at(0).beam = target;
    var most: i32 = 0;
    for (0..ticks) |k| {
        mobs.tripods.at(0).count = 1;
        _ = mobs.update(0, target, @intCast(k), &open_ground, &open_ground);
        const beam_end = mobs.tripods.of(0).beam;
        most = @max(most, @as(i32, @intCast(@reduce(.Add, @abs(beam_end - target)))));
    }
    return most;
}

test "chaff scatters a counting tripod's lock round the target; clear air holds it on" {
    try t.expectEqual(0, lock_miss(0, 60));
    try t.expectEqual(0, lock_miss(Clouds.chaffed_at - 1, 60));
    const thick = lock_miss(Clouds.most, 60);
    try t.expect(thick > fixed.sub(8));
    try t.expect(thick <= fixed.sub(Clouds.most * 2 * 2));
    var mobs = lone(.grazer);
    mobs.air[0] = .{ .chaff = Clouds.most };
    try t.expect(!mobs.chaffed(0));
}

test "a tripod's plan picks the same tile with the casts bounded by the best as with every score" {
    var cover: world_grid.Tiles.Solid = @splat(false);
    for (0..world_grid.w) |x| if (x % 5 != 0) {
        cover[27 * world_grid.w + x] = true;
    };
    var mobs = lone(.tripod);
    var scores: world_grid.Sight.Scores = undefined;
    const spots = [_][2]i32{ .{ 400, 340 }, .{ 470, 520 }, .{ 300, 480 }, .{ 520, 400 } };
    for (spots) |spot| {
        const target = fixed.from_px(spot);
        const full = mobs.plan(0, target, &open_ground, &cover, &scores);
        try t.expectEqual(full, mobs.plan(0, target, &open_ground, &cover, null));
    }
}
