//! statuses: buffs and debuffs on the player and the mobs, stacks each on its own timer

// a hit adds a stack, each stack runs its own clock and drops alone, so an effect fades step by
// step (kb/design/combat.txt statuses); one table for every carrier, sized so it never runs full
const std = @import("std");
const game_fight_status = @import("../fight/status.zig");
const fixed = @import("engine:fixed.zig");

const Status = @This();
const carrier = @import("Status/carrier.zig");
const Slow = @import("Status/Slow.zig");
const Poison = @import("Status/Poison.zig");
const Burn = @import("Status/Burn.zig");
const Charge = @import("Status/Charge.zig");
const Stun = @import("Status/Stun.zig");
const Breath = @import("Status/Breath.zig");
const Fearshock = @import("Status/Fearshock.zig");
const Spin = @import("Status/Spin.zig");
pub const Lift = @import("Status/Lift.zig");
const entity_mob = @import("mob.zig");
const mob_kind = @import("mob/kind.zig");

pub const Rule = struct { max: u3, ticks: u16 };
pub const rules = std.EnumArray(game_fight_status.Kind, Rule).init(.{
    .slow = .{ .max = 2, .ticks = 3 * 60 },
    .mend = .{ .max = 6, .ticks = 60 },
    .annoying = .{ .max = 3, .ticks = 3 * 60 },
    .poison = .{ .max = 3, .ticks = 4 * 60 },
    // no clock: `tick` passes it by, a misfire spends a stack (`spend`)
    .gunk = .{ .max = 3, .ticks = 1 },
    .burn = .{ .max = 3, .ticks = 3 * 60 },
    .charge = .{ .max = 3, .ticks = 3 * 60 },
    .clap = .{ .max = 3, .ticks = 3 * 60 },
    .stun = .{ .max = 3, .ticks = 4 * 60 },
    .hamstrung = .{ .max = 2, .ticks = 1 },
    .wound = .{ .max = 3, .ticks = 5 * 60 },
    .agility = .{ .max = 3, .ticks = 4 * 60 },
    .clawed = .{ .max = 5, .ticks = 1 },
    .fearshock = .{ .max = 3, .ticks = Fearshock.ticks },
    .x_mark = .{ .max = 2, .ticks = 1 },
});
/// the share of its own attack's harm a gunked mob's misfire deals itself, by the stacks it
/// held: 1 50%, 2 75%, 3 100% (the user 2026-12-08)
pub const misfire_percent = [_]u16{ 0, 50, 75, 100 };
/// a hamstrung mob's next wind up acts one tick in this many, so it runs this many times long
pub const limp_stretch = 2;
/// subpixels a mob turns on an annoying source from, by its stacks
pub const annoy_reach = [_]i32{
    0,
    fixed.sub(32),
    fixed.sub(48),
    fixed.sub(64),
};
comptime {
    std.debug.assert(Charge.every.len == rules.get(.charge).max + 2);
    std.debug.assert(annoy_reach.len == rules.get(.annoying).max + 1);
}
const max_stacks = 6;
/// the most stacks an armed mob carries
const armed_most = 5;
/// a stack of so many ticks never runs out
pub const kept = std.math.maxInt(u16);

/// who carries it: the player, or mob i as mob(i)
pub const Carrier = enum(u8) {
    player = 0,
    _,

    pub fn mob(i: usize) Carrier {
        return @fromBackingInt(@intCast(i + 1));
    }

    /// its place in the row of mobs, so their looks run out of step (the player as the first)
    pub fn place(self: Carrier) u32 {
        return @backingInt(self) -| 1;
    }
};

const Entry = struct {
    carrier: Carrier = .player,
    kind: game_fight_status.Kind = .slow,
    stacks: u3 = 0,
    timers: [max_stacks]u16 = @splat(0),
    /// ticks since a stack last landed (added or started over), held at its top
    landed_ago: u8 = std.math.maxInt(u8),
};

/// an entry for every carrier and kind, so it never runs full
pub const capacity = carrier.count * std.enums.values(game_fight_status.Kind).len;

/// stacks that ran out on a tick
pub const Drop = struct { carrier: Carrier, kind: game_fight_status.Kind, n: u3 };

entries: [capacity]Entry = @splat(.{}),
// the kinds each carrier holds stacks of: most lookups miss and need no scan of the entries
held: [carrier.count]std.EnumSet(game_fight_status.Kind) = @splat(.empty),
slow: Slow = .{},
poison: Poison = .{},
burns: Burn = .{},
charge: Charge = .{},
stuns: Stun = .{},
breath: Breath = .{},
fears: Fearshock = .{},
spin: Spin = .{},
lift: Lift = .{},

fn affinity(kind_of_mob: entity_mob.Kind, kind: game_fight_status.Kind) game_fight_status.Affinity {
    return mob_kind.table.get(kind_of_mob).resist.get(kind);
}

/// none immune, one more weak
pub fn max_for(kind_of_mob: entity_mob.Kind, kind: game_fight_status.Kind) u3 {
    return max_of(kind_of_mob, kind, rules.get(kind).max);
}

/// where a source allows `max` (the moon sword's level 1 mist one)
pub fn max_of(kind_of_mob: entity_mob.Kind, kind: game_fight_status.Kind, max: u3) u3 {
    return switch (affinity(kind_of_mob, kind)) {
        .immune => 0,
        .normal => max,
        .weak => @min(max + 1, max_stacks),
        .armed => armed_most,
    };
}

/// the ticks a stack of `ticks` lasts on such a mob: one armed by it keeps it
pub fn lasts(kind_of_mob: entity_mob.Kind, kind: game_fight_status.Kind, ticks: u16) u16 {
    return if (affinity(kind_of_mob, kind) == .armed) kept else ticks;
}

/// whether the carrier lives by its stacks of `kind`: they burn it no hp and stay
pub fn armed(self: *const Status, holder: Carrier, kind: game_fight_status.Kind) bool {
    const index = self.find(holder, kind) orelse return false;
    return self.entries[index].timers[0] == kept;
}

/// the turns the carrier takes this tick: slowed it skips a share of ticks, agile it takes two on
/// some, so it moves and attacks slower or quicker alike; stunned none; frightened stiff none
/// either, unless a blow still carries it along (`flung`)
pub fn turns(self: *Status, holder: Carrier, flung: bool) u8 {
    const slot = @backingInt(holder);
    const shocks = self.stacks(holder, .fearshock);
    if (self.stuns.left[slot] > 0) return self.fears.turns(slot, shocks, flung, 0);
    return self.fears.turns(slot, shocks, flung, self.slow.turns(slot, self.pace(holder)));
}

fn find(self: *const Status, holder: Carrier, kind: game_fight_status.Kind) ?usize {
    if (!self.held[@backingInt(holder)].contains(kind)) return null;
    for (&self.entries, 0..) |*entry, k| {
        const held = entry.stacks > 0 and entry.carrier == holder and entry.kind == kind;
        if (held) return k;
    }
    return null;
}

pub fn stacks(self: *const Status, holder: Carrier, kind: game_fight_status.Kind) u3 {
    const index = self.find(holder, kind) orelse return 0;
    return self.entries[index].stacks;
}

/// ticks since the carrier's last stack of `kind` landed, held at its top (none: the top)
pub fn landed_ago(self: *const Status, holder: Carrier, kind: game_fight_status.Kind) u8 {
    const index = self.find(holder, kind) orelse return std.math.maxInt(u8);
    return self.entries[index].landed_ago;
}

/// mob i takes `count` stacks of `kind` up to `most`, each lasting the rule's ticks; false when
/// it can carry none (a status weapon's hit is this call)
pub fn inflict(self: *Status, i: usize, kind: game_fight_status.Kind, most: u3, count: usize) bool {
    if (most == 0) return false;
    for (0..count) |_| self.add(.mob(i), kind, rules.get(kind).ticks, most);
    return true;
}

/// a stack of `ticks`, up to `max` (the rule's, one more on a weak mob): past it the stack
/// nearest its end starts over; slow and agility take a stack off each other instead
pub fn add(self: *Status, holder: Carrier, kind: game_fight_status.Kind, ticks: u16, max: u3) void {
    if (max == 0 or ticks == 0) return;
    if (game_fight_status.reverse(kind)) |reverse| if (self.find(holder, reverse)) |index| {
        self.take_one(index);
        return;
    };
    const index = self.find(holder, kind) orelse for (&self.entries, 0..) |*entry, free| {
        if (entry.stacks == 0) {
            entry.* = .{ .carrier = holder, .kind = kind };
            self.held[@backingInt(holder)].insert(kind);
            if (kind == .poison) self.carried(holder);
            break free;
        }
    } else unreachable;
    const entry = &self.entries[index];
    entry.landed_ago = 0;
    if (entry.stacks < max) {
        entry.timers[entry.stacks] = ticks;
        entry.stacks += 1;
        return;
    }
    const shortest = std.mem.indexOfMin(u16, entry.timers[0..entry.stacks]);
    entry.timers[shortest] = @max(entry.timers[shortest], ticks);
}

/// every stack of a carrier gone (a respawned mob, the player's death)
pub fn clear(self: *Status, holder: Carrier) void {
    const slot = @backingInt(holder);
    if (self.held[slot].count() > 0) for (&self.entries) |*entry| if (entry.carrier == holder) {
        entry.stacks = 0;
    };
    self.held[slot] = .empty;
    self.slow.owed[slot] = 0;
    self.poison.walked[slot] = 0;
    self.burns.burnt[slot] = 0;
    self.charge.zap_in[slot] = 0;
    self.stuns.left[slot] = 0;
    self.breath.left[slot] = 0;
    self.fears.still[slot] = 0;
    self.spin.clear(holder);
    self.lift.clear(holder);
}

/// the hp poison drains as the carrier moves to `at` (every px alike: its own steps, knocks,
/// pulls); called every tick for every carrier; a fresh poison counts from where its first
/// drain finds the carrier
pub fn drain(self: *Status, holder: Carrier, at: @Vector(2, i32)) u16 {
    return self.poison.drain(@backingInt(holder), self.stacks(holder, .poison), at);
}

/// the whole hp a burning carrier loses this tick: every tick a share by its stacks, the rest
/// kept for the next (an unburnt carrier keeps none)
pub fn burn(self: *Status, holder: Carrier) u16 {
    const burning_it = if (self.armed(holder, .burn)) 0 else self.stacks(holder, .burn);
    return self.burns.tick(@backingInt(holder), burning_it);
}

/// the share of a hp burning off a carrier now, 0 to below 1 (the hp bar's smooth end)
pub fn burning(self: *const Status, holder: Carrier) f32 {
    return self.burns.share(@backingInt(holder));
}

/// a charged carrier zaps this tick: the reach of the zap, null between zaps; a fresh charge
/// zaps on its first tick, then by the stacks it holds then
pub fn zap(self: *Status, holder: Carrier) ?i32 {
    return self.charge.zap(@backingInt(holder), self.stacks(holder, .charge));
}

/// a clockless kind's stack spent by the carrier's attack (a gunked one misfires, a hamstrung one
/// winds up long) or an armed one's; the stacks it held before (0: none spent)
pub fn spend(self: *Status, holder: Carrier, kind: game_fight_status.Kind) u3 {
    const index = self.find(holder, kind) orelse return 0;
    std.debug.assert(game_fight_status.clockless(kind) or self.armed(holder, kind));
    const held = self.entries[index].stacks;
    self.take_one(index);
    return held;
}

fn take_one(self: *Status, index: usize) void {
    const entry = &self.entries[index];
    entry.stacks -= 1;
    if (entry.stacks == 0) self.held[@backingInt(entry.carrier)].remove(entry.kind);
}

/// every stack of `kind` out of the carrier at once
pub fn drop(self: *Status, holder: Carrier, kind: game_fight_status.Kind) void {
    while (self.find(holder, kind)) |index| self.take_one(index);
}

/// put elsewhere, not walked there: its poison counts from where it stands next
pub fn carried(self: *Status, holder: Carrier) void {
    self.poison.unplaced.set(@backingInt(holder));
}

/// every stack of `kind` on the carrier ends in `ticks`, together (a full clap stack's wait)
pub fn pin(self: *Status, holder: Carrier, kind: game_fight_status.Kind, ticks: u16) void {
    const index = self.find(holder, kind) orelse return;
    const entry = &self.entries[index];
    @memset(entry.timers[0..entry.stacks], ticks);
}

/// ticks until the carrier's last stack of `kind` runs out (a pinned stack's wait), 0: none
pub fn ends_in(self: *const Status, holder: Carrier, kind: game_fight_status.Kind) u16 {
    const index = self.find(holder, kind) orelse return 0;
    const entry = &self.entries[index];
    return std.mem.max(u16, entry.timers[0..entry.stacks]);
}

/// one tick: every stack's clock runs, the ones at their end drop; `out` gets each entry's drops
pub fn tick(self: *Status, out: *[capacity]Drop) []Drop {
    self.stuns.tick();
    self.breath.tick();
    self.spin.tick();
    self.lift.tick();
    var count: usize = 0;
    for (&self.entries) |*entry| {
        if (entry.stacks == 0) continue;
        entry.landed_ago +|= 1;
        if (game_fight_status.clockless(entry.kind)) continue;
        var stay: u3 = 0;
        for (entry.timers[0..entry.stacks]) |left| if (left > 1) {
            entry.timers[stay] = if (left == kept) kept else left - 1;
            stay += 1;
        };
        const dropped = entry.stacks - stay;
        entry.stacks = stay;
        if (stay == 0) self.held[@backingInt(entry.carrier)].remove(entry.kind);
        if (dropped == 0) continue;
        out[count] = .{ .carrier = entry.carrier, .kind = entry.kind, .n = dropped };
        count += 1;
    }
    return out[0..count];
}

/// `laid` stun stacks (up to `max`) and a stun as long as the stacks then held, unless the
/// carrier stands stunned already; true when it took them
pub fn stun(self: *Status, holder: Carrier, max: u3, laid: u3) bool {
    if (max == 0 or self.stuns.left[@backingInt(holder)] > 0) return false;
    for (0..laid) |_| self.add(holder, .stun, rules.get(.stun).ticks, max);
    const held: u16 = self.stacks(holder, .stun);
    self.stuns.left[@backingInt(holder)] = Stun.ticks * held;
    return true;
}

/// `count` stacks of fear, each running out after those there; a full pile (`max`) only starts
/// over
pub fn shock(self: *Status, holder: Carrier, max: u3, count: usize) void {
    const each = rules.get(.fearshock).ticks;
    for (0..count) |_| {
        const full = self.stacks(holder, .fearshock) == max;
        self.add(holder, .fearshock, self.ends_in(holder, .fearshock) + each, max);
        if (!full or max == 0) continue;
        const entry = &self.entries[self.find(holder, .fearshock).?];
        for (entry.timers[0..max], 1..) |*left, nth| left.* = each * @as(u16, @intCast(nth));
    }
}

/// it stands frozen with fear
pub fn is_stiff(self: *const Status, holder: Carrier) bool {
    return self.fears.still[@backingInt(holder)] > 0;
}

/// the tick the pictures of it are at: stiff it stands still in all of them
pub fn shown_tick(self: *const Status, holder: Carrier, tick_now: u32) u32 {
    return tick_now -% self.fears.still[@backingInt(holder)];
}

pub fn is_stunned(self: *const Status, holder: Carrier) bool {
    return self.stuns.left[@backingInt(holder)] > 0;
}

/// the quarters of speed: 4 plain, one less a stack of slow, one more a stack of agility
pub fn pace(self: *const Status, holder: Carrier) u8 {
    return Slow.pace(self.stacks(holder, .slow), self.stacks(holder, .agility));
}

const t = std.testing;

test "a hit adds a stack, each drops on its own clock, past the max the shortest starts over" {
    var statuses: Status = .{};
    var out: [capacity]Drop = undefined;
    const holder = Carrier.mob(3);
    statuses.add(holder, .slow, 4, 2);
    for (0..2) |_| _ = statuses.tick(&out);
    statuses.add(holder, .slow, 4, 2);
    try t.expectEqual(2, statuses.stacks(holder, .slow));
    try t.expectEqual(2, statuses.pace(holder));
    statuses.add(holder, .slow, 4, 2);
    try t.expectEqual(2, statuses.stacks(holder, .slow));
    for (0..3) |_| try t.expectEqual(0, statuses.tick(&out).len);
    const drops = statuses.tick(&out);
    try t.expectEqual(1, drops.len);
    try t.expectEqual(Drop{ .carrier = holder, .kind = .slow, .n = 2 }, drops[0]);
    try t.expectEqual(0, statuses.stacks(holder, .slow));
    try t.expectEqual(4, statuses.pace(holder));
}

test "carriers and kinds keep apart; a cleared carrier keeps nothing; immune takes no stack" {
    var statuses: Status = .{};
    statuses.add(.player, .mend, 60, 6);
    statuses.add(Carrier.mob(0), .slow, 60, 2);
    statuses.add(Carrier.mob(1), .slow, 60, 0);
    try t.expectEqual(1, statuses.stacks(.player, .mend));
    try t.expectEqual(0, statuses.stacks(.player, .slow));
    try t.expectEqual(0, statuses.stacks(Carrier.mob(1), .slow));
    statuses.clear(Carrier.mob(0));
    try t.expectEqual(0, statuses.stacks(Carrier.mob(0), .slow));
    try t.expectEqual(1, statuses.stacks(.player, .mend));
}

test "the held sets match the entries through adds, ticks, spends and clears" {
    var statuses: Status = .{};
    var out: [capacity]Drop = undefined;
    var prng: std.Random.DefaultPrng = .init(5);
    const random = prng.random();
    for (0..4000) |_| {
        const holder: Carrier = @fromBackingInt(random.uintLessThan(u8, carrier.count));
        const kind = random.enumValue(game_fight_status.Kind);
        switch (random.uintLessThan(u8, 8)) {
            0...3 => statuses.add(holder, kind, random.intRangeAtMost(u16, 1, 4), 3),
            4, 5 => _ = statuses.tick(&out),
            6 => if (game_fight_status.clockless(kind)) {
                _ = statuses.spend(holder, kind);
            },
            else => statuses.clear(holder),
        }
        for (0..carrier.count) |slot| for (std.enums.values(game_fight_status.Kind)) |each| {
            var any = false;
            for (&statuses.entries) |*entry| {
                const here = @backingInt(entry.carrier) == slot and entry.kind == each;
                any = any or (here and entry.stacks > 0);
            }
            try t.expectEqual(any, statuses.held[slot].contains(each));
        };
    }
}

// agility and slow take each other off, so it never stands beside the rest
test "the table holds every other kind on every carrier at once" {
    const together = std.EnumSet(game_fight_status.Kind).initOne(.agility).complement();
    var statuses: Status = .{};
    for (0..entity_mob.max + 1) |slot| {
        var kinds = together.iterator();
        while (kinds.next()) |kind| {
            statuses.add(@fromBackingInt(@intCast(slot)), kind, 9, rules.get(kind).max);
        }
    }
    for (0..entity_mob.max + 1) |slot| {
        var kinds = together.iterator();
        while (kinds.next()) |kind| {
            try t.expectEqual(1, statuses.stacks(@fromBackingInt(@intCast(slot)), kind));
        }
    }
}

// every state one entry reaches under adds and ticks, small clocks walked whole: stacks in
// range, a tick drops exactly the stacks at 1, a stack never outlives the ticks it was given
test "a fight_status entry walked whole: stacks in range, drops exactly at their end" {
    const Seen = std.AutoHashMapUnmanaged([max_stacks + 1]u16, void);
    var seen: Seen = .empty;
    defer seen.deinit(t.allocator);
    var todo: std.ArrayList(Status) = .empty;
    defer todo.deinit(t.allocator);
    const holder = Carrier.mob(0);
    try todo.append(t.allocator, .{});
    var out: [capacity]Drop = undefined;
    while (todo.pop()) |state| {
        const entry = state.entries[0];
        var key: [max_stacks + 1]u16 = @splat(0);
        key[0] = entry.stacks;
        var sorted = entry.timers;
        std.mem.sort(u16, sorted[0..entry.stacks], {}, std.sort.asc(u16));
        @memcpy(key[1..][0..entry.stacks], sorted[0..entry.stacks]);
        if ((try seen.getOrPut(t.allocator, key)).found_existing) continue;
        try t.expect(entry.stacks <= 3);
        for (entry.timers[0..entry.stacks]) |timer| try t.expect(timer >= 1 and timer <= 4);
        var next = state;
        const at_end = std.mem.count(u16, entry.timers[0..entry.stacks], &.{1});
        const drops = next.tick(&out);
        try t.expectEqual(at_end, if (drops.len == 0) 0 else drops[0].n);
        try t.expectEqual(entry.stacks - at_end, next.stacks(holder, .slow));
        try todo.append(t.allocator, next);
        for (1..5) |ticks| {
            var added = state;
            added.add(holder, .slow, @intCast(ticks), 3);
            try todo.append(t.allocator, added);
        }
    }
    try t.expect(seen.count() > 30);
}

test "pinned stacks drop together on the pin's tick" {
    var statuses: Status = .{};
    var out: [capacity]Drop = undefined;
    const holder = Carrier.mob(2);
    for (0..3) |_| {
        statuses.add(holder, .clap, rules.get(.clap).ticks, 3);
        _ = statuses.tick(&out);
    }
    statuses.pin(holder, .clap, 5);
    try t.expectEqual(5, statuses.ends_in(holder, .clap));
    for (0..4) |_| try t.expectEqual(0, statuses.tick(&out).len);
    const drops = statuses.tick(&out);
    try t.expectEqual(Drop{ .carrier = holder, .kind = .clap, .n = 3 }, drops[0]);
}

test "gunk keeps no clock: the carrier's attacks spend it, a stack each, held counts first" {
    var statuses: Status = .{};
    var out: [capacity]Drop = undefined;
    const holder = Carrier.mob(1);
    for (0..3) |_| statuses.add(holder, .gunk, rules.get(.gunk).ticks, 3);
    for (0..600) |_| try t.expectEqual(0, statuses.tick(&out).len);
    try t.expectEqual(3, statuses.stacks(holder, .gunk));
    try t.expectEqual(3, statuses.spend(holder, .gunk));
    try t.expectEqual(2, statuses.spend(holder, .gunk));
    try t.expectEqual(1, statuses.spend(holder, .gunk));
    try t.expectEqual(0, statuses.spend(holder, .gunk));
    try t.expectEqual(0, statuses.stacks(holder, .gunk));
}

test "gunk: the tripod stacks one more, the kite none" {
    try t.expectEqual(4, max_of(.tripod, .gunk, 3));
    try t.expectEqual(0, max_of(.kite, .gunk, 3));
    try t.expectEqual(2, max_of(.crab, .gunk, 2));
}

test "an armed carrier's burn keeps no clock and takes no hp, its attacks spend it" {
    var statuses: Status = .{};
    var out: [capacity]Drop = undefined;
    const holder = Carrier.mob(1);
    const most = max_for(.demon, .burn);
    const ticks = lasts(.demon, .burn, rules.get(.burn).ticks);
    for (0..most + 2) |_| statuses.add(holder, .burn, ticks, most);
    for (0..600) |_| {
        try t.expectEqual(0, statuses.tick(&out).len);
        try t.expectEqual(0, statuses.burn(holder));
    }
    try t.expect(statuses.armed(holder, .burn));
    try t.expectEqual(armed_most, statuses.spend(holder, .burn));
    try t.expectEqual(armed_most - 1, statuses.stacks(holder, .burn));
    const crab_ticks = lasts(.crab, .burn, rules.get(.burn).ticks);
    try t.expectEqual(rules.get(.burn).ticks, crab_ticks);
}

test "a landing counts from 0 on every add, a full stack's start over too, a clockless one alike" {
    var status: Status = .{};
    const holder = Carrier.mob(0);
    var out: [capacity]Drop = undefined;
    try t.expectEqual(std.math.maxInt(u8), status.landed_ago(holder, .slow));
    status.add(holder, .slow, 60, 1);
    try t.expectEqual(0, status.landed_ago(holder, .slow));
    _ = status.tick(&out);
    _ = status.tick(&out);
    try t.expectEqual(2, status.landed_ago(holder, .slow));
    status.add(holder, .slow, 60, 1);
    try t.expectEqual(1, status.stacks(holder, .slow));
    try t.expectEqual(0, status.landed_ago(holder, .slow));
    status.add(holder, .gunk, 1, 2);
    _ = status.tick(&out);
    try t.expectEqual(1, status.landed_ago(holder, .gunk));
}
