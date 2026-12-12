//! burn: a hp a second a stack, taken a share every tick; the share left shows on the hp bar
const std = @import("std");
const Status = @import("../Status.zig");

const Burn = @This();

const hp_per_s = 1;
const unit = 60;

// the burnt share of a hp not yet taken (in `unit` parts), per carrier
burnt: [Status.carriers]u16 = @splat(0),

/// the whole hp carrier k loses this tick with `stacks` burning; the rest kept for the next
pub fn burn(self: *Burn, k: usize, stacks: u3) u8 {
    if (stacks == 0) {
        self.burnt[k] = 0;
        return 0;
    }
    self.burnt[k] += hp_per_s * @as(u16, stacks);
    const hp = self.burnt[k] / unit;
    self.burnt[k] %= unit;
    return @intCast(hp);
}

/// the share of a hp burning off carrier k now, 0 to below 1
pub fn share(self: *const Burn, k: usize) f32 {
    const part: f32 = @floatFromInt(self.burnt[k]);
    return part / unit;
}

const t = std.testing;

test "burn takes a hp a second a stack, every tick a share; the meter clears with the burn" {
    var s: Status = .{};
    const c = Status.Carrier.mob(2);
    var hp: u32 = 0;
    for (0..120) |_| hp += s.burn(c);
    try t.expectEqual(0, hp);
    s.add(c, .burn, 600, 3);
    for (0..60) |k| {
        hp += s.burn(c);
        if (k < 59) try t.expectEqual(0, hp);
        try t.expect(s.burning(c) < 1);
    }
    try t.expectEqual(1, hp);
    s.add(c, .burn, 600, 3);
    s.add(c, .burn, 600, 3);
    hp = 0;
    for (0..60) |_| hp += s.burn(c);
    try t.expectEqual(3, hp);
    s.clear(c);
    try t.expectEqual(0, s.burn(c));
    try t.expectEqual(0, s.fire.burnt[@backingInt(c)]);
    try t.expectEqual(4, Status.max_for(.kite, .burn));
    try t.expectEqual(0, Status.max_for(.banger, .burn));
}
