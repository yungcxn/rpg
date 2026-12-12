//! statuses: buffs and debuffs on the player and the mobs, stacks each on its own timer

// a hit adds a stack, each stack runs its own clock and drops alone, so an effect fades step by
// step (kb/design/combat.txt statuses); one table for every carrier, sized so it never runs full
const std = @import("std");
const Mobs = @import("../../entities/Mobs.zig");
const status = @import("../../fight/status.zig");

const Status = @This();
const Slow = @import("Status/slow.zig");
const Poison = @import("Status/poison.zig");
const Burn = @import("Status/burn.zig");
const Charge = @import("Status/charge.zig");
const Stun = @import("Status/stun.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const mob_kinds = @import("../../entities/mobs/kinds.zig");

pub const Rule = struct { max: u3, ticks: u16 };
pub const rules = std.EnumArray(status.Kind, Rule).init(.{
    .slow = .{ .max = 2, .ticks = 3 * 60 },
    .mend = .{ .max = 6, .ticks = 60 },
    .annoying = .{ .max = 3, .ticks = 3 * 60 },
    .poison = .{ .max = 3, .ticks = 4 * 60 },
    // no clock: `tick` passes it by, a misfire spends a stack (`spend`)
    .gunk = .{ .max = 3, .ticks = 1 },
    .burn = .{ .max = 3, .ticks = 3 * 60 },
    .charge = .{ .max = 3, .ticks = 3 * 60 },
    .stun = .{ .max = 3, .ticks = 4 * 60 },
});
/// ticks a stun lasts for each stun stack held when it starts (the user 2026-12-09: 0.5 s)
/// the share of its own attack's harm a gunked mob's misfire deals itself, by the stacks it
/// held: 1 50%, 2 75%, 3 100% (the user 2026-12-08)
pub const misfire_share = [_]f32{ 0, 0.5, 0.75, 1 };
/// px a carrier moves for one poison stack to drain a hp
/// hp a burn stack takes a second, a share of it every tick, counted in sixtieths of a hp
/// how near a mob must be to turn on an annoying source, by its stacks
pub const annoy_reach = [_]f32{ 0, 32, 48, 64 };
comptime {
    std.debug.assert(Charge.every.len == rules.get(.charge).max + 2);
    std.debug.assert(annoy_reach.len == rules.get(.annoying).max + 1);
}
const max_stacks = 6;

/// who carries it: the player, or mob i as mob(i)
pub const Carrier = enum(u8) {
    player = 0,
    _,

    pub fn mob(i: usize) Carrier {
        return @fromBackingInt(@intCast(i + 1));
    }
};

const Entry = struct {
    carrier: Carrier = .player,
    kind: status.Kind = .slow,
    stacks: u3 = 0,
    timers: [max_stacks]u16 = @splat(0),
};

/// a carrier index: the player, then each mob
pub const carriers = mob_types.max + 1;

pub const capacity = (mob_types.max + 1) * std.enums.values(status.Kind).len;

/// stacks that ran out on a tick
pub const Drop = struct { carrier: Carrier, kind: status.Kind, n: u3 };

entries: [capacity]Entry = @splat(.{}),
slow: Slow = .{},
poison: Poison = .{},
fire: Burn = .{},
charge: Charge = .{},
stuns: Stun = .{},

/// a mob kind's standing against a status (its kind row)
pub fn affinity(k: mob_types.Kind, kind: status.Kind) status.Affinity {
    return mob_kinds.table.get(k).resist.get(kind);
}

/// the stacks a mob of kind `k` may take: none immune, one more weak
pub fn max_for(k: mob_types.Kind, kind: status.Kind) u3 {
    return max_of(k, kind, rules.get(kind).max);
}

/// the stacks a mob of kind `k` may take where a source allows `max` (the moon sword's
/// level 1 mist one)
pub fn max_of(k: mob_types.Kind, kind: status.Kind, max: u3) u3 {
    return switch (affinity(k, kind)) {
        .immune => 0,
        .normal => max,
        .weak => @min(max + 1, max_stacks),
    };
}

/// whether a carrier acts this tick: slowed it skips a share of ticks, so it moves and attacks
/// slower alike
pub fn acts(s: *Status, c: Carrier) bool {
    if (s.stuns.left[@backingInt(c)] > 0) return false;
    return s.slow.acts(@backingInt(c), s.pace(c));
}

fn find(s: *const Status, c: Carrier, kind: status.Kind) ?usize {
    for (s.entries, 0..) |e, k| if (e.stacks > 0 and e.carrier == c and e.kind == kind) {
        return k;
    };
    return null;
}

pub fn stacks(s: *const Status, c: Carrier, kind: status.Kind) u3 {
    const k = s.find(c, kind) orelse return 0;
    return s.entries[k].stacks;
}

/// mob i takes `count` stacks of `kind` up to `most`, each lasting the rule's ticks; false when
/// it can carry none (a status weapon's hit is this call)
pub fn inflict(s: *Status, i: usize, kind: status.Kind, most: u3, count: usize) bool {
    if (most == 0) return false;
    for (0..count) |_| s.add(.mob(i), kind, rules.get(kind).ticks, most);
    return true;
}

/// a stack of `ticks`, up to `max` (the rule's, one more on a weak mob): past it the stack
/// nearest its end starts over
pub fn add(s: *Status, c: Carrier, kind: status.Kind, ticks: u16, max: u3) void {
    if (max == 0 or ticks == 0) return;
    const k = s.find(c, kind) orelse for (s.entries, 0..) |e, free| {
        if (e.stacks == 0) {
            s.entries[free] = .{ .carrier = c, .kind = kind };
            if (kind == .poison) s.poison.unplaced.set(@backingInt(c));
            break free;
        }
    } else unreachable;
    const e = &s.entries[k];
    if (e.stacks < max) {
        e.timers[e.stacks] = ticks;
        e.stacks += 1;
        return;
    }
    const shortest = std.mem.indexOfMin(u16, e.timers[0..e.stacks]);
    e.timers[shortest] = @max(e.timers[shortest], ticks);
}

/// every stack of a carrier gone (a respawned mob, the player's death)
pub fn clear(s: *Status, c: Carrier) void {
    for (&s.entries) |*e| if (e.carrier == c) {
        e.stacks = 0;
    };
    const k = @backingInt(c);
    s.slow.owed[k] = 0;
    s.poison.walked[k] = 0;
    s.fire.burnt[k] = 0;
    s.charge.zap_in[k] = 0;
    s.stuns.left[k] = 0;
}

/// the hp poison drains as the carrier moves to `at` (every px alike: its own steps, knocks,
/// pulls); called every tick for every carrier; a fresh poison counts from where its first
/// drain finds the carrier
pub fn drain(s: *Status, c: Carrier, at: @Vector(2, f32)) u8 {
    return s.poison.drain(@backingInt(c), s.stacks(c, .poison), at);
}

/// the whole hp a burning carrier loses this tick: every tick a share by its stacks, the rest
/// kept for the next (an unburnt carrier keeps none)
pub fn burn(s: *Status, c: Carrier) u8 {
    return s.fire.burn(@backingInt(c), s.stacks(c, .burn));
}

/// the share of a hp burning off a carrier now, 0 to below 1 (the hp bar's smooth end)
pub fn burning(s: *const Status, c: Carrier) f32 {
    return s.fire.share(@backingInt(c));
}

/// a charged carrier zaps this tick: the reach of the zap, null between zaps; a fresh charge
/// zaps on its first tick, then by the stacks it holds then
pub fn zap(s: *Status, c: Carrier) ?f32 {
    return s.charge.zap(@backingInt(c), s.stacks(c, .charge));
}

/// a gunked carrier's attack misfires: one stack spent; the stacks it held before (0: no misfire)
pub fn spend(s: *Status, c: Carrier) u3 {
    const k = s.find(c, .gunk) orelse return 0;
    const held = s.entries[k].stacks;
    s.entries[k].stacks -= 1;
    return held;
}

/// one tick: every stack's clock runs, the ones at their end drop; `out` gets each entry's drops
pub fn tick(s: *Status, out: *[capacity]Drop) []Drop {
    s.stuns.tick();
    var n: usize = 0;
    for (&s.entries) |*e| {
        if (e.stacks == 0 or e.kind == .gunk) continue;
        var kept: u3 = 0;
        for (e.timers[0..e.stacks]) |left| if (left > 1) {
            e.timers[kept] = left - 1;
            kept += 1;
        };
        const dropped = e.stacks - kept;
        e.stacks = kept;
        if (dropped == 0) continue;
        out[n] = .{ .carrier = e.carrier, .kind = e.kind, .n = dropped };
        n += 1;
    }
    return out[0..n];
}

/// a stun stack (up to `max`) and a stun as long as the stacks then held, unless the carrier
/// stands stunned already; true when it took one
pub fn stun(s: *Status, c: Carrier, max: u3) bool {
    if (max == 0 or s.stuns.left[@backingInt(c)] > 0) return false;
    s.add(c, .stun, rules.get(.stun).ticks, max);
    s.stuns.left[@backingInt(c)] = Stun.ticks * @as(u16, s.stacks(c, .stun));
    return true;
}

pub fn is_stunned(s: *const Status, c: Carrier) bool {
    return s.stuns.left[@backingInt(c)] > 0;
}

/// the share of speed left: 1 with no slow, 25% less a stack
pub fn pace(s: *const Status, c: Carrier) f32 {
    return Slow.pace(s.stacks(c, .slow));
}

const t = std.testing;

test "a hit adds a stack, each drops on its own clock, past the max the shortest starts over" {
    var s: Status = .{};
    var out: [capacity]Drop = undefined;
    const c = Carrier.mob(3);
    s.add(c, .slow, 4, 2);
    for (0..2) |_| _ = s.tick(&out);
    s.add(c, .slow, 4, 2);
    try t.expectEqual(2, s.stacks(c, .slow));
    try t.expectEqual(0.5, s.pace(c));
    s.add(c, .slow, 4, 2);
    try t.expectEqual(2, s.stacks(c, .slow));
    for (0..3) |_| try t.expectEqual(0, s.tick(&out).len);
    const drops = s.tick(&out);
    try t.expectEqual(1, drops.len);
    try t.expectEqual(Drop{ .carrier = c, .kind = .slow, .n = 2 }, drops[0]);
    try t.expectEqual(0, s.stacks(c, .slow));
    try t.expectEqual(1, s.pace(c));
}

// the drain meter's invariant over any walk: the hp drained times poison_px plus what it still
// holds is every px moved times the stacks then, and it holds less than a hp
test "carriers and kinds keep apart; a cleared carrier keeps nothing; immune takes no stack" {
    var s: Status = .{};
    s.add(.player, .mend, 60, 6);
    s.add(Carrier.mob(0), .slow, 60, 2);
    s.add(Carrier.mob(1), .slow, 60, 0);
    try t.expectEqual(1, s.stacks(.player, .mend));
    try t.expectEqual(0, s.stacks(.player, .slow));
    try t.expectEqual(0, s.stacks(Carrier.mob(1), .slow));
    s.clear(Carrier.mob(0));
    try t.expectEqual(0, s.stacks(Carrier.mob(0), .slow));
    try t.expectEqual(1, s.stacks(.player, .mend));
}

test "the table holds every kind on every carrier at once" {
    var s: Status = .{};
    for (0..mob_types.max + 1) |c| for (std.enums.values(status.Kind)) |kind| {
        s.add(@fromBackingInt(@intCast(c)), kind, 9, rules.get(kind).max);
    };
    for (0..mob_types.max + 1) |c| for (std.enums.values(status.Kind)) |kind| {
        try t.expectEqual(1, s.stacks(@fromBackingInt(@intCast(c)), kind));
    };
}

// every state one entry reaches under adds and ticks, small clocks walked whole: stacks in
// range, a tick drops exactly the stacks at 1, a stack never outlives the ticks it was given
test "a status entry walked whole: stacks in range, drops exactly at their end" {
    const Seen = std.AutoHashMapUnmanaged([max_stacks + 1]u16, void);
    var seen: Seen = .empty;
    defer seen.deinit(t.allocator);
    var todo: std.ArrayList(Status) = .empty;
    defer todo.deinit(t.allocator);
    const c = Carrier.mob(0);
    try todo.append(t.allocator, .{});
    var out: [capacity]Drop = undefined;
    while (todo.pop()) |state| {
        const e = state.entries[0];
        var key: [max_stacks + 1]u16 = @splat(0);
        key[0] = e.stacks;
        var sorted = e.timers;
        std.mem.sort(u16, sorted[0..e.stacks], {}, std.sort.asc(u16));
        @memcpy(key[1..][0..e.stacks], sorted[0..e.stacks]);
        if ((try seen.getOrPut(t.allocator, key)).found_existing) continue;
        try t.expect(e.stacks <= 3);
        for (e.timers[0..e.stacks]) |tm| try t.expect(tm >= 1 and tm <= 4);
        var next = state;
        const at_end = std.mem.count(u16, e.timers[0..e.stacks], &.{1});
        const drops = next.tick(&out);
        try t.expectEqual(at_end, if (drops.len == 0) 0 else drops[0].n);
        try t.expectEqual(e.stacks - at_end, next.stacks(c, .slow));
        try todo.append(t.allocator, next);
        for (1..5) |ticks| {
            var added = state;
            added.add(c, .slow, @intCast(ticks), 3);
            try todo.append(t.allocator, added);
        }
    }
    try t.expect(seen.count() > 30);
}

test "gunk keeps no clock: the carrier's attacks spend it, a stack each, held counts first" {
    var s: Status = .{};
    var out: [capacity]Drop = undefined;
    const c = Carrier.mob(1);
    for (0..3) |_| s.add(c, .gunk, rules.get(.gunk).ticks, 3);
    for (0..600) |_| try t.expectEqual(0, s.tick(&out).len);
    try t.expectEqual(3, s.stacks(c, .gunk));
    try t.expectEqual(3, s.spend(c));
    try t.expectEqual(2, s.spend(c));
    try t.expectEqual(1, s.spend(c));
    try t.expectEqual(0, s.spend(c));
    try t.expectEqual(0, s.stacks(c, .gunk));
}

test "gunk: the tripod stacks one more, the kite none" {
    try t.expectEqual(4, max_of(.tripod, .gunk, 3));
    try t.expectEqual(0, max_of(.kite, .gunk, 3));
    try t.expectEqual(2, max_of(.crab, .gunk, 2));
}
