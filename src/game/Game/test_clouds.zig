//! tests: the clouds in play: who smells, who is smoked, chaff on a lock, the sources

const std = @import("std");
const t = std.testing;
const world_mod = @import("../land/world.zig");
const robots_mod = @import("../machines/robots.zig");
const Drift = @import("../land/Drift.zig");
const Game = @import("../Game.zig");
const Clouds = @import("Clouds.zig");
const util = @import("test_util.zig");

const Robots = robots_mod.Robots;
const home = [2]f32{ 400, 400 };
const open_ground: world_mod.Solid = @splat(false);

fn lone(kind: robots_mod.Kind) Robots {
    var r = Robots.init(&.{home}, &.{kind});
    r.cover = &open_ground;
    return r;
}

// one patrol tick with the target `dx` px east of the robot's middle, in the given air
fn patrol_once(kind: robots_mod.Kind, dx: f32, own: Drift.Air, target: Drift.Air) struct {
    state: robots_mod.State,
    event: ?robots_mod.Event,
} {
    var r = lone(kind);
    r.air[0] = own;
    r.target_air = target;
    const m = r.middle(0);
    const e = r.update(0, .{ m[0] + dx, m[1] }, 0, &open_ground);
    return .{ .state = r.state[0], .event = e };
}

const smoked: Drift.Air = .{ .smoked = true };
const tracked: Drift.Air = .{ .tracked = true };

// FIXME: the first four tests (smoke, scent, tracked chase, chaff on a lock) drive a lone
// Robots in given air and never touch Game: they are the machines' senses tests and belong
// with machines/robots; this file keeps the Clouds.zig ones (cut, breath, mist step, bang)
test "smoke round either body halves the spot range, past it the robot stays on patrol" {
    for ([_]robots_mod.Kind{ .grazer, .crab, .kite, .pigeonhole }) |kind| {
        const spot = robots_mod.creatures.get(kind).senses.spot;
        const between = spot * 0.75;
        try t.expectEqual(robots_mod.State.alert, patrol_once(kind, between, .{}, .{}).state);
        try t.expectEqual(robots_mod.State.patrol, patrol_once(kind, between, smoked, .{}).state);
        try t.expectEqual(robots_mod.State.patrol, patrol_once(kind, between, .{}, smoked).state);
        const near = spot * 0.45;
        try t.expectEqual(robots_mod.State.alert, patrol_once(kind, near, smoked, smoked).state);
    }
}

test "a nose in the player's scent knows where they are, far past its spot; no nose, no smell" {
    const far = robots_mod.creatures.get(.grazer).senses.give_up * 1.5;
    const sniffed = patrol_once(.grazer, far, tracked, .{});
    try t.expectEqual(robots_mod.State.alert, sniffed.state);
    try t.expectEqual(@as(?robots_mod.Event, .scent), sniffed.event);
    try t.expectEqual(robots_mod.State.patrol, patrol_once(.grazer, far, .{}, .{}).state);
    try t.expectEqual(robots_mod.State.patrol, patrol_once(.grazer, far, .{}, tracked).state);
    for ([_]robots_mod.Kind{ .crab, .kite, .pigeonhole }) |kind| {
        try t.expect(!robots_mod.creatures.get(kind).senses.nose);
        try t.expectEqual(robots_mod.State.patrol, patrol_once(kind, far, tracked, .{}).state);
    }
    try t.expect(robots_mod.creatures.get(.collie).senses.nose);
}

test "a tracked nose keeps the chase past its give up; out of the scent it lets go" {
    var r = lone(.grazer);
    r.state[0] = .chase;
    r.air[0] = tracked;
    const m = r.middle(0);
    const far = [2]f32{ m[0] + robots_mod.creatures.get(.grazer).senses.give_up * 2, m[1] };
    _ = r.update(0, far, 0, &open_ground);
    try t.expectEqual(robots_mod.State.chase, r.state[0]);
    r.air[0] = .{};
    _ = r.update(0, far, 1, &open_ground);
    try t.expectEqual(robots_mod.State.patrol, r.state[0]);
}

// a counting tripod's beam over `ticks` with the target still: how far it ends from it
fn lock_miss(chaff: u4, ticks: u32) f32 {
    var r = lone(.tripod);
    r.state[0] = .count;
    r.face[0] = .{ 1, 0 };
    r.air[0] = .{ .chaff = chaff };
    const f = r.feet(0);
    const target = [2]f32{ f[0] + 60, f[1] };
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
    try t.expectEqual(@as(f32, 0), lock_miss(Drift.chaffed_at - 1, 60));
    const thick = lock_miss(Drift.most, 60);
    try t.expect(thick > 8);
    try t.expect(thick <= Drift.most * 2 * 2);
    var r = lone(.grazer);
    r.air[0] = .{ .chaff = Drift.most };
    try t.expect(!r.chaffed(0));
}

// a tile of tall plants with open ground round it
fn tall_tile() [2]f32 {
    const world = &world_mod.overworld;
    for (world.tall, 0..) |plant, i| if (plant != .none and !world.cover[i]) {
        const tx: f32 = @floatFromInt(i % world_mod.w);
        const ty: f32 = @floatFromInt(i / world_mod.w);
        return .{ tx * 16 + 8, ty * 16 + 8 };
    };
    unreachable;
}

test "the Hedgecutter through tall plants throws chaff and a whisk; other blades do not" {
    const at = tall_tile();
    const box = [4]f32{ at[0] - 4, at[1] - 4, 8, 8 };
    var g = Game.init_plain(&world_mod.overworld);
    g.player.weapon = .bridgebreaker;
    Clouds.cut(&g, box);
    try t.expectEqual(@as(u4, 0), g.drift.density_at(.chaff, at));
    g.player.weapon = .hedgecutter;
    Clouds.cut(&g, box);
    try t.expect(g.drift.density_at(.chaff, at) >= Drift.chaffed_at);
    try t.expect(g.sounds.contains(.chaff_whisk));
}

test "every body breathes: scent under the player, musk under a nose, none under a machine" {
    var g = Game.init_plain(&world_mod.overworld);
    g.weather_forced = .{};
    for (0..Drift.step_ticks * 4) |_| g.step(.empty);
    try t.expect(g.drift.density_at(.scent, g.player.feet_middle()) > 0);
    var nosed: usize = 0;
    for (0..g.robots.n) |i| {
        const nose = g.robots.row(i).senses.nose;
        const musk = g.drift.density_at(.musk, g.robots.feet(i));
        if (nose) nosed += @intFromBool(musk > 0) else try t.expectEqual(@as(u4, 0), musk);
    }
    try t.expect(nosed > 0);
}

const Step = struct { reach: f32, mist: u4 };

// how far a vampire's mist step carries it with the stick `dir` in a windy spell, the mist
// it leaves
fn mist_step(dir: input_dir, start: u32) Step {
    var g = Game.init_plain(&world_mod.overworld);
    g.weather_forced = .{ .kind = .windy, .strength = 1 };
    g.player.form = .vampire;
    g.tick = start;
    g.player.place(open_spot());
    const was = g.player.feet_middle();
    var acts = util.press(.roll);
    acts.insert(dir);
    g.step(acts);
    var mist: u4 = 0;
    while (g.player.mode == .roll) {
        mist = @max(mist, g.drift.density_at(.mist, g.player.feet_middle()));
        g.step(util.press(dir));
    }
    return .{ .reach = @abs(g.player.feet_middle()[0] - was[0]), .mist = mist };
}
const input_dir = @import("../player/input.zig").Action;

// the middle of a run of 16 open tiles in a row
fn open_spot() [2]f32 {
    const world = &world_mod.overworld;
    for (8..world_mod.h - 8) |ty| {
        var run: usize = 0;
        for (8..world_mod.w - 8) |tx| {
            run = if (world.solid[ty * world_mod.w + tx]) 0 else run + 1;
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
    var g = Game.init_plain(&world_mod.overworld);
    const i = for (0..g.robots.n) |k| {
        if (g.robots.kind[k] == .banger) break k;
    } else return error.NoBanger;
    const m = g.robots.middle(i);
    const c = g.robots.blasters.cone(i);
    const inside = [2]f32{ m[0] + c[0] * 32, m[1] + c[1] * 32 };
    Clouds.puff(&g, .smoke, inside, Drift.most);
    try t.expect(g.drift.density_at(.smoke, inside) > 0);
    Clouds.bang(&g, i);
    try t.expectEqual(@as(u4, 0), g.drift.density_at(.smoke, inside));
    const depth = g.robots.row(i).blast.?.depth;
    const front = [2]f32{ m[0] + c[0] * (depth + 8), m[1] + c[1] * (depth + 8) };
    try t.expect(g.drift.density_at(.dust, front) > 0);
}
