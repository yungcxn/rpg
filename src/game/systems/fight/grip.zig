//! the grip's tick: a mob's tongs take the player, the hoist, shake and throw play out
// (the mob's grab attack: its decoy in entities/mobs; the held state: player/Grip.zig)

const std = @import("std");
const entities_mobs_decoy = @import("../../entities/mobs/decoy.zig");
const Scene = @import("../Scene.zig");
const hurt = @import("hurt.zig");
const fx_particles = @import("../fx/particles.zig");
const PlayerGrip = @import("../../player/Grip.zig");
const engine_vecmath = @import("engine:vecmath.zig");

pub fn grab(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const grip: PlayerGrip = .{ .by = @intCast(i), .from = scene.player.pos, .dir = mobs.face[i] };
    mobs.state[i] = .recover;
    mobs.timer[i] = PlayerGrip.total + mobs.strike(i).recover;
    mobs.aim[i] = .{ 0, 0 };
    scene.player.set_mode(.idle);
    scene.player.knock = .{ 0, 0 };
    scene.player.ledge_hop = null;
    scene.player.grip = 0;
    scene.grip.* = grip;
    scene.play_at(.pigeon_catch, mobs.middle(i)[0]);
}

// a tick of the grip; the post knocked out of its hold drops the player where it stands
pub fn step(scene: Scene) void {
    if (scene.grip.* == null) return;
    const grip = &scene.grip.*.?;
    const mobs = scene.mobs;
    const holding = mobs.alive(grip.by) and mobs.state[grip.by] == .recover;
    if (grip.beat() != .fly and !holding) {
        grip.tick = PlayerGrip.hoist_ticks + PlayerGrip.shake_ticks;
        grip.dir = .{ 0, 0 };
        grip.from = scene.player.pos;
    }
    grip.tick += 1;
    const off = @Vector(2, f32){
        scene.player.pos[0] - scene.player.feet_middle()[0],
        scene.player.pos[1] - scene.player.feet_middle()[1],
    };
    const lure = mobs.row(grip.by).decoy.?;
    const tongs = entities_mobs_decoy.mouth(mobs, grip.by, lure);
    const at_tongs = tongs + off;
    const share = grip.through();
    switch (grip.beat()) {
        .lift => go_to(scene, engine_vecmath.lerp(grip.from, at_tongs, share)),
        .shake => {
            if (grip.tick == PlayerGrip.hoist_ticks) {
                hurt.take(scene, PlayerGrip.harm, mobs.middle(grip.by));
                if (scene.player.grip == null) {
                    scene.grip.* = null;
                    return;
                }
                scene.player.knock = .{ 0, 0 };
                scene.player.set_mode(.idle);
            }
            const jolt: f32 = if (grip.tick / 2 % 2 == 0) 1 else -1;
            go_to(scene, .{ at_tongs[0] + jolt, at_tongs[1] });
            grip.from = scene.player.pos;
        },
        .fly => {
            const thrown = grip.tick == PlayerGrip.hoist_ticks + PlayerGrip.shake_ticks;
            if (thrown) scene.sounds.insert(.throw);
            go_to(scene, .{
                grip.from[0] + grip.dir[0] * PlayerGrip.throw_px * share,
                grip.from[1] + grip.dir[1] * PlayerGrip.throw_px * share,
            });
        },
    }
    scene.player.grip = grip.height();
    if (grip.tick < PlayerGrip.total) return;
    scene.grip.* = null;
    scene.player.grip = null;
    scene.vitals.hurt_cool = PlayerGrip.land_cool;
    scene.sounds.insert(.thud);
    const feet = scene.player.feet_middle();
    fx_particles.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        feet,
        std.math.atan2(grip.dir[1], grip.dir[0]),
        1.2,
        4,
    );
}

// the held body moves as feet do, under a tile a tick: walls and solid things stop it, never
// let it jump past them
fn go_to(scene: Scene, to: @Vector(2, f32)) void {
    const at = scene.player.pos;
    const most = PlayerGrip.most_step;
    const stride = @Vector(2, f32){
        std.math.clamp(to[0] - at[0], -most, most),
        std.math.clamp(to[1] - at[1], -most, most),
    };
    scene.player.move_by(stride, scene.solid);
}
