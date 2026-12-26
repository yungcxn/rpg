//! the balls of his ship: out of a gun's mouth down into the patch, where each ploughs on

const std = @import("std");
const broadside = @import("../../../art/form/pirate/captain/broadside.zig");

const Guns = @This();

/// three salvos of 3, 5 and 7 lie within one ball's life, and the tap's
const most = 16;
const frame_ticks = 2;
/// strip frames till the last px of its earth is gone
const lasts_after = broadside.earth_life;

pub const Shot = struct {
    live: bool = false,
    /// the tick its gun fired
    tick: u32 = 0,
    /// world px as the ship's are, on the screen: its rules made it out of Ship.mouth and .line
    ball: broadside.Ball = undefined,
    seed: u32 = 0,

    /// strip frames since it was fired, null: nothing of it is left. past `ball.life()` its
    /// earth and its furrow alone are
    pub fn age(shot: *const Shot, tick: u32) ?u32 {
        if (!shot.live or tick < shot.tick) return null;
        const passed = (tick - shot.tick) / frame_ticks;
        return if (passed < shot.ball.life() + lasts_after) passed else null;
    }
};

list: [most]Shot = @splat(.{}),
// how many were fired so far; one more than `most` takes the place of the oldest, long in the
// ground by then
count: u32 = 0,

pub fn fire(guns: *Guns, tick: u32, ball: broadside.Ball) void {
    guns.list[guns.count % most] = .{
        .live = true,
        .tick = tick,
        .ball = ball,
        .seed = guns.count,
    };
    guns.count +%= 1;
}

pub fn any(guns: *const Guns, tick: u32) bool {
    for (&guns.list) |*shot| if (shot.age(tick) != null) return true;
    return false;
}

test "guns: a shot lives till its earth lies, one too many takes the oldest's place" {
    const t = std.testing;
    var guns: Guns = .{};
    const ball: broadside.Ball = .{
        .level = 3,
        .from = .{ 0, 0 },
        .line = 12,
        .to = .{ 40, 60 },
        .ploughs = 9,
    };
    for (0..most + 1) |_| guns.fire(100, ball);
    try t.expectEqual(most, guns.list[0].seed);
    try t.expectEqual(1, guns.list[1].seed);
    const ends = 100 + (ball.life() + lasts_after) * frame_ticks;
    try t.expect(guns.any(ends - 1) and !guns.any(ends));
}
