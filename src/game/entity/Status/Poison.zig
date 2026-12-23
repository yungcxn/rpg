//! poison: each stack drains `drained_hp` per `per_drain` moved, on the player eased, hp by hp
const std = @import("std");
const carrier = @import("carrier.zig");
const hp = @import("../../fight/hp.zig");
const fixed = @import("engine:fixed.zig");

const Poison = @This();

const per_drain = fixed.sub(48);
const drained_hp = hp.half_heart;
const per_player_hp = @divTrunc(per_drain * carrier.player_eased, drained_hp);

// where each carrier stood last tick, and the poisoned subpixels times stacks not yet drained;
// a carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [carrier.count]@Vector(2, i32) = @splat(.{ 0, 0 }),
walked: [carrier.count]i32 = @splat(0),
unplaced: std.StaticBitSet(carrier.count) = .empty,

/// the hp carrier `slot` loses moving to `at` with `stacks` of poison
pub fn drain(self: *Poison, slot: usize, stacks: u3, at: @Vector(2, i32)) u16 {
    const from = self.last[slot];
    self.last[slot] = at;
    const placed = !self.unplaced.isSet(slot);
    self.unplaced.unset(slot);
    if (stacks == 0 or !placed) {
        self.walked[slot] = 0;
        return 0;
    }
    self.walked[slot] += fixed.distance(at, from) * @as(i32, stacks);
    const mine = slot == carrier.player;
    const per = if (mine) per_player_hp else per_drain;
    const lost = if (mine) 1 else drained_hp;
    const steps = @divTrunc(self.walked[slot], per);
    self.walked[slot] -= steps * per;
    return @intCast(@min(steps * lost, std.math.maxInt(u16)));
}

const t = std.testing;

test "poison drains 10 hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    const mob_carrier = Status.Carrier.mob(1);
    try t.expectEqual(0, statuses.drain(mob_carrier, fixed.from_px(.{ 100, 100 })));
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(0, statuses.drain(mob_carrier, fixed.from_px(.{ 900, 900 })));
    try t.expectEqual(0, statuses.drain(mob_carrier, fixed.from_px(.{ 930, 900 })));
    const stood = fixed.from_px(.{ 930, 920 });
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, stood));
    for (0..50) |_| try t.expectEqual(0, statuses.drain(mob_carrier, stood));
    statuses.add(mob_carrier, .poison, 600, 3);
    statuses.add(mob_carrier, .poison, 600, 3);
    try t.expectEqual(drained_hp, statuses.drain(mob_carrier, fixed.from_px(.{ 930, 936 })));
    const back = fixed.from_px(.{ 930, 888 });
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
    var at = fixed.from_px(.{ 200, 200 });
    _ = statuses.drain(mob_carrier, at);
    var weighted: i32 = 0;
    var drained: i32 = 0;
    var was: i32 = 0;
    for (0..20_000) |_| {
        const ticks = random.intRangeAtMost(u16, 1, 90);
        if (random.uintLessThan(u8, 20) == 0) statuses.add(mob_carrier, .poison, ticks, 3);
        _ = statuses.tick(&out);
        const stacks: i32 = statuses.stacks(mob_carrier, .poison);
        const dx: i32 = random.intRangeAtMost(i16, -6 * fixed.one, 6 * fixed.one);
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

test "the player poisoned loses a hp at a time, a third of a mob's; put elsewhere it costs none" {
    const Status = @import("../Status.zig");
    var statuses: Status = .{};
    statuses.add(.player, .poison, 600, 3);
    try t.expectEqual(0, statuses.drain(.player, .{ 0, 0 }));
    var lost: u32 = 0;
    for (1..145) |px| {
        const hp_now = statuses.drain(.player, fixed.from_px(.{ @intCast(px), 0 }));
        try t.expect(hp_now <= 1);
        lost += hp_now;
    }
    try t.expectEqual(drained_hp, lost);
    statuses.carried(.player);
    try t.expectEqual(0, statuses.drain(.player, fixed.from_px(.{ 2000, 900 })));
}
