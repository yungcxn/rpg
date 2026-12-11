//! statuses: buffs and debuffs on the player and the mobs, stacks each on its own timer

// a hit adds a stack, each stack runs its own clock and drops alone, so an effect fades step by
// step (kb/design.txt statuses); one table for every carrier, sized so it never runs full
const std = @import("std");
const robots = @import("../machines/robots.zig");
const robots_max = robots.max;

const Status = @This();

pub const Kind = enum(u3) {
    // the moon sword's mist: 25% of move and attack speed a stack
    slow,
    // Slowheal: a half heart as each stack runs out
    mend,
    // a spear's hook or the bait: the machines in reach swing at the carrier, not the player
    annoying,
    // Fallow's sap: each stack drains hp by the distance the carrier moves
    poison,
    // Dreck's gunk in the joints: no clock, the carrier's next attacks spend it, each misfiring
    gunk,
    // the fire scroll's flames: hp drains every tick, the faster the more stacks
    burn,
    // the thunder scroll's charge: the carrier zaps the nearest other mob, the stacks set how
    // often and how far
    charge,
    // Shears' Snap shut: a back cut puts the lamp out, the carrier stands still `stun_ticks` a
    // stack held; no stack is added while it stands stunned
    stun,
};

/// a mob's standing against a status, from what it is
pub const Affinity = enum { immune, normal, weak };

pub const Rule = struct { max: u3, ticks: u16 };
pub const rules = std.EnumArray(Kind, Rule).init(.{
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
pub const stun_ticks = 30;
/// the share of its own attack's harm a gunked mob's misfire deals itself, by the stacks it
/// held: 1 50%, 2 75%, 3 100% (the user 2026-12-08)
pub const misfire_share = [_]f32{ 0, 0.5, 0.75, 1 };
/// px a carrier moves for one poison stack to drain a hp
pub const poison_px = 48;
/// hp a burn stack takes a second, a share of it every tick, counted in sixtieths of a hp
pub const burn_hp_per_s = 1;
pub const burn_unit = 60;
/// a charged carrier's zaps by its stacks: how often (ticks between) and how far (px); the 4th
/// a weak mob's
pub const zap_every = [_]u16{ 0, 60, 30, 20, 15 };
pub const zap_reach = [_]f32{ 0, 32, 48, 64, 80 };
/// how near a machine must be to turn on an annoying source, by its stacks
pub const annoy_reach = [_]f32{ 0, 32, 48, 64 };
comptime {
    std.debug.assert(zap_every.len == rules.get(.charge).max + 2);
    std.debug.assert(annoy_reach.len == rules.get(.annoying).max + 1);
}
pub const max_stacks = 6;

/// who carries it: the player, or machine i as robot(i)
pub const Carrier = enum(u8) {
    player = 0,
    _,

    pub fn robot(i: usize) Carrier {
        return @fromBackingInt(@intCast(i + 1));
    }
};

const Entry = struct {
    carrier: Carrier = .player,
    kind: Kind = .slow,
    stacks: u3 = 0,
    timers: [max_stacks]u16 = @splat(0),
};

pub const capacity = (robots_max + 1) * std.enums.values(Kind).len;

/// stacks that ran out on a tick
pub const Drop = struct { carrier: Carrier, kind: Kind, n: u3 };

entries: [capacity]Entry = @splat(.{}),
// FIXME: below the shared stack table, each status bolts on its own per carrier arrays (owed
// for slow; last, walked, unplaced for poison; burnt, zap_in, stunned) and its own fns in this
// 593 line file: Status.zig keeps the table, each status's mechanics go to Status/<kind>.zig,
// so a new status is one file and one enum line
// the ticks a slowed carrier still owes: it acts when a whole one has gathered
owed: [robots_max + 1]f32 = @splat(0),
// where each carrier stood last tick, and the poisoned px times stacks not yet drained; a
// carrier freshly poisoned is unplaced until its next drain notes where it stands
last: [robots_max + 1][2]f32 = @splat(.{ 0, 0 }),
walked: [robots_max + 1]f32 = @splat(0),
unplaced: std.StaticBitSet(robots_max + 1) = .empty,
// the burnt share of a hp not yet taken (in burn_unit parts), per carrier: the hp bar shows it
// drain smoothly
burnt: [robots_max + 1]u16 = @splat(0),
// ticks until a charged carrier's next zap
zap_in: [robots_max + 1]u16 = @splat(0),
// ticks a stunned carrier still stands
stunned: [robots_max + 1]u16 = @splat(0),

/// a machine kind's standing against a status: from what it is
// FIXME: every machine kind's resistances are a switch here, far from the creature rows: the
// third kind trait kept outside machines/ (with Wellchain.sizes and Uses.shies_light). A row
// field needs the status enum below machines/ (layers): decide where the enum lives first
pub fn affinity(k: robots.Kind, kind: Kind) Affinity {
    return switch (kind) {
        .slow => switch (k) {
            // many little sprung legs: the cold mist stiffens the springs
            .crab => .weak,
            // three long jointed legs
            .tripod => .weak,
            // it rides the wind on its reel line: the mist sinks below it
            .kite => .immune,
            .grazer, .collie, .banger, .pigeonhole => .normal,
        },
        .poison => switch (k) {
            // a lean runner: its lines run hot and carry the sap fast
            .collie => .weak,
            // the shell seals the cuts: the sap never gets in
            .crab => .immune,
            .grazer, .banger, .tripod, .kite, .pigeonhole => .normal,
        },
        .gunk => switch (k) {
            // three long jointed legs: the grime clogs every knee
            .tripod => .weak,
            // no joints to foul: it rides the wind on its reel
            .kite => .immune,
            .grazer, .collie, .crab, .banger, .pigeonhole => .normal,
        },
        .burn => switch (k) {
            // a cloth sail on a reel: it catches at once
            .kite => .weak,
            // a boiler built to hold fire inside it
            .banger => .immune,
            .grazer, .collie, .crab, .tripod, .pigeonhole => .normal,
        },
        .charge => switch (k) {
            // one whole metal shell: the charge runs all over it
            .crab => .weak,
            // the reel line runs to the ground: the charge drains away
            .kite => .immune,
            .grazer, .collie, .banger, .tripod, .pigeonhole => .normal,
        },
        .mend => .immune,
        .annoying, .stun => .normal,
    };
}

/// the stacks a machine of kind `k` may take: none immune, one more weak
pub fn max_for(k: robots.Kind, kind: Kind) u3 {
    return max_of(k, kind, rules.get(kind).max);
}

/// the stacks a machine of kind `k` may take where a source allows `max` (the moon sword's
/// level 1 mist one)
pub fn max_of(k: robots.Kind, kind: Kind, max: u3) u3 {
    return switch (affinity(k, kind)) {
        .immune => 0,
        .normal => max,
        .weak => @min(max + 1, max_stacks),
    };
}

/// whether a carrier acts this tick: slowed it skips a share of ticks, so it moves and attacks
/// slower alike
pub fn acts(s: *Status, c: Carrier) bool {
    if (s.stunned[@backingInt(c)] > 0) return false;
    const owed = &s.owed[@backingInt(c)];
    owed.* += s.pace(c);
    if (owed.* < 1) return false;
    owed.* -= 1;
    return true;
}

// FIXME: perf and shape: the table is sized exactly (machines + 1) x kinds, yet every stacks()
// call scans all of it (136 entries; several queries per machine per tick from acts, drain,
// burn, zap, Annoy, Effects): index entries[carrier][kind] directly and find, the free slot
// search and the Entry's carrier and kind fields go
fn find(s: *const Status, c: Carrier, kind: Kind) ?usize {
    for (s.entries, 0..) |e, k| if (e.stacks > 0 and e.carrier == c and e.kind == kind) {
        return k;
    };
    return null;
}

pub fn stacks(s: *const Status, c: Carrier, kind: Kind) u3 {
    const k = s.find(c, kind) orelse return 0;
    return s.entries[k].stacks;
}

/// a stack of `ticks`, up to `max` (the rule's, one more on a weak mob): past it the stack
/// nearest its end starts over
pub fn add(s: *Status, c: Carrier, kind: Kind, ticks: u16, max: u3) void {
    if (max == 0 or ticks == 0) return;
    const k = s.find(c, kind) orelse for (s.entries, 0..) |e, free| {
        if (e.stacks == 0) {
            s.entries[free] = .{ .carrier = c, .kind = kind };
            if (kind == .poison) s.unplaced.set(@backingInt(c));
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

/// every stack of a carrier gone (a respawned machine, the player's death)
pub fn clear(s: *Status, c: Carrier) void {
    for (&s.entries) |*e| if (e.carrier == c) {
        e.stacks = 0;
    };
    s.owed[@backingInt(c)] = 0;
    s.walked[@backingInt(c)] = 0;
    s.burnt[@backingInt(c)] = 0;
    s.zap_in[@backingInt(c)] = 0;
    s.stunned[@backingInt(c)] = 0;
}

/// the hp poison drains as the carrier moves to `at` (every px alike: its own steps, knocks,
/// pulls); called every tick for every carrier; a fresh poison counts from where its first
/// drain finds the carrier
pub fn drain(s: *Status, c: Carrier, at: [2]f32) u8 {
    const k = @backingInt(c);
    const from = s.last[k];
    s.last[k] = at;
    const n = s.stacks(c, .poison);
    const placed = !s.unplaced.isSet(k);
    s.unplaced.unset(k);
    if (n == 0 or !placed) {
        s.walked[k] = 0;
        return 0;
    }
    const moved = std.math.hypot(at[0] - from[0], at[1] - from[1]);
    s.walked[k] += moved * @as(f32, @floatFromInt(n));
    const hp = @floor(s.walked[k] / poison_px);
    s.walked[k] -= hp * poison_px;
    return @intFromFloat(@min(hp, 255));
}

/// the whole hp a burning carrier loses this tick: every tick a share by its stacks, the rest
/// kept for the next (an unburnt carrier keeps none)
pub fn burn(s: *Status, c: Carrier) u8 {
    const k = @backingInt(c);
    const n = s.stacks(c, .burn);
    if (n == 0) {
        s.burnt[k] = 0;
        return 0;
    }
    s.burnt[k] += burn_hp_per_s * @as(u16, n);
    const hp = s.burnt[k] / burn_unit;
    s.burnt[k] %= burn_unit;
    return @intCast(hp);
}

/// the share of a hp burning off a carrier now, 0 to below 1 (the hp bar's smooth end)
pub fn burning(s: *const Status, c: Carrier) f32 {
    const part: f32 = @floatFromInt(s.burnt[@backingInt(c)]);
    return part / burn_unit;
}

/// a charged carrier zaps this tick: the reach of the zap, null between zaps; a fresh charge
/// zaps on its first tick, then by the stacks it holds then
pub fn zap(s: *Status, c: Carrier) ?f32 {
    const k = @backingInt(c);
    const n = s.stacks(c, .charge);
    if (n == 0) {
        s.zap_in[k] = 0;
        return null;
    }
    if (s.zap_in[k] > 1) {
        s.zap_in[k] = @min(s.zap_in[k] - 1, zap_every[n] - 1);
        return null;
    }
    s.zap_in[k] = zap_every[n];
    return zap_reach[n];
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
    for (&s.stunned) |*left| left.* -|= 1;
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
    if (max == 0 or s.stunned[@backingInt(c)] > 0) return false;
    s.add(c, .stun, rules.get(.stun).ticks, max);
    s.stunned[@backingInt(c)] = stun_ticks * @as(u16, s.stacks(c, .stun));
    return true;
}

pub fn is_stunned(s: *const Status, c: Carrier) bool {
    return s.stunned[@backingInt(c)] > 0;
}

/// the share of speed left: 1 with no slow, 25% less a stack
pub fn pace(s: *const Status, c: Carrier) f32 {
    return 1 - 0.25 * @as(f32, @floatFromInt(s.stacks(c, .slow)));
}

const t = std.testing;

test "a hit adds a stack, each drops on its own clock, past the max the shortest starts over" {
    var s: Status = .{};
    var out: [capacity]Drop = undefined;
    const c = Carrier.robot(3);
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

test "a slowed machine acts on 3 of 4 ticks with one stack, 2 of 4 with two; weak and immune" {
    var s: Status = .{};
    const c = Carrier.robot(2);
    var n: usize = 0;
    for (0..4) |_| n += @intFromBool(s.acts(c));
    try t.expectEqual(4, n);
    s.add(c, .slow, 900, 2);
    n = 0;
    for (0..8) |_| n += @intFromBool(s.acts(c));
    try t.expectEqual(6, n);
    s.add(c, .slow, 900, 2);
    n = 0;
    for (0..8) |_| n += @intFromBool(s.acts(c));
    try t.expectEqual(4, n);
    try t.expectEqual(3, max_for(.crab, .slow));
    try t.expectEqual(0, max_for(.kite, .slow));
    try t.expectEqual(2, max_for(.grazer, .slow));
}

test "poison drains a hp per 48 px a stack, nothing standing still; collie weak, crab immune" {
    var s: Status = .{};
    const c = Carrier.robot(1);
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
    try t.expectEqual(4, max_for(.collie, .poison));
    try t.expectEqual(0, max_for(.crab, .poison));
    try t.expectEqual(3, max_for(.grazer, .poison));
}

// the drain meter's invariant over any walk: the hp drained times poison_px plus what it still
// holds is every px moved times the stacks then, and it holds less than a hp
test "poison fuzz: the drain never loses or invents a px" {
    var prng = std.Random.DefaultPrng.init(0x5a9);
    const random = prng.random();
    var s: Status = .{};
    var out: [capacity]Drop = undefined;
    const c = Carrier.robot(4);
    var at = [2]f32{ 200, 200 };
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
        const held = s.walked[@backingInt(c)];
        try t.expect(held >= 0 and held < poison_px);
        try t.expectEqual(weighted, drained * poison_px + held);
    }
}

test "carriers and kinds keep apart; a cleared carrier keeps nothing; immune takes no stack" {
    var s: Status = .{};
    s.add(.player, .mend, 60, 6);
    s.add(Carrier.robot(0), .slow, 60, 2);
    s.add(Carrier.robot(1), .slow, 60, 0);
    try t.expectEqual(1, s.stacks(.player, .mend));
    try t.expectEqual(0, s.stacks(.player, .slow));
    try t.expectEqual(0, s.stacks(Carrier.robot(1), .slow));
    s.clear(Carrier.robot(0));
    try t.expectEqual(0, s.stacks(Carrier.robot(0), .slow));
    try t.expectEqual(1, s.stacks(.player, .mend));
}

test "the table holds every kind on every carrier at once" {
    var s: Status = .{};
    for (0..robots_max + 1) |c| for (std.enums.values(Kind)) |kind| {
        s.add(@fromBackingInt(@intCast(c)), kind, 9, rules.get(kind).max);
    };
    for (0..robots_max + 1) |c| for (std.enums.values(Kind)) |kind| {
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
    const c = Carrier.robot(0);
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
    const c = Carrier.robot(1);
    for (0..3) |_| s.add(c, .gunk, rules.get(.gunk).ticks, 3);
    for (0..600) |_| try t.expectEqual(0, s.tick(&out).len);
    try t.expectEqual(3, s.stacks(c, .gunk));
    try t.expectEqual(3, s.spend(c));
    try t.expectEqual(2, s.spend(c));
    try t.expectEqual(1, s.spend(c));
    try t.expectEqual(0, s.spend(c));
    try t.expectEqual(0, s.stacks(c, .gunk));
}

test "burn takes a hp a second a stack, every tick a share; the meter clears with the burn" {
    var s: Status = .{};
    const c = Carrier.robot(2);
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
    try t.expectEqual(0, s.burnt[@backingInt(c)]);
    try t.expectEqual(4, max_for(.kite, .burn));
    try t.expectEqual(0, max_for(.banger, .burn));
}

test "charge zaps on its first tick, then once, twice, three times a second, further each stack" {
    var s: Status = .{};
    const c = Carrier.robot(5);
    try t.expectEqual(null, s.zap(c));
    for (1..4) |n| {
        s.clear(c);
        for (0..n) |_| s.add(c, .charge, 6000, 3);
        var zaps: usize = 0;
        var reach: f32 = 0;
        for (0..60) |_| if (s.zap(c)) |r| {
            zaps += 1;
            reach = r;
        };
        try t.expectEqual(n, zaps);
        try t.expectEqual(zap_reach[n], reach);
    }
    s.clear(c);
    try t.expectEqual(null, s.zap(c));
    try t.expectEqual(4, max_for(.crab, .charge));
    for (0..4) |_| s.add(c, .charge, 6000, max_for(.crab, .charge));
    var zaps: usize = 0;
    for (0..60) |_| zaps += @intFromBool(s.zap(c) != null);
    try t.expectEqual(4, zaps);
    try t.expectEqual(0, max_for(.kite, .charge));
}

test "a charge gaining a stack between zaps zaps no later than the faster rhythm allows" {
    var s: Status = .{};
    const c = Carrier.robot(0);
    s.add(c, .charge, 6000, 3);
    try t.expect(s.zap(c) != null);
    for (0..5) |_| try t.expectEqual(null, s.zap(c));
    s.add(c, .charge, 6000, 3);
    s.add(c, .charge, 6000, 3);
    var waited: usize = 0;
    while (s.zap(c) == null) waited += 1;
    try t.expect(waited < zap_every[3]);
}

test "gunk: the tripod stacks one more, the kite none" {
    try t.expectEqual(4, max_of(.tripod, .gunk, 3));
    try t.expectEqual(0, max_of(.kite, .gunk, 3));
    try t.expectEqual(2, max_of(.crab, .gunk, 2));
}

test "a stun stack stands its carrier still half a second a stack held, none added while stunned" {
    var s: Status = .{};
    var out: [capacity]Drop = undefined;
    const c = Carrier.robot(2);
    try t.expect(s.stun(c, 3));
    try t.expect(!s.acts(c));
    try t.expect(!s.stun(c, 3));
    try t.expectEqual(1, s.stacks(c, .stun));
    for (0..stun_ticks) |_| _ = s.tick(&out);
    try t.expect(s.acts(c));
    try t.expect(s.stun(c, 3));
    try t.expectEqual(2, s.stacks(c, .stun));
    for (0..2 * stun_ticks - 1) |_| _ = s.tick(&out);
    try t.expect(s.is_stunned(c));
    _ = s.tick(&out);
    try t.expect(!s.is_stunned(c));
    try t.expect(s.stun(c, 3));
    try t.expectEqual(3, s.stacks(c, .stun));
    try t.expectEqual(3 * stun_ticks, s.stunned[@backingInt(c)]);
}
