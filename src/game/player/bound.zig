//! the leopard's roll as two bounds on all fours: the second turns up to 45 degrees as it pushes

const std = @import("std");
const Player = @import("../Player.zig");
const art_form_leopard = @import("../art/form/leopard.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

const frames = art_form_leopard.frames_of(.roll);

// the first tick the strip shows a frame of the roll (Player.frame: ticks * frames / roll_ticks)
fn tick_of(frame: art_form_leopard.Bound) u32 {
    const f: u32 = @backingInt(frame);
    return (f * Player.roll_ticks + frames - 1) / frames;
}

pub const turn_tick = tick_of(.second);
pub const first_landing = tick_of(.paws);
// the eight ways a bound can go, clockwise on screen from right
const ways = [8][2]i2{
    .{ 1, 0 }, .{ 1, 1 }, .{ 0, 1 }, .{ -1, 1 }, .{ -1, 0 }, .{ -1, -1 }, .{ 0, -1 }, .{ 1, -1 },
};

fn way_of(x: i2, y: i2) u3 {
    for (ways, 0..) |way, i| if (way[0] == x and way[1] == y) return @intCast(i);
    unreachable;
}

/// the way the stick turns a bound going `x`, `y` at its second push: one eighth toward it at
/// most, clockwise when it points straight back; the stick let go keeps the way
pub fn turn(going: [2]i2, x: i2, y: i2) [2]i2 {
    const still = going[0] == 0 and going[1] == 0;
    if (still or x == 0 and y == 0) return going;
    const have = way_of(going[0], going[1]);
    const toward = way_of(x, y) -% have;
    if (toward == 0) return going;
    const turned = if (toward <= 4) have +% 1 else have -% 1;
    return ways[turned];
}

// the facing the bound's way shows (the longer axis wins, a diagonal keeps the old one)
fn facing_of(going: [2]i2, current: EngineSheetStrip.Dir) EngineSheetStrip.Dir {
    if (going[0] != 0 and going[1] != 0) return current;
    if (going[0] != 0) return if (going[0] > 0) .right else .left;
    return if (going[1] > 0) .down else .up;
}

pub fn step(player: *Player, x: i2, y: i2) void {
    if (!player.shape().bounds or player.mode_ticks != turn_tick) return;
    const signs: @Vector(2, i2) = @intCast(std.math.sign(player.roll_vel));
    const going = turn(signs, x, y);
    player.roll_vel = Player.stride(going[0], going[1], player.dir, player.rolling.speed);
    player.dir = facing_of(going, player.dir);
}

test "the second push comes after the first landing and inside the roll" {
    try std.testing.expect(first_landing < turn_tick and turn_tick < Player.roll_ticks);
    try std.testing.expectEqual(@as(u32, 0), tick_of(.gather));
}

test "every stick against every bound way: an eighth toward it at most, none let go or ahead" {
    for (ways) |going| for (ways ++ [1][2]i2{.{ 0, 0 }}) |stick| {
        const out = turn(going, stick[0], stick[1]);
        const moved = way_of(out[0], out[1]) -% way_of(going[0], going[1]);
        try std.testing.expect(moved == 0 or moved == 1 or moved == 7);
        if (stick[0] == 0 and stick[1] == 0) try std.testing.expectEqual(going, out);
        if (std.meta.eql(stick, going)) try std.testing.expectEqual(going, out);
    };
    try std.testing.expectEqual([2]i2{ 0, 0 }, turn(.{ 0, 0 }, 1, 0));
}

test "a bound right with the stick down turns down right and keeps facing right" {
    const out = turn(.{ 1, 0 }, 0, 1);
    try std.testing.expectEqual([2]i2{ 1, 1 }, out);
    try std.testing.expectEqual(EngineSheetStrip.Dir.right, facing_of(out, .right));
    const down = facing_of(turn(.{ 0, 1 }, 0, 1), .right);
    try std.testing.expectEqual(EngineSheetStrip.Dir.down, down);
}
