//! charge: the carrier zaps the nearest other mob, the stacks set how often and how far
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const carrier = @import("carrier.zig");

const Charge = @This();

/// a charged carrier's zaps by its stacks: ticks between, reach in subpixels; the 4th a weak mob's
pub const every = [_]u16{ 0, 60, 30, 20, 15 };
pub const reach = [_]i32{ 0, fixed.sub(32), fixed.sub(48), fixed.sub(64), fixed.sub(80) };

// ticks until a charged carrier's next zap
zap_in: [carrier.count]u16 = @splat(0),

/// carrier `slot` zaps this tick with `stacks` held: the reach, null between zaps; a fresh charge
/// zaps on its first tick
pub fn zap(self: *Charge, slot: usize, stacks: u3) ?i32 {
    if (stacks == 0) {
        self.zap_in[slot] = 0;
        return null;
    }
    if (self.zap_in[slot] > 1) {
        self.zap_in[slot] = @min(self.zap_in[slot] - 1, every[stacks] - 1);
        return null;
    }
    self.zap_in[slot] = every[stacks];
    return reach[stacks];
}

const t = std.testing;

test "charge zaps on its first tick, then once, twice, three times a second, further each stack" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(5);
    try t.expectEqual(null, statuses.zap(mob_carrier));
    for (1..4) |stacks| {
        statuses.clear(mob_carrier);
        for (0..stacks) |_| statuses.add(mob_carrier, .charge, 6000, 3);
        var zaps: usize = 0;
        var far: i32 = 0;
        for (0..60) |_| if (statuses.zap(mob_carrier)) |zap_reach| {
            zaps += 1;
            far = zap_reach;
        };
        try t.expectEqual(stacks, zaps);
        try t.expectEqual(reach[stacks], far);
    }
    statuses.clear(mob_carrier);
    try t.expectEqual(null, statuses.zap(mob_carrier));
    try t.expectEqual(4, Status.max_for(.crab, .charge));
    for (0..4) |_| statuses.add(mob_carrier, .charge, 6000, Status.max_for(.crab, .charge));
    var zaps: usize = 0;
    for (0..60) |_| zaps += @intFromBool(statuses.zap(mob_carrier) != null);
    try t.expectEqual(4, zaps);
    try t.expectEqual(0, Status.max_for(.kite, .charge));
}

test "a charge gaining a stack between zaps zaps no later than the faster rhythm allows" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(0);
    statuses.add(mob_carrier, .charge, 6000, 3);
    try t.expect(statuses.zap(mob_carrier) != null);
    for (0..5) |_| try t.expectEqual(null, statuses.zap(mob_carrier));
    statuses.add(mob_carrier, .charge, 6000, 3);
    statuses.add(mob_carrier, .charge, 6000, 3);
    var waited: usize = 0;
    while (statuses.zap(mob_carrier) == null) waited += 1;
    try t.expect(waited < every[3]);
}
