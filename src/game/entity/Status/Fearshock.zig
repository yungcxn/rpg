//! fearshock: stiff with fear, frozen whole as long as a stack is left; each runs out alone
const std = @import("std");
const carrier = @import("carrier.zig");

const Fearshock = @This();

/// a stack holds this long once those before it ran out: more stacks hold longer
pub const ticks = 60;

/// ticks the carrier stood frozen without a break, its pictures stand still with it
still: [carrier.count]u16 = @splat(0),

/// the turns a carrier takes this tick out of the `turns` it has: frozen none, but one a blow
/// still carries along (`flung`) comes down first
pub fn turns(self: *Fearshock, slot: usize, stacks: u3, flung: bool, own: u8) u8 {
    if (stacks == 0 or flung) {
        self.still[slot] = 0;
        return own;
    }
    self.still[slot] +|= 1;
    return 0;
}

const t = std.testing;

test "stacks hold one after the other, a full pile is only filled up again" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const holder = Status.Carrier.mob(1);
    statuses.shock(holder, 3, 2);
    try t.expectEqual(2, statuses.stacks(holder, .fearshock));
    for (0..ticks) |_| _ = statuses.tick(&out);
    try t.expectEqual(1, statuses.stacks(holder, .fearshock));
    statuses.shock(holder, 3, 3);
    try t.expectEqual(3, statuses.stacks(holder, .fearshock));
    for ([_]u3{ 2, 1, 0 }) |left| {
        for (0..ticks) |_| _ = statuses.tick(&out);
        try t.expectEqual(left, statuses.stacks(holder, .fearshock));
    }
    statuses.shock(holder, 0, 3);
    try t.expectEqual(0, statuses.stacks(holder, .fearshock));
}

test "frozen it takes no turn, flung by a blow it does, and stands still anew after" {
    var fears: Fearshock = .{};
    for (1..4) |stood| {
        try t.expectEqual(0, fears.turns(2, 1, false, 1));
        try t.expectEqual(stood, fears.still[2]);
    }
    try t.expectEqual(1, fears.turns(2, 1, true, 1));
    try t.expectEqual(0, fears.still[2]);
    try t.expectEqual(2, fears.turns(2, 0, false, 2));
}
