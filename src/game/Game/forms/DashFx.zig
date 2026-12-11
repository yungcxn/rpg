//! the cyborg's dash on the world: a glowing line along the ground, a ring where it lands
// FIXME: line() is dead: no form sets Form.Trail.line, and only the cyborg sets ring: fold
// ring() into Cyborg.zig (the form's other in play file) and cut line and the flag

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const Game = @import("../../Game.zig");

pub const ring_count = 28;
const ring_speed = 2.2;
const ground_squash = 0.5;

// after the player's update; `was_rolling` is the mode before it
pub fn step(game: *Game, was_rolling: bool) void {
    const player = &game.player;
    const trail = player.shape().trail;
    const here = player.feet_middle();
    if (trail.line and player.mode == .roll) line(game, here);
    const landed = was_rolling and (player.mode != .roll or player.events.rolled);
    if (trail.ring and landed) ring(game, here);
}

// a dot at the feet and one half a stride back, so the line has no gaps
fn line(game: *Game, here: Vec2) void {
    const v = game.player.roll_vel;
    const back = Vec2{ here[0] - v[0] / 2, here[1] - v[1] / 2 };
    game.parts.emit(.trail, here, 0, .{ 0, 0, 0 });
    game.parts.emit(.trail, back, 0, .{ 0, 0, 0 });
}

fn ring(game: *Game, at: Vec2) void {
    for (0..ring_count) |i| {
        const turn = std.math.tau * @as(f32, @floatFromInt(i)) / ring_count;
        const vel = [3]f32{
            @cos(turn) * ring_speed,
            @sin(turn) * ring_speed * ground_squash,
            0,
        };
        game.parts.emit(.trail, at, 0, vel);
    }
}
