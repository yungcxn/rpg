//! statuses: buffs and debuffs on the player and the machines, stacks each on its own timer

// a hit adds a stack, each stack runs its own clock and drops alone, so an effect fades step by
// step (kb/design.txt statuses); one table for every carrier, sized so it never runs full
const std = @import("std");
const robots = @import("../machines/robots.zig");
const robots_max = robots.max;

const Status = @This();

pub const Kind = enum(u2) {
    // the moon sword's mist: 25% of move and attack speed a stack
    slow,
    // Slowheal: a half heart as each stack runs out
    mend,
    // Ragebait's scent: the herd goes for the bait
    baited,
};

/// a mob's standing against a status, from what it is
pub const Affinity = enum { immune, normal, weak };

pub const Rule = struct { max: u3, ticks: u16 };
pub const rules = std.EnumArray(Kind, Rule).init(.{
    .slow = .{ .max = 2, .ticks = 3 * 60 },
    .mend = .{ .max = 6, .ticks = 60 },
    // set again every tick the scent reaches it: the pull ends with the scent
    .baited = .{ .max = 1, .ticks = 1 },
});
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
// the ticks a slowed carrier still owes: it acts when a whole one has gathered
owed: [robots_max + 1]f32 = @splat(0),

/// a machine kind's standing against a status: from what it is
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
        .mend => .immune,
        .baited => .normal,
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
    const owed = &s.owed[@backingInt(c)];
    owed.* += s.pace(c);
    if (owed.* < 1) return false;
    owed.* -= 1;
    return true;
}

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
}

/// one tick: every stack's clock runs, the ones at their end drop; `out` gets each entry's drops
pub fn tick(s: *Status, out: *[capacity]Drop) []Drop {
    var n: usize = 0;
    for (&s.entries) |*e| {
        if (e.stacks == 0) continue;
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
