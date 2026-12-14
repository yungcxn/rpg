//! stun: Shears' Snap shut stands the carrier still `ticks` a stack held
const std = @import("std");
const carriers = @import("carriers.zig");

const Stun = @This();

pub const ticks = 30;

// ticks a stunned carrier still stands
left: [carriers.count]u16 = @splat(0),

pub fn tick(self: *Stun) void {
    for (&self.left) |*left| left.* -|= 1;
}

const t = std.testing;

test "a stun stack stands its carrier still half a second a stack held, none added while stunned" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const carrier = Status.Carrier.mob(2);
    try t.expect(statuses.stun(carrier, 3));
    try t.expect(!statuses.acts(carrier));
    try t.expect(!statuses.stun(carrier, 3));
    try t.expectEqual(1, statuses.stacks(carrier, .stun));
    for (0..ticks) |_| _ = statuses.tick(&out);
    try t.expect(statuses.acts(carrier));
    try t.expect(statuses.stun(carrier, 3));
    try t.expectEqual(2, statuses.stacks(carrier, .stun));
    for (0..2 * ticks - 1) |_| _ = statuses.tick(&out);
    try t.expect(statuses.is_stunned(carrier));
    _ = statuses.tick(&out);
    try t.expect(!statuses.is_stunned(carrier));
    try t.expect(statuses.stun(carrier, 3));
    try t.expectEqual(3, statuses.stacks(carrier, .stun));
    try t.expectEqual(3 * ticks, statuses.stuns.left[@backingInt(carrier)]);
}
