//! tests: the mobs' senses in the air round them: smoke, scent, chaff on a tripod's lock

const std = @import("std");
const t = std.testing;
const Mobs = @import("../Mobs.zig");
const Clouds = @import("../../world/Clouds.zig");
const grid = @import("../../world/overworld/grid.zig");
const types = @import("types.zig");
const kinds = @import("kinds.zig");

const home = @Vector(2, f32){ 400, 400 };
const open_ground: grid.Tiles.Solid = @splat(false);

fn lone(kind: types.Kind) Mobs {
    var r = Mobs.init(&.{home}, &.{kind});
    r.cover = &open_ground;
    return r;
}

// one patrol tick with the target `dx` px east of the mob's middle, in the given air
fn patrol_once(
    kind: types.Kind,
    dx: f32,
    own: Clouds.Air,
    target: Clouds.Air,
) struct {
    state: types.State,
    event: ?types.Event,
} {
    var r = lone(kind);
    r.air[0] = own;
    r.target_air = target;
    const m = r.middle(0);
    const e = r.update(0, .{ m[0] + dx, m[1] }, 0, &open_ground);
    return .{ .state = r.state[0], .event = e };
}

const smoked: Clouds.Air = .{ .smoked = true };
const tracked: Clouds.Air = .{ .tracked = true };

test "smoke round either body halves the spot range, past it the mob stays on patrol" {
    for ([_]types.Kind{ .grazer, .crab, .kite, .pigeonhole }) |kind| {
        const spot = kinds.table.get(kind).senses.spot;
        const between = spot * 0.75;
        try t.expectEqual(types.State.alert, patrol_once(kind, between, .{}, .{}).state);
        try t.expectEqual(types.State.patrol, patrol_once(kind, between, smoked, .{}).state);
        try t.expectEqual(types.State.patrol, patrol_once(kind, between, .{}, smoked).state);
        const near = spot * 0.45;
        try t.expectEqual(types.State.alert, patrol_once(kind, near, smoked, smoked).state);
    }
}

test "a nose in the player's scent knows where they are, far past its spot; no nose, no smell" {
    const far = kinds.table.get(.grazer).senses.give_up * 1.5;
    const sniffed = patrol_once(.grazer, far, tracked, .{});
    try t.expectEqual(types.State.alert, sniffed.state);
    try t.expectEqual(@as(?types.Event, .scent), sniffed.event);
    try t.expectEqual(types.State.patrol, patrol_once(.grazer, far, .{}, .{}).state);
    try t.expectEqual(types.State.patrol, patrol_once(.grazer, far, .{}, tracked).state);
    for ([_]types.Kind{ .crab, .kite, .pigeonhole }) |kind| {
        try t.expect(!kinds.table.get(kind).senses.nose);
        try t.expectEqual(types.State.patrol, patrol_once(kind, far, tracked, .{}).state);
    }
    try t.expect(kinds.table.get(.collie).senses.nose);
}

test "a tracked nose keeps the chase past its give up; out of the scent it lets go" {
    var r = lone(.grazer);
    r.state[0] = .chase;
    r.air[0] = tracked;
    const m = r.middle(0);
    const far = @Vector(2, f32){ m[0] + kinds.table.get(.grazer).senses.give_up * 2, m[1] };
    _ = r.update(0, far, 0, &open_ground);
    try t.expectEqual(types.State.chase, r.state[0]);
    r.air[0] = .{};
    _ = r.update(0, far, 1, &open_ground);
    try t.expectEqual(types.State.patrol, r.state[0]);
}

// a counting tripod's beam over `ticks` with the target still: how far it ends from it
fn lock_miss(chaff: u4, ticks: u32) f32 {
    var r = lone(.tripod);
    r.state[0] = .count;
    r.face[0] = .{ 1, 0 };
    r.air[0] = .{ .chaff = chaff };
    const f = r.feet(0);
    const target = @Vector(2, f32){ f[0] + 60, f[1] };
    r.tripods.at(0).beam = target;
    var most: f32 = 0;
    for (0..ticks) |k| {
        r.tripods.at(0).count = 1;
        _ = r.update(0, target, @intCast(k), &open_ground);
        const b = r.tripods.of(0).beam;
        most = @max(most, @abs(b[0] - target[0]) + @abs(b[1] - target[1]));
    }
    return most;
}

test "chaff scatters a counting tripod's lock round the target; clear air holds it on" {
    try t.expectEqual(@as(f32, 0), lock_miss(0, 60));
    try t.expectEqual(@as(f32, 0), lock_miss(Clouds.chaffed_at - 1, 60));
    const thick = lock_miss(Clouds.most, 60);
    try t.expect(thick > 8);
    try t.expect(thick <= Clouds.most * 2 * 2);
    var r = lone(.grazer);
    r.air[0] = .{ .chaff = Clouds.most };
    try t.expect(!r.chaffed(0));
}
