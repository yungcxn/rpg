//! stun: Shears' Snap shut stands the carrier still `ticks` a stack held
const std = @import("std");
const Status = @import("../Status.zig");

const Stun = @This();

pub const ticks = 30;

// ticks a stunned carrier still stands
left: [Status.carriers]u16 = @splat(0),

pub fn tick(self: *Stun) void {
    for (&self.left) |*l| l.* -|= 1;
}

const t = std.testing;

test "a stun stack stands its carrier still half a second a stack held, none added while stunned" {
    var s: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const c = Status.Carrier.mob(2);
    try t.expect(s.stun(c, 3));
    try t.expect(!s.acts(c));
    try t.expect(!s.stun(c, 3));
    try t.expectEqual(1, s.stacks(c, .stun));
    for (0..ticks) |_| _ = s.tick(&out);
    try t.expect(s.acts(c));
    try t.expect(s.stun(c, 3));
    try t.expectEqual(2, s.stacks(c, .stun));
    for (0..2 * ticks - 1) |_| _ = s.tick(&out);
    try t.expect(s.is_stunned(c));
    _ = s.tick(&out);
    try t.expect(!s.is_stunned(c));
    try t.expect(s.stun(c, 3));
    try t.expectEqual(3, s.stacks(c, .stun));
    try t.expectEqual(3 * ticks, s.stuns.left[@backingInt(c)]);
}
