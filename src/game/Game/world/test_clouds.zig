//! tests: the clouds in play: who smells, who is smoked, chaff on a lock, the sources

const std = @import("std");
const controls = @import("../../input/controls.zig");
const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const Mobs = @import("../../entities/Mobs.zig");
const WorldClouds = @import("../../world/Clouds.zig");
const engine = @import("engine");
const Game = @import("../../Game.zig");
const clouds = @import("clouds.zig");
const test_util = @import("../test_util.zig");
const grid = @import("../../world/overworld/grid.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");

const home = @Vector(2, f32){ 400, 400 };
const open_ground: grid.Tiles.Solid = @splat(false);

fn lone(kind: mob_types.Kind) Mobs {
    var r = Mobs.init(&.{home}, &.{kind});
    r.cover = &open_ground;
    return r;
}

// one patrol tick with the target `dx` px east of the mob's middle, in the given air
fn patrol_once(
    kind: mob_types.Kind,
    dx: f32,
    own: WorldClouds.Air,
    target: WorldClouds.Air,
) struct {
    state: mob_types.State,
    event: ?mob_types.Event,
} {
    var r = lone(kind);
    r.air[0] = own;
    r.target_air = target;
    const m = r.middle(0);
    const e = r.update(0, .{ m[0] + dx, m[1] }, 0, &open_ground);
    return .{ .state = r.state[0], .event = e };
}

const smoked: WorldClouds.Air = .{ .smoked = true };
const tracked: WorldClouds.Air = .{ .tracked = true };

// FIXME: the first four tests (smoke, scent, tracked chase, chaff on a lock) drive a lone
// Mobs in given air and never touch Game: they are the mobs' senses tests and belong
// with mobs/mobs; this file keeps the clouds.zig ones (cut, breath, mist step, bang)
test "smoke round either body halves the spot range, past it the mob stays on patrol" {
    for ([_]mob_types.Kind{ .grazer, .crab, .kite, .pigeonhole }) |kind| {
        const spot = mob_kinds.table.get(kind).senses.spot;
        const between = spot * 0.75;
        try t.expectEqual(mob_types.State.alert, patrol_once(kind, between, .{}, .{}).state);
        try t.expectEqual(mob_types.State.patrol, patrol_once(kind, between, smoked, .{}).state);
        try t.expectEqual(mob_types.State.patrol, patrol_once(kind, between, .{}, smoked).state);
        const near = spot * 0.45;
        try t.expectEqual(mob_types.State.alert, patrol_once(kind, near, smoked, smoked).state);
    }
}

test "a nose in the player's scent knows where they are, far past its spot; no nose, no smell" {
    const far = mob_kinds.table.get(.grazer).senses.give_up * 1.5;
    const sniffed = patrol_once(.grazer, far, tracked, .{});
    try t.expectEqual(mob_types.State.alert, sniffed.state);
    try t.expectEqual(@as(?mob_types.Event, .scent), sniffed.event);
    try t.expectEqual(mob_types.State.patrol, patrol_once(.grazer, far, .{}, .{}).state);
    try t.expectEqual(mob_types.State.patrol, patrol_once(.grazer, far, .{}, tracked).state);
    for ([_]mob_types.Kind{ .crab, .kite, .pigeonhole }) |kind| {
        try t.expect(!mob_kinds.table.get(kind).senses.nose);
        try t.expectEqual(mob_types.State.patrol, patrol_once(kind, far, tracked, .{}).state);
    }
    try t.expect(mob_kinds.table.get(.collie).senses.nose);
}

test "a tracked nose keeps the chase past its give up; out of the scent it lets go" {
    var r = lone(.grazer);
    r.state[0] = .chase;
    r.air[0] = tracked;
    const m = r.middle(0);
    const far = @Vector(2, f32){ m[0] + mob_kinds.table.get(.grazer).senses.give_up * 2, m[1] };
    _ = r.update(0, far, 0, &open_ground);
    try t.expectEqual(mob_types.State.chase, r.state[0]);
    r.air[0] = .{};
    _ = r.update(0, far, 1, &open_ground);
    try t.expectEqual(mob_types.State.patrol, r.state[0]);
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
    try t.expectEqual(@as(f32, 0), lock_miss(WorldClouds.chaffed_at - 1, 60));
    const thick = lock_miss(WorldClouds.most, 60);
    try t.expect(thick > 8);
    try t.expect(thick <= WorldClouds.most * 2 * 2);
    var r = lone(.grazer);
    r.air[0] = .{ .chaff = WorldClouds.most };
    try t.expect(!r.chaffed(0));
}

// a tile of tall plants with open ground round it
fn tall_tile() @Vector(2, f32) {
    const world = &overworld.baked;
    for (world.tall, 0..) |plant, i| if (plant != .none and !world.cover[i]) {
        const tx: f32 = @floatFromInt(i % grid.w);
        const ty: f32 = @floatFromInt(i / grid.w);
        return .{ tx * 16 + 8, ty * 16 + 8 };
    };
    unreachable;
}

test "the Hedgecutter through tall plants throws chaff and a whisk; other blades do not" {
    const at = tall_tile();
    const box = [4]f32{ at[0] - 4, at[1] - 4, 8, 8 };
    var g = Game.init_plain(&overworld.baked);
    g.player.weapon = .bridgebreaker;
    clouds.cut(&g, box);
    try t.expectEqual(@as(u4, 0), g.clouds.density_at(.chaff, at));
    g.player.weapon = .hedgecutter;
    clouds.cut(&g, box);
    try t.expect(g.clouds.density_at(.chaff, at) >= WorldClouds.chaffed_at);
    try t.expect(g.sounds.contains(.chaff_whisk));
}

test "every body breathes: scent under the player, musk under a nose, none under a mob" {
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{};
    for (0..engine.wind.wind_ticks * 4) |_| g.step(.empty);
    try t.expect(g.clouds.density_at(.scent, g.player.feet_middle()) > 0);
    var nosed: usize = 0;
    for (0..g.mobs.n) |i| {
        const nose = g.mobs.row(i).senses.nose;
        const musk = g.clouds.density_at(.musk, g.mobs.feet(i));
        if (nose) nosed += @intFromBool(musk > 0) else try t.expectEqual(@as(u4, 0), musk);
    }
    try t.expect(nosed > 0);
}

const Step = struct { reach: f32, mist: u4 };

// how far a vampire's mist step carries it with the stick `dir` in a windy spell, the mist
// it leaves
fn mist_step(dir: controls.Action, start: u32) Step {
    var g = Game.init_plain(&overworld.baked);
    g.weather_forced = .{ .kind = .windy, .strength = 1 };
    g.player.form = .vampire;
    g.tick = start;
    g.player.place(open_spot());
    const was = g.player.feet_middle();
    var acts = test_util.press(.roll);
    acts.insert(dir);
    g.step(acts);
    var mist: u4 = 0;
    while (g.player.mode == .roll) {
        mist = @max(mist, g.clouds.density_at(.mist, g.player.feet_middle()));
        g.step(test_util.press(dir));
    }
    return .{ .reach = @abs(g.player.feet_middle()[0] - was[0]), .mist = mist };
}

// the middle of a run of 16 open tiles in a row
fn open_spot() @Vector(2, f32) {
    const world = &overworld.baked;
    for (8..grid.h - 8) |ty| {
        var run: usize = 0;
        for (8..grid.w - 8) |tx| {
            run = if (world.solid[ty * grid.w + tx]) 0 else run + 1;
            if (run == 16) return .{ @floatFromInt((tx - 8) * 16), @floatFromInt(ty * 16) };
        }
    }
    unreachable;
}

test "the mist step rides the wind: far downwind (west), short upwind, and leaves mist" {
    var west: f32 = 0;
    var east: f32 = 0;
    for (0..12) |k| {
        const start: u32 = @intCast(k * 641);
        const to_west = mist_step(.left, start);
        const to_east = mist_step(.right, start);
        try t.expect(to_west.mist > 0 and to_east.mist > 0);
        west += to_west.reach;
        east += to_east.reach;
    }
    try t.expect(west > east * 1.15);
}

test "the bang blows its cone clear and leaves a dust front at its far edge" {
    var g = Game.init_plain(&overworld.baked);
    const i = for (0..g.mobs.n) |k| {
        if (g.mobs.kind[k] == .banger) break k;
    } else return error.NoBanger;
    const m = g.mobs.middle(i);
    const c = g.mobs.blasters.cone(i);
    const inside = @Vector(2, f32){ m[0] + c[0] * 32, m[1] + c[1] * 32 };
    clouds.puff(&g, .smoke, inside, WorldClouds.most);
    try t.expect(g.clouds.density_at(.smoke, inside) > 0);
    clouds.bang(&g, i);
    try t.expectEqual(@as(u4, 0), g.clouds.density_at(.smoke, inside));
    const depth = g.mobs.row(i).blast.?.depth;
    const front = @Vector(2, f32){ m[0] + c[0] * (depth + 8), m[1] + c[1] * (depth + 8) };
    try t.expect(g.clouds.density_at(.dust, front) > 0);
}
