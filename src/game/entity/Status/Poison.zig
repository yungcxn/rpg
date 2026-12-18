//! poison: each stack drains `drained_hp` per `px` the carrier moves (steps, knocks, pulls)
const std = @import("std");
const carrier = @import("carrier.zig");
const fight_hp = @import("../../fight/hp.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const Poison = @This();

pub const px = 48;
const drained_hp = fight_hp.half_heart;

// where each carrier stood last tick, and the poisoned px times stacks not yet drained; a
// carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [carrier.count]@Vector(2, f32) = @splat(.{ 0, 0 }),
walked: [carrier.count]f32 = @splat(0),
unplaced: std.StaticBitSet(carrier.count) = .empty,

/// the hp carrier `slot` loses moving to `at` with `stacks` of poison
pub fn drain(self: *Poison, slot: usize, stacks: u3, at: @Vector(2, f32)) u16 {
    const from = self.last[slot];
    self.last[slot] = at;
    const placed = !self.unplaced.isSet(slot);
    self.unplaced.unset(slot);
    if (stacks == 0 or !placed) {
        self.walked[slot] = 0;
        return 0;
    }
    const moved = engine_vecmath.distance(at, from);
    self.walked[slot] += moved * @as(f32, @floatFromInt(stacks));
    const steps = @floor(self.walked[slot] / px);
    self.walked[slot] -= steps * px;
    return @intFromFloat(@min(steps * drained_hp, std.math.maxInt(u16)));
}

const t = std.testing;

test "poison drains 10 hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(1);
    try t.expectEqual(0, statuses.drain(mob_carrier, .{ 100, 100 }));
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(0, statuses.drain(mob_carrier, .{ 900, 900 }));
    try t.expectEqual(0, statuses.drain(mob_carrier, .{ 930, 900 }));
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, .{ 930, 920 }));
    for (0..50) |_| try t.expectEqual(0, statuses.drain(mob_carrier, .{ 930, 920 }));
    statuses.add(mob_carrier, .poison, 600, 3);
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, .{ 930, 936 }));
    try t.expectEqual(3 * drained_hp, statuses.drain(mob_carrier, .{ 930, 888 }));
    statuses.clear(mob_carrier);
    try t.expectEqual(0, statuses.drain(mob_carrier, .{ 0, 0 }));
    try t.expectEqual(4, Status.max_for(.collie, .poison));
    try t.expectEqual(0, Status.max_for(.crab, .poison));
    try t.expectEqual(3, Status.max_for(.grazer, .poison));
}

test "poison fuzz: the drain never loses or invents a px" {
    const Status = @import("../Status.zig");
    var prng = std.Random.DefaultPrng.init(0x5a9);
    const random = prng.random();
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const mob_carrier = Status.Carrier.mob(4);
    var at = @Vector(2, f32){ 200, 200 };
    _ = statuses.drain(mob_carrier, at);
    var weighted: f32 = 0;
    var drained: f32 = 0;
    var was: f32 = 0;
    for (0..20_000) |_| {
        const ticks = random.intRangeAtMost(u16, 1, 90);
        if (random.uintLessThan(u8, 20) == 0) statuses.add(mob_carrier, .poison, ticks, 3);
        _ = statuses.tick(&out);
        const stacks: f32 = @floatFromInt(statuses.stacks(mob_carrier, .poison));
        const dx: f32 = @floatFromInt(random.intRangeAtMost(i8, -6, 6));
        at[0] += dx;
        const fresh = was == 0 and stacks > 0;
        was = stacks;
        weighted = if (stacks == 0 or fresh) 0 else weighted + @abs(dx) * stacks;
        if (stacks == 0 or fresh) drained = 0;
        drained += @floatFromInt(statuses.drain(mob_carrier, at) / drained_hp);
        const held = statuses.poison.walked[@backingInt(mob_carrier)];
        try t.expect(held >= 0 and held < px);
        try t.expectEqual(weighted, drained * px + held);
    }
}
