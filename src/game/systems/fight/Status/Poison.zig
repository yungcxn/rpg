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
pub fn drain(self: *Poison, slot: usize, stacks: u3, at: @Vector(2, f32)) u16 {
    const from = self.last[slot];
    self.last[slot] = at;
    const placed = !self.unplaced.isSet(slot);
    self.unplaced.unset(slot);
    if (stacks == 0 or !placed) {
        self.walked[slot] = 0;
        return 0;
    }
    const moved = std.math.hypot(at[0] - from[0], at[1] - from[1]);
    self.walked[slot] += moved * @as(f32, @floatFromInt(stacks));
    const steps = @floor(self.walked[slot] / px);
    self.walked[slot] -= steps * px;
    return @intFromFloat(@min(steps * drained_hp, std.math.maxInt(u16)));
}

const t = std.testing;

test "poison drains 10 hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    var statuses: Status = .{};
    const carrier = Status.Carrier.mob(1);
    try t.expectEqual(0, statuses.drain(carrier, .{ 100, 100 }));
    statuses.add(carrier, .poison, 600, 3);
    try t.expectEqual(0, statuses.drain(carrier, .{ 900, 900 }));
    try t.expectEqual(0, statuses.drain(carrier, .{ 930, 900 }));
    try t.expectEqual(drained_hp, statuses.drain(carrier, .{ 930, 920 }));
    for (0..50) |_| try t.expectEqual(0, statuses.drain(carrier, .{ 930, 920 }));
    statuses.add(carrier, .poison, 600, 3);
    statuses.add(carrier, .poison, 600, 3);
    try t.expectEqual(drained_hp, statuses.drain(carrier, .{ 930, 936 }));
    try t.expectEqual(3 * drained_hp, statuses.drain(carrier, .{ 930, 888 }));
    statuses.clear(carrier);
    try t.expectEqual(0, statuses.drain(carrier, .{ 0, 0 }));
    try t.expectEqual(4, Status.max_for(.collie, .poison));
    try t.expectEqual(0, Status.max_for(.crab, .poison));
    try t.expectEqual(3, Status.max_for(.grazer, .poison));
}

test "poison fuzz: the drain never loses or invents a px" {
    var prng = std.Random.DefaultPrng.init(0x5a9);
    const random = prng.random();
    var statuses: Status = .{};
    var out: [Status.capacity]Status.Drop = undefined;
    const carrier = Status.Carrier.mob(4);
    var at = @Vector(2, f32){ 200, 200 };
    _ = statuses.drain(carrier, at);
    var weighted: f32 = 0;
    var drained: f32 = 0;
    var was: f32 = 0;
    for (0..20_000) |_| {
        const ticks = random.intRangeAtMost(u16, 1, 90);
        if (random.uintLessThan(u8, 20) == 0) statuses.add(carrier, .poison, ticks, 3);
        _ = statuses.tick(&out);
        const stacks: f32 = @floatFromInt(statuses.stacks(carrier, .poison));
        const dx: f32 = @floatFromInt(random.intRangeAtMost(i8, -6, 6));
        at[0] += dx;
        const fresh = was == 0 and stacks > 0;
        was = stacks;
        weighted = if (stacks == 0 or fresh) 0 else weighted + @abs(dx) * stacks;
        if (stacks == 0 or fresh) drained = 0;
        drained += @floatFromInt(statuses.drain(carrier, at) / drained_hp);
        const held = statuses.poison.walked[@backingInt(carrier)];
        try t.expect(held >= 0 and held < px);
        try t.expectEqual(weighted, drained * px + held);
    }
}

test "poison in the game: a mob moved poisoned falls at 0, mob_down heard" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    for (0..3) |_| game.statuses.add(Status.Carrier.mob(0), .poison, 60_000, 3);
    var fell = false;
    while (game.mobs.alive(0)) {
        game.mobs.pos[0][0] += 2;
        game.step(.empty);
        fell = game.sounds.contains(.mob_down);
    }
    try t.expect(fell and game.mobs.state[0] == .down);
}

test "poison: a mob left behind rests at home fresh, its stacks gone, the trip not drained" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 60);
    const carrier = Status.Carrier.mob(0);
    for (0..3) |_| game.statuses.add(carrier, .poison, 60_000, 3);
    game.step(.empty);
    game.mobs.pos[0][0] += 120;
    const far = engine.layout.tile_px * @as(f32, @floatFromInt(grid.w - 8));
    game.player.place(.{ far, far / 2 });
    game.step(.empty);
    try t.expect(game.mobs.alive(0));
    try t.expectEqual(game.mobs.row(0).hp, game.mobs.hp[0]);
    try t.expectEqual(0, game.statuses.stacks(carrier, .poison));
}
