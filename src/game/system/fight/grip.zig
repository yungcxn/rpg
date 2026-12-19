//! the grip's tick: a mob's tongs take the player, hoist, shake and throw (state: player/Grip.zig)

const std = @import("std");
const decoy = @import("../../entity/mob/decoy.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Grip = @import("../../player/Grip.zig");
const fixed = @import("engine:fixed.zig");

pub fn grab(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const grip: Grip = .{
        .by = @intCast(i),
        .from = scene.player.pos,
        .throw = fixed.scale(mobs.face[i], fixed.sub(Grip.throw_px)),
    };
    mobs.state[i] = .recover;
    mobs.timer[i] = Grip.total + mobs.strike(i).recover;
    mobs.aim[i] = .{ 0, 0 };
    scene.player.set_mode(.idle);
    scene.player.knock = .{ 0, 0 };
    scene.player.ledge_hop = null;
    scene.player.grip = 0;
    scene.grip.* = grip;
    scene.play_at(.pigeon_catch, mobs.middle(i)[0]);
}

// the post knocked out of its hold drops the player where it stands
pub fn step(scene: Scene) void {
    if (scene.grip.* == null) return;
    const grip = &scene.grip.*.?;
    const mobs = scene.mobs;
    const holding = mobs.alive(grip.by) and mobs.state[grip.by] == .recover;
    if (grip.beat() != .fly and !holding) {
        grip.tick = Grip.hoist_ticks + Grip.shake_ticks;
        grip.throw = .{ 0, 0 };
        grip.from = scene.player.pos;
    }
    grip.tick += 1;
    const lure = mobs.row(grip.by).decoy.?;
    const tongs = decoy.mouth(mobs, grip.by, lure);
    const at_tongs = tongs + scene.player.pos - scene.player.feet_middle();
    switch (grip.beat()) {
        .lift => go_to(scene, grip.part(grip.from, at_tongs)),
        .shake => {
            if (grip.tick == Grip.hoist_ticks) {
                hurt.take(scene, Grip.harm, mobs.middle(grip.by));
                if (scene.player.grip == null) {
                    scene.grip.* = null;
                    return;
                }
                scene.player.knock = .{ 0, 0 };
                scene.player.set_mode(.idle);
            }
            const jolt: i32 = if (grip.tick / 2 % 2 == 0) fixed.one else -fixed.one;
            go_to(scene, at_tongs + @Vector(2, i32){ jolt, 0 });
            grip.from = scene.player.pos;
        },
        .fly => {
            const thrown = grip.tick == Grip.hoist_ticks + Grip.shake_ticks;
            if (thrown) scene.sounds.insert(.throw);
            go_to(scene, grip.part(grip.from, grip.from + grip.throw));
        },
    }
    scene.player.grip = grip.height();
    if (grip.tick < Grip.total) return;
    scene.grip.* = null;
    scene.player.grip = null;
    scene.vitals.hurt_cool = Grip.land_cool;
    scene.sounds.insert(.thud);
    const feet = fixed.to_float(scene.player.feet_middle());
    const thrown: @Vector(2, f32) = @floatFromInt(grip.throw);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        feet,
        std.math.atan2(thrown[1], thrown[0]),
        1.2,
        4,
    );
}

// the held body moves as feet do: walls and solid things stop it, never let it pass them
fn go_to(scene: Scene, to: @Vector(2, i32)) void {
    scene.player.move_by(to - scene.player.pos, scene.solid);
}
