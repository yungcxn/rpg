//! slow: a quarter of the carrier's speed a stack, gathered in quarter ticks, acting on each whole
const std = @import("std");
const carrier = @import("carrier.zig");

const Slow = @This();

pub const quarters = 4;

// the quarter ticks a slowed carrier has gathered toward its next act
owed: [carrier.count]u8 = @splat(0),

/// the quarters of speed left: 4 with no slow, one less a stack
pub fn pace(stacks: u3) u8 {
    return quarters -| @as(u8, stacks);
}

/// whether carrier `slot` acts this tick at `pace` quarters of its speed
pub fn acts(self: *Slow, slot: usize, pace_quarters: u8) bool {
    const owed = &self.owed[slot];
    owed.* += pace_quarters;
    if (owed.* < quarters) return false;
    owed.* -= quarters;
    return true;
}

const t = std.testing;

test "a slowed mob acts on 3 of 4 ticks with one stack, 2 of 4 with two; weak and immune" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(2);
    var acted: usize = 0;
    for (0..4) |_| acted += @intFromBool(statuses.acts(mob_carrier));
    try t.expectEqual(4, acted);
    statuses.add(mob_carrier, .slow, 900, 2);
    acted = 0;
    for (0..8) |_| acted += @intFromBool(statuses.acts(mob_carrier));
    try t.expectEqual(6, acted);
    statuses.add(mob_carrier, .slow, 900, 2);
    acted = 0;
    for (0..8) |_| acted += @intFromBool(statuses.acts(mob_carrier));
    try t.expectEqual(4, acted);
    try t.expectEqual(3, Status.max_for(.crab, .slow));
    try t.expectEqual(0, Status.max_for(.kite, .slow));
    try t.expectEqual(2, Status.max_for(.grazer, .slow));
}
