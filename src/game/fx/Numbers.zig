//! hit numbers: the hp mobs lose as chains and pops the view draws (view/fight/numbers.zig)

// only events and their ages live here; every motion is drawn in closed form from them; a
// mob's style is a hash of its slot and home (kb/design/ui.txt hit numbers), so no mob stores
// one: odometer and stretch sum a chain per mob and source, shrapnel throws each blow off as
// a pop and pools its status ticks in a chain at the feet

const std = @import("std");
const EngineRng = @import("engine:Rng.zig");

const Numbers = @This();

pub const Style = enum(u2) { odometer, stretch, shrapnel };
pub const Source = enum(u3) { blow, burn, poison, zap, gunk };

pub const no_mob = std.math.maxInt(u8);
const style_salt = 0x7a11;
// a chain ends this many ticks after its last add, then plays its end for end_ticks
pub const chain_ticks = 36;
pub const end_ticks = 44;
pub const pop_ticks = 40;
pub const max_chains = 24;
pub const max_pops = 24;

// FIXME perf: small debug fills and wide fields: Chain.since is u16 for at most 80 (u8: Chain 24 ->
//   16 B; the dump layout changes); view/fight/numbers.zig status_row [256]u8 needs entity_mob.max;
//   view/scene.zig add_mobs chunks [mob_tripod.max_sprites] per tripod copied into sorted (write
//   straight into sorted); form/vampire.zig buf [112]Placed of 12 B (at as [2]i8: 4 B);
//   art/menu/card_row.zig Place tx, ty as u8
//   gain: debug fills of a few KB a frame; rule (smallest int)
pub const Chain = struct {
    mob: u8 = no_mob,
    source: Source = .blow,
    style: Style = .odometer,
    total: u16 = 0,
    // the total before the last add (the odometer rolls from it)
    was: u16 = 0,
    since: u16 = 0,
    // the mob's middle when the chain ended: its end plays there, the mob may walk on
    at: @Vector(2, f32) = .{ 0, 0 },

    pub fn ended(self: Chain) bool {
        return self.since >= chain_ticks;
    }

    /// ticks since the chain ended
    pub fn end_age(self: Chain) u16 {
        return self.since - chain_ticks;
    }
};

pub const Pop = struct {
    amount: u16 = 0,
    source: Source = .blow,
    age: u8 = pop_ticks,
    at: @Vector(2, f32) = .{ 0, 0 },
    away: @Vector(2, f32) = .{ 0, 0 },
    // the mob's feet below `at`: the ground its digits land on
    foot_dy: f32 = 0,
};

chains: [max_chains]Chain = @splat(.{}),
pops: [max_pops]Pop = @splat(.{}),
next_pop: u8 = 0,

pub fn style_of(slot: usize, home: @Vector(2, f32)) Style {
    const spot: u32 = @bitCast(@as(i32, @intFromFloat(home[0])) *% 31 +%
        @as(i32, @intFromFloat(home[1])));
    const roll = EngineRng.hash(spot, style_salt +% @as(u32, @intCast(slot)));
    return @fromBackingInt(@intCast(roll % 3));
}

/// mob `mob` lost `amount` hp to `source`; `at` its middle, `away` the way the blow pushed
pub fn add(
    self: *Numbers,
    mob: u8,
    style: Style,
    source: Source,
    amount: u16,
    at: @Vector(2, f32),
    away: @Vector(2, f32),
    foot_dy: f32,
) void {
    if (amount == 0) return;
    if (style == .shrapnel and source == .blow) {
        self.pops[self.next_pop] = .{
            .amount = amount,
            .source = source,
            .age = 0,
            .at = at,
            .away = away,
            .foot_dy = foot_dy,
        };
        self.next_pop = (self.next_pop + 1) % max_pops;
        return;
    }
    const chain = self.find(mob, source) orelse self.oldest();
    if (chain.mob != mob or chain.source != source or chain.ended()) {
        chain.* = .{ .mob = mob, .source = source, .style = style };
    }
    chain.was = chain.total;
    chain.total +|= amount;
    chain.since = 0;
    chain.at = at;
}

fn find(self: *Numbers, mob: u8, source: Source) ?*Chain {
    for (&self.chains) |*chain| {
        if (chain.mob == mob and chain.source == source and !chain.ended()) return chain;
    }
    return null;
}

// a free slot, else the one whose end is furthest along
fn oldest(self: *Numbers) *Chain {
    var best = &self.chains[0];
    for (&self.chains) |*chain| {
        if (chain.mob == no_mob) return chain;
        if (chain.since > best.since) best = chain;
    }
    return best;
}

pub fn step(self: *Numbers) void {
    for (&self.chains) |*chain| {
        if (chain.mob == no_mob) continue;
        chain.since += 1;
        if (chain.since >= chain_ticks + end_ticks) chain.* = .{};
    }
    for (&self.pops) |*pop| pop.age +|= 1;
}

/// the chain ended this tick: its end plays from the mob's middle now
pub fn just_ended(chain: Chain) bool {
    return chain.mob != no_mob and chain.since == chain_ticks;
}

/// mob `mob` fell: its live chains end at once where it lies
pub fn end_mob(self: *Numbers, mob: u8, at: @Vector(2, f32)) void {
    for (&self.chains) |*chain| {
        if (chain.mob != mob or chain.ended()) continue;
        chain.since = chain_ticks;
        chain.at = at;
    }
}

test "a chain sums its adds per mob and source until it ends, then a new one starts" {
    const t = std.testing;
    var numbers: Numbers = .{};
    numbers.add(3, .odometer, .blow, 10, .{ 0, 0 }, .{ 1, 0 }, 8);
    numbers.add(3, .odometer, .blow, 20, .{ 0, 0 }, .{ 1, 0 }, 8);
    numbers.add(3, .odometer, .burn, 1, .{ 0, 0 }, .{ 0, 0 }, 8);
    numbers.add(4, .odometer, .blow, 5, .{ 0, 0 }, .{ 1, 0 }, 8);
    try t.expectEqual(30, numbers.find(3, .blow).?.total);
    try t.expectEqual(10, numbers.find(3, .blow).?.was);
    try t.expectEqual(1, numbers.find(3, .burn).?.total);
    try t.expectEqual(5, numbers.find(4, .blow).?.total);
    for (0..chain_ticks) |_| numbers.step();
    try t.expect(numbers.find(3, .blow) == null);
    numbers.add(3, .odometer, .blow, 7, .{ 0, 0 }, .{ 1, 0 }, 8);
    try t.expectEqual(7, numbers.find(3, .blow).?.total);
    for (0..chain_ticks + end_ticks) |_| numbers.step();
    for (numbers.chains) |chain| try t.expectEqual(no_mob, chain.mob);
}

test "shrapnel throws blows as pops, pools its status ticks; a fall ends a mob's chains" {
    const t = std.testing;
    var numbers: Numbers = .{};
    numbers.add(2, .shrapnel, .blow, 30, .{ 5, 6 }, .{ -1, 0 }, 9);
    numbers.add(2, .shrapnel, .poison, 2, .{ 5, 6 }, .{ 0, 0 }, 9);
    try t.expectEqual(30, numbers.pops[0].amount);
    try t.expectEqual(0, numbers.pops[0].age);
    try t.expectEqual(2, numbers.find(2, .poison).?.total);
    numbers.end_mob(2, .{ 7, 8 });
    const chain = numbers.chains[0];
    try t.expect(just_ended(chain));
    try t.expectEqual(@Vector(2, f32){ 7, 8 }, chain.at);
    try t.expect(numbers.find(2, .poison) == null);
}

test "every chain slot taken: the chain furthest along makes room" {
    var numbers: Numbers = .{};
    for (0..max_chains) |i| {
        numbers.add(@intCast(i), .stretch, .blow, 1, .{ 0, 0 }, .{ 0, 0 }, 0);
        numbers.step();
    }
    numbers.add(200, .stretch, .blow, 9, .{ 0, 0 }, .{ 0, 0 }, 0);
    try std.testing.expectEqual(200, numbers.chains[0].mob);
}

test "styles: a slot and home always roll the same, and all three come up" {
    var seen: [3]bool = @splat(false);
    for (0..40) |slot| {
        const home: @Vector(2, f32) = .{ @floatFromInt(slot * 37), 300 };
        const style = style_of(slot, home);
        try std.testing.expectEqual(style, style_of(slot, home));
        seen[@backingInt(style)] = true;
    }
    try std.testing.expect(seen[0] and seen[1] and seen[2]);
}
