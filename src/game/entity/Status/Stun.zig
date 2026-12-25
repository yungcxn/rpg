//! stun: Shears' Snap shut stands the carrier still `ticks` a stack held
const std = @import("std");
const carrier = @import("carrier.zig");

const Stun = @This();

pub const ticks = 30;

// ticks a stunned carrier still stands
left: [carrier.count]u16 = @splat(0),

pub fn tick(self: *Stun) void {
    for (&self.left) |*left| left.* -|= 1;
}

const t = std.testing;

test "a stun stack stands its carrier still half a second a stack held, none added while stunned" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const mob_carrier = Status.Carrier.mob(2);
    try t.expect(statuses.stun(mob_carrier, 3, 1));
    try t.expectEqual(0, statuses.turns(mob_carrier, false));
    try t.expect(!statuses.stun(mob_carrier, 3, 1));
    try t.expectEqual(1, statuses.stacks(mob_carrier, .stun));
    for (0..ticks) |_| _ = statuses.tick(&out);
    try t.expectEqual(1, statuses.turns(mob_carrier, false));
    try t.expect(statuses.stun(mob_carrier, 3, 1));
    try t.expectEqual(2, statuses.stacks(mob_carrier, .stun));
    for (0..2 * ticks - 1) |_| _ = statuses.tick(&out);
    try t.expect(statuses.is_stunned(mob_carrier));
    _ = statuses.tick(&out);
    try t.expect(!statuses.is_stunned(mob_carrier));
    try t.expect(statuses.stun(mob_carrier, 3, 1));
    try t.expectEqual(3, statuses.stacks(mob_carrier, .stun));
    try t.expectEqual(3 * ticks, statuses.stuns.left[@backingInt(mob_carrier)]);
}
