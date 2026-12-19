//! the moon sword's own: the mist its swings leave, the crescent its level 3 heavies shoot

const fixed = @import("engine:fixed.zig");
const std = @import("std");
const fight_shot = @import("../fight/shot.zig");
const Juice = @import("../../fx/Juice.zig");
const Scene = @import("../Scene.zig");
const Shots = @import("../../entity/Shots.zig");
const combat = @import("../../fight/combat.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Context = @import("Context.zig");

/// as a blow of the moon first comes out: its mist or its crescent, and its slam; every tick
/// each crescent in flight sheds its wake
pub fn step(_: *@This(), context: Context, blade_box: ?[4]i32) void {
    const scene = context.scene;
    shed_wakes(scene);
    if (context.held != .moon or scene.blade_was_out) return;
    const box = blade_box orelse return;
    leave_mist(scene, box);
    slam(scene, box);
}

/// a level 3 heavy shoots the crescent from the middle of its reach (the user 2026-12-13: the
/// tip too far, the feet in the body); any other swing leaves mist ahead (level 1 a thin one)
fn leave_mist(scene: Scene, reach: [4]i32) void {
    const dir = fixed.from_px(scene.player.dir.way());
    const middle = fixed.middle(reach);
    if (shoots_crescent(scene)) {
        // the reach is a ground box: a level crescent keeps its own height over the feet
        const up = Shots.specs.getPtrConst(.moon).up;
        const level_y = scene.player.feet_middle()[1] - up * fixed.one;
        const from: @Vector(2, i32) = .{ middle[0], if (dir[1] == 0) level_y else middle[1] };
        const damage = combat.leveled(
            scene.player.spec().damage,
            scene.skilltree.blade_gain(.moon),
        );
        fight_shot.shoot(scene, .moon, .player, from, dir, damage);
        return;
    }

    const kind: Shots.Kind =
        if (scene.skilltree.blade_gain(.moon) == 0) .mist_thin else .mist;
    const up = Shots.specs.getPtrConst(kind).up;
    const out = fixed.scale(dir, mist_out * fixed.one);
    const at = middle + out - fixed.from_px(.{ 0, up });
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
        const half_wake = Shots.specs.getPtrConst(.wake).along * (fixed.one / 2);
        const at = shots.pos[i] - fixed.scale(dir, half_wake);
        const struck = shots.struck[i];
        shots.spawn(.wake, .player, at, dir, 0);
        shots.struck[shots.n - 1] = struck;
    }
}

pub fn slam(scene: Scene, reach: [4]i32) void {
    if (scene.player.spec().motion != .cleave) return;
    const dir = scene.player.dir.ahead();
    const at = fixed.to_float(fixed.middle(reach));
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        at,
        std.math.atan2(dir[1], dir[0]),
        std.math.pi,
        6,
    );
    scene.parts.burst(.clod, at, 1, 6, 1.4, 1.4);
    scene.play_at(.slam, fixed.from_float(at[0]));
    const charged = scene.player.move == .charged;
    const jolt: u8 = if (charged) Juice.leap_shake_charged else Juice.leap_shake;
    scene.juice.shake = @max(scene.juice.shake, jolt);
}

// a swing's mist sits this far past the middle of its reach (q and a 2026-12-13: further out)
const mist_out = 6;
// ticks between two wake clouds of a flying crescent
const wake_every = 8;
