//! poison: each stack drains a hp per `px` the carrier moves (its own steps, knocks, pulls)
const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const Status = @import("../Status.zig");

const Poison = @This();

pub const px = 48;

// where each carrier stood last tick, and the poisoned px times stacks not yet drained; a
// carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [Status.carriers]Vec2 = @splat(.{ 0, 0 }),
walked: [Status.carriers]f32 = @splat(0),
unplaced: std.StaticBitSet(Status.carriers) = .empty,

/// the hp carrier k loses moving to `at` with `stacks` of poison
pub fn drain(self: *Poison, k: usize, stacks: u3, at: Vec2) u8 {
    const from = self.last[k];
    self.last[k] = at;
    const placed = !self.unplaced.isSet(k);
    self.unplaced.unset(k);
    if (stacks == 0 or !placed) {
        self.walked[k] = 0;
        return 0;
    }
    const moved = std.math.hypot(at[0] - from[0], at[1] - from[1]);
    self.walked[k] += moved * @as(f32, @floatFromInt(stacks));
    const hp = @floor(self.walked[k] / px);
    self.walked[k] -= hp * px;
    return @intFromFloat(@min(hp, 255));
}

const t = std.testing;

test "poison drains a hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    var s: Status = .{};
    const c = Status.Carrier.mob(1);
    try t.expectEqual(0, s.drain(c, .{ 100, 100 }));
    s.add(c, .poison, 600, 3);
    try t.expectEqual(0, s.drain(c, .{ 900, 900 }));
    try t.expectEqual(0, s.drain(c, .{ 930, 900 }));
    try t.expectEqual(1, s.drain(c, .{ 930, 920 }));
    for (0..50) |_| try t.expectEqual(0, s.drain(c, .{ 930, 920 }));
    s.add(c, .poison, 600, 3);
    s.add(c, .poison, 600, 3);
    try t.expectEqual(1, s.drain(c, .{ 930, 936 }));
    try t.expectEqual(3, s.drain(c, .{ 930, 888 }));
    s.clear(c);
    try t.expectEqual(0, s.drain(c, .{ 0, 0 }));
    try t.expectEqual(4, Status.max_for(.collie, .poison));
    try t.expectEqual(0, Status.max_for(.crab, .poison));
    try t.expectEqual(3, Status.max_for(.grazer, .poison));
}

test "poison fuzz: the drain never loses or invents a px" {
    var prng = std.Random.DefaultPrng.init(0x5a9);
    const random = prng.random();
    var s: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const c = Status.Carrier.mob(4);
    var at = Vec2{ 200, 200 };
    _ = s.drain(c, at);
    var weighted: f32 = 0;
    var drained: f32 = 0;
    var was: f32 = 0;
    for (0..20_000) |_| {
        const ticks = random.intRangeAtMost(u16, 1, 90);
        if (random.uintLessThan(u8, 20) == 0) s.add(c, .poison, ticks, 3);
        _ = s.tick(&out);
        const n: f32 = @floatFromInt(s.stacks(c, .poison));
        const dx: f32 = @floatFromInt(random.intRangeAtMost(i8, -6, 6));
        at[0] += dx;
        const fresh = was == 0 and n > 0;
        was = n;
        weighted = if (n == 0 or fresh) 0 else weighted + @abs(dx) * n;
        if (n == 0 or fresh) drained = 0;
        drained += @floatFromInt(s.drain(c, at));
        const held = s.poison.walked[@backingInt(c)];
        try t.expect(held >= 0 and held < px);
        try t.expectEqual(weighted, drained * px + held);
    }
}
