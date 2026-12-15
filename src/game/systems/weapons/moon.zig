//! the moon sword's own: the mist its swings leave, the crescent its level 3 heavies shoot

const std = @import("std");
const fight_shots = @import("../fight/shots.zig");
const FxJuice = @import("../../fx/Juice.zig");
const Scene = @import("../Scene.zig");
const EntitiesShots = @import("../../entities/Shots.zig");
const fight_combat = @import("../../fight/combat.zig");
const fx_particles = @import("../fx/particles.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

pub fn blade(_: *@This(), _: Context, box: ?[4]f32) ?[4]f32 {
    return box;
}
pub fn bite(_: *@This(), _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *@This(), _: Context, _: Blow) void {}
pub fn landed(_: *@This(), _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *@This(), _: Context) void {}
pub fn reset(_: *@This(), _: Context) void {}

/// as a blow of the moon first comes out: its mist or its crescent, and its slam; every tick
/// each crescent in flight sheds its wake
pub fn step(_: *@This(), context: Context, blade_box: ?[4]f32) void {
    const scene = context.scene;
    shed_wakes(scene);
    if (scene.player.fighter() != .moon or scene.blade_was_out) return;
    const box = blade_box orelse return;
    leave_mist(scene, box);
    slam(scene, box);
}

/// a level 3 heavy shoots the crescent from the middle of its reach (the user 2026-12-13: the
/// tip too far, the feet in the body), its mist trailing as its wake;
/// any other swing leaves a cloud of mist ahead of its reach, drifting the way it faced (level 1
/// a thin one)
pub fn leave_mist(scene: Scene, reach: [4]f32) void {
    const dir = scene.player.dir.ahead();
    if (shoots_crescent(scene)) {
        // the reach is a ground box: a level crescent keeps its own height over the feet
        const level_y = scene.player.feet_middle()[1] - EntitiesShots.specs.get(.moon).up;
        const from: @Vector(2, f32) = .{
            reach[0] + reach[2] / 2,
            if (dir[1] == 0) level_y else reach[1] + reach[3] / 2,
        };
        const damage = fight_combat.leveled(
            scene.player.spec().damage,
            scene.skilltree.blade_gain(.moon),
        );
        fight_shots.shoot(scene, .moon, .player, from, dir, damage);
        return;
    }

    const kind: EntitiesShots.Kind =
        if (scene.skilltree.blade_gain(.moon) == 0) .mist_thin else .mist;
    const up = EntitiesShots.specs.get(kind).up;
    const at = @Vector(2, f32){
        reach[0] + reach[2] / 2 + dir[0] * mist_out,
        reach[1] + reach[3] / 2 - up + dir[1] * mist_out,
    };
    scene.shots.spawn(kind, .player, at, dir, 0);
}

// the late heavy (a chain's finisher) shoots no crescent: not fight_combat.is_heavy
fn shoots_crescent(scene: Scene) bool {
    const heavy = switch (scene.player.move) {
        .heavy, .heavy2, .charged => true,
        else => false,
    };
    return heavy and scene.skilltree.blade_gain(.moon) >= 2;
}

// a crescent drops a wake cloud on its own path every few ticks, wholly behind its middle; the
// bodies it struck are struck for its wake too, so the wake slows only what the crescent missed
fn shed_wakes(scene: Scene) void {
    const shots = scene.shots;
    const before = shots.n;
    for (0..before) |i| {
        if (shots.kind[i] != .moon or shots.age[i] % wake_every != 0) continue;
        const dir = shots.dir[i];
        const half_wake: @Vector(2, f32) = @splat(EntitiesShots.specs.get(.wake).along / 2);
        const at = shots.pos[i] - dir * half_wake;
        const struck = shots.struck[i];
        shots.spawn(.wake, .player, at, dir, 0);
        shots.struck[shots.n - 1] = struck;
    }
}

/// the cleave lands: the stone bites the ground ahead, clods fly, the screen jolts
pub fn slam(scene: Scene, reach: [4]f32) void {
    if (scene.player.spec().motion != .cleave) return;
    const dir = scene.player.dir.ahead();
    const at = @Vector(2, f32){ reach[0] + reach[2] / 2, reach[1] + reach[3] / 2 };
    fx_particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        at,
        std.math.atan2(dir[1], dir[0]),
        std.math.pi,
        6,
    );
    scene.parts.burst(.clod, at, 1, 6, 1.4, 1.4);
    scene.play_at(.slam, at[0]);
    const charged = scene.player.move == .charged;
    const jolt: u8 = if (charged) FxJuice.leap_shake_charged else FxJuice.leap_shake;
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// a swing's mist sits this far past the middle of its reach (q and a 2026-12-13: further out)
const mist_out = 6;
// ticks between two wake clouds of a flying crescent
const wake_every = 8;
