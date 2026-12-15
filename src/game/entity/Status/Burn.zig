//! burn: hp_per_s a second a stack, a share every tick; the share left shows on the hp bar
const std = @import("std");
const carrier = @import("carrier.zig");

const Burn = @This();

const hp_per_s = 10;
const unit = 60;

// the burnt share of a hp not yet taken (in `unit` parts), per carrier
burnt: [carrier.count]u16 = @splat(0),

/// the whole hp carrier `slot` loses this tick with `stacks` burning; the rest kept for the next
pub fn burn(self: *Burn, slot: usize, stacks: u3) u16 {
    if (stacks == 0) {
        self.burnt[slot] = 0;
        return 0;
    }
    self.burnt[slot] += hp_per_s * @as(u16, stacks);
    const hp = self.burnt[slot] / unit;
    self.burnt[slot] %= unit;
    return hp;
}

/// the share of a hp burning off carrier `slot` now, 0 to below 1
pub fn share(self: *const Burn, slot: usize) f32 {
    const part: f32 = @floatFromInt(self.burnt[slot]);
    return part / unit;
}

const t = std.testing;

test "burn takes its hp a second a stack, every tick a share; the meter clears with the burn" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(2);
    var hp: u32 = 0;
    for (0..120) |_| hp += statuses.burn(mob_carrier);
    try t.expectEqual(0, hp);
    statuses.add(mob_carrier, .burn, 600, 3);
    for (0..unit) |k| {
        hp += statuses.burn(mob_carrier);
        try t.expectEqual(hp_per_s * (k + 1) / unit, hp);
        try t.expect(statuses.burning(mob_carrier) < 1);
    }
    try t.expectEqual(hp_per_s, hp);
    statuses.add(mob_carrier, .burn, 600, 3);
    statuses.add(mob_carrier, .burn, 600, 3);
    hp = 0;
    for (0..unit) |_| hp += statuses.burn(mob_carrier);
    try t.expectEqual(3 * hp_per_s, hp);
    statuses.clear(mob_carrier);
    try t.expectEqual(0, statuses.burn(mob_carrier));
    try t.expectEqual(0, statuses.burns.burnt[@backingInt(mob_carrier)]);
    try t.expectEqual(4, Status.max_for(.kite, .burn));
    try t.expectEqual(0, Status.max_for(.banger, .burn));
}
