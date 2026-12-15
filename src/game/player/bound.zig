//! the leopard's roll as two bounds on all fours: the second turns up to 45 degrees as it pushes

const std = @import("std");
const Player = @import("../Player.zig");
const art_forms_leopard = @import("../art/forms/leopard.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const frames = art_forms_leopard.frames_of(.roll);

// the first tick the strip shows a frame of the roll (Player.frame: ticks * frames / roll_ticks)
pub fn tick_of(frame: art_forms_leopard.Bound) u32 {
    const f: u32 = @backingInt(frame);
    return (f * Player.roll_ticks + frames - 1) / frames;
}

pub const turn_tick = tick_of(.second);
pub const first_landing = tick_of(.paws);
const max_turn = std.math.pi / 4.0;

// the stick at the second push turns the bound toward it, at most 45 degrees; none: straight on
pub fn turn(vel: @Vector(2, f32), x: i2, y: i2) @Vector(2, f32) {
    if (x == 0 and y == 0) return vel;
    const speed = engine_vecmath.len(vel);
    if (speed == 0) return vel;
    const have = std.math.atan2(vel[1], vel[0]);
    const want = std.math.atan2(@as(f32, @floatFromInt(y)), @as(f32, @floatFromInt(x)));
    var delta = want - have;
    if (delta > std.math.pi) delta -= 2 * std.math.pi;
    if (delta < -std.math.pi) delta += 2 * std.math.pi;
    const angle = have + std.math.clamp(delta, -max_turn, max_turn);
    return .{ @cos(angle) * speed, @sin(angle) * speed };
}

// the facing the bound's way shows (the longer axis wins, a tie keeps the old one)
pub fn facing_of(vel: @Vector(2, f32), current: EngineSheetStrip.Dir) EngineSheetStrip.Dir {
    const ax = @abs(vel[0]);
    const ay = @abs(vel[1]);
    if (@abs(ax - ay) < 0.001) return current;
    if (ax > ay) return if (vel[0] > 0) .right else .left;
    return if (vel[1] > 0) .down else .up;
}

pub fn step(player: *Player, x: i2, y: i2) void {
    if (!player.shape().bounds or player.mode_ticks != turn_tick) return;
    player.roll_vel = turn(player.roll_vel, x, y);
    player.dir = facing_of(player.roll_vel, player.dir);
}

test "the second push comes after the first landing and inside the roll" {
    try std.testing.expect(first_landing < turn_tick and turn_tick < Player.roll_ticks);
    try std.testing.expectEqual(@as(u32, 0), tick_of(.gather));
}

test "every stick against every bound way: the turn keeps the speed and stays within 45 degrees" {
    const ways = [_]@Vector(2, f32){
        .{ 2.6, 0 },
        .{ -2.6, 0 },
        .{ 0, 2.6 },
        .{ 0, -2.6 },
        .{ 1.8, 1.8 },
    };
    for (ways) |v| {
        var x: i3 = -1;
        while (x <= 1) : (x += 1) {
            var y: i3 = -1;
            while (y <= 1) : (y += 1) {
                const out = turn(v, @intCast(x), @intCast(y));
                const before = engine_vecmath.len(v);
                const after = engine_vecmath.len(out);
                try std.testing.expectApproxEqAbs(before, after, 0.001);
                const cos = @reduce(.Add, v * out) / (before * after);
                try std.testing.expect(cos >= @cos(max_turn) - 0.001);
                if (x == 0 and y == 0) try std.testing.expectEqual(v, out);
            }
        }
    }
}

test "a bound right with the stick down turns 45 degrees and keeps facing right on the tie" {
    const out = turn(.{ 2, 0 }, 0, 1);
    try std.testing.expectApproxEqAbs(out[0], out[1], 0.001);
    try std.testing.expectEqual(EngineSheetStrip.Dir.right, facing_of(out, .right));
    try std.testing.expectEqual(
        EngineSheetStrip.Dir.down,
        facing_of(turn(.{ 0, 2 }, 0, 1), .right),
    );
}
