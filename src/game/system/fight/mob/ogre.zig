//! the ogre in play: his club tears the ground open, his stump flies, the ground takes him

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const world_grid = @import("../../../world/grid.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob = @import("../../../entity/mob.zig");
const entity_mob_ogre = @import("../../../entity/mob/ogre.zig");
const particle_kind = @import("../../../fx/particle/kind.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../hit.zig");
const fight_mob_loose = @import("loose.zig");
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

/// after his turn: what his club, his hands and his weight do to the ground
pub fn turned(scene: Scene, i: usize, event: ?entity_mob.Event) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    if (event == .lunge) return if (mobs.strike(i).thrown) toss(scene, i) else smash(scene, i);
    if (mobs.walked[i] and scene.tick % entity_mob_ogre.step_ticks == 0) {
        const left = scene.tick / entity_mob_ogre.step_ticks % 2 == 0;
        const side: i32 = if (left) -foot_px else foot_px;
        scene.parts.burst(.dust, feet + fixed.from_px(.{ side, 0 }), 1, step_dust, 0.5, 0.15);
    }
    if (entity_mob_ogre.sunk(mobs, i)) return held(scene, i);
    if (mobs.state[i] == .down and mobs.timer[i] > 0) buried(scene, i);
}

fn smash(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const at = mobs.feet(i) + mobs.claw_of(i);
    const way = fixed.scale(mobs.aim[i], tear_speed);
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

fn toss(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const from = mobs.feet(i) + fixed.scale(mobs.aim[i], hands);
    const to = scene.player.feet_middle();
    const step = Loose.step_to(.stump, from, to);
    scene.loose.add(.{ .kind = .stump, .at = from, .step = step, .by = i });
}

// it holds him to the belt: he comes down with a blow, then the turf flies as he flails
fn held(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const feet = mobs.feet(i);
    const gone = entity_mob_ogre.sunk_ticks - mobs.timer[i];
    if (gone == 0) {
        scene.loose.add(.{ .kind = .hole, .at = feet, .by = i });
        scene.parts.burst(.clod, feet, 1, 18, 2, 1.7);
        scene.parts.burst(.dust, feet, 1, 8, 1.6, 0.2);
        scene.juice.shake = fight_hit.shake_ticks;
    }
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
    if (mobs.timer[i] != 1) return;
    scene.parts.burst(.clod, feet, 1, 16, 1.6, 1.6);
    scene.parts.burst(.dust, feet, 1, 8, 1.4, 0.2);
    scene.juice.shake = fight_hit.shake_ticks;
    scene.play_at(.slam, feet[0]);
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
    scene.play_at(.slam, at[0]);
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
