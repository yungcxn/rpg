//! poison: each stack drains `drained_hp` per `px` the carrier moves (steps, knocks, pulls)
const std = @import("std");
const Status = @import("../Status.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const engine = @import("engine");
const grid = @import("../../../world/overworld/grid.zig");
const player_health = @import("../../../player/health.zig");

const Poison = @This();

pub const px = 48;
pub const drained_hp = player_health.half_heart;

// where each carrier stood last tick, and the poisoned px times stacks not yet drained; a
// carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [Status.carriers]@Vector(2, f32) = @splat(.{ 0, 0 }),
walked: [Status.carriers]f32 = @splat(0),
unplaced: std.StaticBitSet(Status.carriers) = .empty,

/// the hp carrier k loses moving to `at` with `stacks` of poison
pub fn drain(self: *Poison, k: usize, stacks: u3, at: @Vector(2, f32)) u16 {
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
    const steps = @floor(self.walked[k] / px);
    self.walked[k] -= steps * px;
    return @intFromFloat(@min(steps * drained_hp, std.math.maxInt(u16)));
}

const t = std.testing;

test "poison drains 10 hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    var s: Status = .{};
    const c = Status.Carrier.mob(1);
    try t.expectEqual(0, s.drain(c, .{ 100, 100 }));
    s.add(c, .poison, 600, 3);
    try t.expectEqual(0, s.drain(c, .{ 900, 900 }));
    try t.expectEqual(0, s.drain(c, .{ 930, 900 }));
    try t.expectEqual(drained_hp, s.drain(c, .{ 930, 920 }));
    for (0..50) |_| try t.expectEqual(0, s.drain(c, .{ 930, 920 }));
    s.add(c, .poison, 600, 3);
    s.add(c, .poison, 600, 3);
    try t.expectEqual(drained_hp, s.drain(c, .{ 930, 936 }));
    try t.expectEqual(3 * drained_hp, s.drain(c, .{ 930, 888 }));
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
    var at = @Vector(2, f32){ 200, 200 };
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
        drained += @floatFromInt(s.drain(c, at) / drained_hp);
        const held = s.poison.walked[@backingInt(c)];
        try t.expect(held >= 0 and held < px);
        try t.expectEqual(weighted, drained * px + held);
    }
}

test "poison in the game: a mob moved poisoned falls at 0, mob_down heard" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 60);
    for (0..3) |_| g.statuses.add(Status.Carrier.mob(0), .poison, 60_000, 3);
    var fell = false;
    while (g.mobs.alive(0)) {
        g.mobs.pos[0][0] += 2;
        g.step(.empty);
        fell = g.sounds.contains(.mob_down);
    }
    try t.expect(fell and g.mobs.state[0] == .down);
}

test "poison: a mob left behind rests at home fresh, its stacks gone, the trip not drained" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 60);
    const c = Status.Carrier.mob(0);
    for (0..3) |_| g.statuses.add(c, .poison, 60_000, 3);
    g.step(.empty);
    g.mobs.pos[0][0] += 120;
    const far = engine.layout.tile_px * @as(f32, @floatFromInt(grid.w - 8));
    g.player.place(.{ far, far / 2 });
    g.step(.empty);
    try t.expect(g.mobs.alive(0));
    try t.expectEqual(g.mobs.row(0).hp, g.mobs.hp[0]);
    try t.expectEqual(0, g.statuses.stacks(c, .poison));
}
