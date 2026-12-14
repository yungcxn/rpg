//! the pigeonhole's post caught the player: lifted to its tongs, shaken, thrown along its facing
// (the mob's grab attack: its decoy in entities/mobs)

const std = @import("std");
const decoy = @import("../../entities/mobs/decoy.zig");
const Game = @import("../../Game.zig");
const particles = @import("../fx/particles.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");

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

pub fn grab(game: *Game, i: usize) void {
    const mobs = &game.mobs;
    const grip: Grip = .{ .by = @intCast(i), .from = game.player.pos, .dir = mobs.face[i] };
    mobs.state[i] = .recover;
    mobs.timer[i] = Grip.total + mobs.strike(i).recover;
    mobs.aim[i] = .{ 0, 0 };
    game.player.set_mode(.idle);
    game.player.knock = .{ 0, 0 };
    game.player.ledge_hop = null;
    game.player.grip = 0;
    game.grip = grip;
    game_sound.play_at(game, .pigeon_catch, mobs.middle(i)[0]);
}

// a tick of the grip; the post knocked out of its hold drops the player where it stands
pub fn step(game: *Game) void {
    if (game.grip == null) return;
    const grip = &game.grip.?;
    const mobs = &game.mobs;
    const holding = mobs.alive(grip.by) and mobs.state[grip.by] == .recover;
    if (grip.beat() != .fly and !holding) {
        grip.tick = Grip.hoist_ticks + Grip.shake_ticks;
        grip.dir = .{ 0, 0 };
        grip.from = game.player.pos;
    }
    grip.tick += 1;
    const off = @Vector(2, f32){
        game.player.pos[0] - game.player.feet_middle()[0],
        game.player.pos[1] - game.player.feet_middle()[1],
    };
    const lure = mobs.row(grip.by).decoy.?;
    const tongs = decoy.mouth(mobs, grip.by, lure);
    const at_tongs = tongs + off;
    const share = grip.through();
    switch (grip.beat()) {
        .lift => go_to(game, engine.vecmath.lerp(grip.from, at_tongs, share)),
        .shake => {
            if (grip.tick == Grip.hoist_ticks) {
                game.hurt(Grip.harm, mobs.middle(grip.by));
                if (game.player.grip == null) {
                    game.grip = null;
                    return;
                }
                game.player.knock = .{ 0, 0 };
                game.player.set_mode(.idle);
            }
            const jolt: f32 = if (grip.tick / 2 % 2 == 0) 1 else -1;
            go_to(game, .{ at_tongs[0] + jolt, at_tongs[1] });
            grip.from = game.player.pos;
        },
        .fly => {
            if (grip.tick == Grip.hoist_ticks + Grip.shake_ticks) game.sounds.insert(.throw);
            go_to(game, .{
                grip.from[0] + grip.dir[0] * Grip.throw_px * share,
                grip.from[1] + grip.dir[1] * Grip.throw_px * share,
            });
        },
    }
    game.player.grip = grip.height();
    if (grip.tick < Grip.total) return;
    game.grip = null;
    game.player.grip = null;
    game.vitals.hurt_cool = Grip.land_cool;
    game.sounds.insert(.thud);
    const feet = game.player.feet_middle();
    particles.kick_up_ground(game, feet, std.math.atan2(grip.dir[1], grip.dir[0]), 1.2, 4);
}

// the held body moves as feet do, under a tile a tick: walls and solid things stop it, never
// let it jump past them
fn go_to(game: *Game, to: @Vector(2, f32)) void {
    const at = game.player.pos;
    const most = Grip.most_step;
    const stride = @Vector(2, f32){
        std.math.clamp(to[0] - at[0], -most, most),
        std.math.clamp(to[1] - at[1], -most, most),
    };
    game.player.move_by(stride, &game.solid);
}
