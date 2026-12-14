//! the pigeonhole's post caught the player: lifted to its tongs, shaken, thrown along its facing
// (the mob's grab attack: its decoy in entities/mobs)

const std = @import("std");
const decoy = @import("../../entities/mobs/decoy.zig");
const Scene = @import("Scene.zig");
const hurt = @import("hurt.zig");
const particles = @import("../fx/particles.zig");
const engine = @import("engine");

const Grip = @This();

by: u8,
tick: u8 = 0,
from: @Vector(2, f32),
dir: @Vector(2, f32),

pub const hoist_ticks = 8;
pub const shake_ticks = 18;
pub const fly_ticks = 16;
pub const total = hoist_ticks + shake_ticks + fly_ticks;
pub const throw_px = 64;
pub const tong_z = 12;
pub const fly_z = 14;
pub const harm = 20;
pub const land_cool = 30;
pub const most_step = 4;

comptime {
    const tile_px = engine.layout.tile_px;
    std.debug.assert(throw_px / fly_ticks <= most_step and most_step < tile_px / 2);
}

pub const Beat = enum { lift, shake, fly };

pub fn beat(self: Grip) Beat {
    const lengths = [_]u32{ hoist_ticks, shake_ticks, fly_ticks };
    return @import("engine").Strip.step_at(Beat, &.{ .lift, .shake, .fly }, &lengths, self.tick);
}

/// how far through its beat, 0..1
pub fn through(self: Grip) f32 {
    const t: f32 = @floatFromInt(self.tick);
    return switch (self.beat()) {
        .lift => t / hoist_ticks,
        .shake => (t - hoist_ticks) / shake_ticks,
        .fly => (t - hoist_ticks - shake_ticks) / fly_ticks,
    };
}

/// the player's height over the ground: up to the tongs, a shudder, an arc down
pub fn height(self: Grip) f32 {
    const t = self.through();
    return switch (self.beat()) {
        .lift => tong_z * t,
        .shake => tong_z + @as(f32, if (self.tick / 2 % 2 == 0) 1 else -1),
        .fly => tong_z * (1 - t) + @sin(t * std.math.pi) * fly_z,
    };
}

pub fn grab(scene: Scene, i: usize) void {
    const mobs = scene.mobs;
    const grip: Grip = .{ .by = @intCast(i), .from = scene.player.pos, .dir = mobs.face[i] };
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

// a tick of the grip; the post knocked out of its hold drops the player where it stands
pub fn step(scene: Scene) void {
    if (scene.grip.* == null) return;
    const grip = &scene.grip.*.?;
    const mobs = scene.mobs;
    const holding = mobs.alive(grip.by) and mobs.state[grip.by] == .recover;
    if (grip.beat() != .fly and !holding) {
        grip.tick = Grip.hoist_ticks + Grip.shake_ticks;
        grip.dir = .{ 0, 0 };
        grip.from = scene.player.pos;
    }
    grip.tick += 1;
    const off = @Vector(2, f32){
        scene.player.pos[0] - scene.player.feet_middle()[0],
        scene.player.pos[1] - scene.player.feet_middle()[1],
    };
    const lure = mobs.row(grip.by).decoy.?;
    const tongs = decoy.mouth(mobs, grip.by, lure);
    const at_tongs = tongs + off;
    const share = grip.through();
    switch (grip.beat()) {
        .lift => go_to(scene, engine.vecmath.lerp(grip.from, at_tongs, share)),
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
            const jolt: f32 = if (grip.tick / 2 % 2 == 0) 1 else -1;
            go_to(scene, .{ at_tongs[0] + jolt, at_tongs[1] });
            grip.from = scene.player.pos;
        },
        .fly => {
            if (grip.tick == Grip.hoist_ticks + Grip.shake_ticks) scene.sounds.insert(.throw);
            go_to(scene, .{
                grip.from[0] + grip.dir[0] * Grip.throw_px * share,
                grip.from[1] + grip.dir[1] * Grip.throw_px * share,
            });
        },
    }
    scene.player.grip = grip.height();
    if (grip.tick < Grip.total) return;
    scene.grip.* = null;
    scene.player.grip = null;
    scene.vitals.hurt_cool = Grip.land_cool;
    scene.sounds.insert(.thud);
    const feet = scene.player.feet_middle();
    particles.kick_up_ground(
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
    const most = Grip.most_step;
    const stride = @Vector(2, f32){
        std.math.clamp(to[0] - at[0], -most, most),
        std.math.clamp(to[1] - at[1], -most, most),
    };
    scene.player.move_by(stride, scene.solid);
}
