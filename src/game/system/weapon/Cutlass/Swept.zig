//! the way his blade went in the running blow, for the moon it leaves in the air

const sweep = @import("../../../art/form/pirate/pistol/sweep.zig");

const Swept = @This();

const most = sweep.life + 1;

/// one strip frame of it: his hand as it is drawn, field px less the soles; the marks' angle
pub const Way = struct { hand: [2]f32, degrees: f32, long: f32 = 1 };

/// oldest first, the last frame of the wind up before those of the blow, `count` of them; one more
/// pushes the oldest out
ways: [most]Way = @splat(.{ .hand = .{ 0, 0 }, .degrees = 0 }),
count: u8 = 0,
/// the tick of the newest
last: u32 = 0,
level: u2 = 1,
left: bool = false,
turned: bool = false,

pub fn begin(swept: *Swept, level: u2, left: bool, turned: bool) void {
    swept.* = .{ .level = level, .left = left, .turned = turned };
}

pub fn goes(swept: *Swept, now: u32, way: Way) void {
    if (swept.count == most) {
        for (swept.ways[0 .. most - 1], swept.ways[1..]) |*older, newer| older.* = newer;
        swept.count -= 1;
    }
    swept.ways[swept.count] = way;
    swept.count += 1;
    swept.last = now;
}

/// strip frames since its newest piece, null: none or all of it gone
pub fn since(swept: *const Swept, tick: u32) ?u32 {
    if (swept.count < 2 or tick < swept.last) return null;
    const passed = (tick - swept.last) / 2;
    return if (passed < sweep.life) passed else null;
}

test "swept: the newest ways stay in their order, it is gone at its time" {
    const t = @import("std").testing;
    var swept: Swept = .{};
    swept.begin(2, false, true);
    try t.expectEqual(null, swept.since(0));
    for (0..most + 2) |k| {
        swept.goes(@intCast(2 * k), .{ .hand = .{ @floatFromInt(k), 0 }, .degrees = 0 });
    }
    for (swept.ways, 2..) |way, k| try t.expectEqual(@as(f32, @floatFromInt(k)), way.hand[0]);
    const newest = 2 * (most + 1);
    try t.expectEqual(sweep.life - 1, swept.since(newest + 2 * sweep.life - 1));
    try t.expectEqual(null, swept.since(newest + 2 * sweep.life));
}
