//! poison: each stack drains `drained_hp` per `per_drain` moved (steps, knocks, pulls)
const std = @import("std");
const carrier = @import("carrier.zig");
const fight_hp = @import("../../fight/hp.zig");
const engine_fixed = @import("engine:fixed.zig");

const Poison = @This();

const per_drain = engine_fixed.sub(48);
const drained_hp = fight_hp.half_heart;

// where each carrier stood last tick, and the poisoned subpixels times stacks not yet drained;
// a carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [carrier.count]engine_fixed.Vec = @splat(.{ 0, 0 }),
walked: [carrier.count]i32 = @splat(0),
unplaced: std.StaticBitSet(carrier.count) = .empty,

/// the hp carrier `slot` loses moving to `at` with `stacks` of poison
pub fn drain(self: *Poison, slot: usize, stacks: u3, at: engine_fixed.Vec) u16 {
    const from = self.last[slot];
    self.last[slot] = at;
    const placed = !self.unplaced.isSet(slot);
    self.unplaced.unset(slot);
    if (stacks == 0 or !placed) {
        self.walked[slot] = 0;
        return 0;
    }
    self.walked[slot] += engine_fixed.distance(at, from) * @as(i32, stacks);
    const steps = @divTrunc(self.walked[slot], per_drain);
    self.walked[slot] -= steps * per_drain;
    return @intCast(@min(steps * drained_hp, std.math.maxInt(u16)));
}

const t = std.testing;

test "poison drains 10 hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(1);
    try t.expectEqual(0, statuses.drain(mob_carrier, engine_fixed.from_px(.{ 100, 100 })));
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(0, statuses.drain(mob_carrier, engine_fixed.from_px(.{ 900, 900 })));
    try t.expectEqual(0, statuses.drain(mob_carrier, engine_fixed.from_px(.{ 930, 900 })));
    const stood = engine_fixed.from_px(.{ 930, 920 });
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, stood));
    for (0..50) |_| try t.expectEqual(0, statuses.drain(mob_carrier, stood));
    statuses.add(mob_carrier, .poison, 600, 3);
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, engine_fixed.from_px(.{ 930, 936 })));
    const back = engine_fixed.from_px(.{ 930, 888 });
    try t.expectEqual(3 * drained_hp, statuses.drain(mob_carrier, back));
    statuses.clear(mob_carrier);
    try t.expectEqual(0, statuses.drain(mob_carrier, .{ 0, 0 }));
    try t.expectEqual(4, Status.max_for(.collie, .poison));
    try t.expectEqual(0, Status.max_for(.crab, .poison));
    try t.expectEqual(3, Status.max_for(.grazer, .poison));
}

test "poison fuzz: the drain never loses or invents a subpixel" {
    const Status = @import("../Status.zig");
    var prng = std.Random.DefaultPrng.init(0x5a9);
    const random = prng.random();
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const mob_carrier = Status.Carrier.mob(4);
    var at = engine_fixed.from_px(.{ 200, 200 });
    _ = statuses.drain(mob_carrier, at);
    var weighted: i32 = 0;
    var drained: i32 = 0;
    var was: i32 = 0;
    for (0..20_000) |_| {
        const ticks = random.intRangeAtMost(u16, 1, 90);
        if (random.uintLessThan(u8, 20) == 0) statuses.add(mob_carrier, .poison, ticks, 3);
        _ = statuses.tick(&out);
        const stacks: i32 = statuses.stacks(mob_carrier, .poison);
        const dx: i32 = random.intRangeAtMost(i16, -6 * engine_fixed.one, 6 * engine_fixed.one);
        at[0] += dx;
        const fresh = was == 0 and stacks > 0;
        was = stacks;
        const step: i32 = @intCast(@abs(dx));
        weighted = if (stacks == 0 or fresh) 0 else weighted + step * stacks;
        if (stacks == 0 or fresh) drained = 0;
        drained += statuses.drain(mob_carrier, at) / drained_hp;
        const held = statuses.poison.walked[@backingInt(mob_carrier)];
        try t.expect(held >= 0 and held < per_drain);
        try t.expectEqual(weighted, drained * per_drain + held);
    }
}
