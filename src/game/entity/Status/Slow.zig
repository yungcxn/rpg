//! slow: 25% of the carrier's speed a stack; it owes ticks and acts once a whole one gathers
const std = @import("std");
const carrier = @import("carrier.zig");

const Slow = @This();

// the ticks a slowed carrier still owes
owed: [carrier.count]f32 = @splat(0),

/// the share of speed left: 1 with no slow, 25% less a stack
pub fn pace(stacks: u3) f32 {
    return 1 - 0.25 * @as(f32, @floatFromInt(stacks));
}

/// whether carrier `slot` acts this tick at `share` of its speed
pub fn acts(self: *Slow, slot: usize, share: f32) bool {
    const owed = &self.owed[slot];
    owed.* += share;
    if (owed.* < 1) return false;
    owed.* -= 1;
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
