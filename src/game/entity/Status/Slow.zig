//! pace: slow takes a quarter of the speed a stack, agility adds one; each whole tick is a turn
const std = @import("std");
const carrier = @import("carrier.zig");

const Slow = @This();

pub const quarters = 4;

// the quarter ticks a carrier has gathered toward its next turn
owed: [carrier.count]u8 = @splat(0),

/// the quarters of speed: 4 plain, one less a stack of slow, one more a stack of agility
pub fn pace(slow: u3, agility: u3) u8 {
    return quarters + @as(u8, agility) -| slow;
}

/// the turns carrier `slot` takes this tick at `pace` quarters of its speed
pub fn turns(self: *Slow, slot: usize, pace_quarters: u8) u8 {
    const owed = &self.owed[slot];
    owed.* += pace_quarters;
    defer owed.* %= quarters;
    return owed.* / quarters;
}

const t = std.testing;

test "a slowed mob acts on 3 of 4 ticks with one stack, 2 of 4 with two; weak and immune" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(2);
    var acted: usize = 0;
    for (0..4) |_| acted += statuses.turns(mob_carrier, false);
    try t.expectEqual(4, acted);
    statuses.add(mob_carrier, .slow, 900, 2);
    acted = 0;
    for (0..8) |_| acted += statuses.turns(mob_carrier, false);
    try t.expectEqual(6, acted);
    statuses.add(mob_carrier, .slow, 900, 2);
    acted = 0;
    for (0..8) |_| acted += statuses.turns(mob_carrier, false);
    try t.expectEqual(4, acted);
    try t.expectEqual(3, Status.max_for(.crab, .slow));
    try t.expectEqual(0, Status.max_for(.kite, .slow));
    try t.expectEqual(2, Status.max_for(.grazer, .slow));
}

test "agility: 5, 6, 7 turns in 4 ticks by its stacks; slow and agility take each other off" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(1);
    for (1..4) |stacks| {
        statuses.add(mob_carrier, .agility, 900, 3);
        var turned: usize = 0;
        for (0..4) |_| turned += statuses.turns(mob_carrier, false);
        try t.expectEqual(4 + stacks, turned);
    }
    statuses.add(mob_carrier, .slow, 900, 2);
    try t.expectEqual(2, statuses.stacks(mob_carrier, .agility));
    try t.expectEqual(0, statuses.stacks(mob_carrier, .slow));
    for (0..3) |_| statuses.add(mob_carrier, .slow, 900, 2);
    try t.expectEqual(1, statuses.stacks(mob_carrier, .slow));
    statuses.add(mob_carrier, .agility, 900, 3);
    try t.expectEqual(4, statuses.pace(mob_carrier));
}
