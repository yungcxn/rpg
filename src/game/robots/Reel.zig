//! the kite's reel: hits turn the drum a notch, the notch sets the kite's height, arc and dive

const std = @import("std");

const Hit = @import("types.zig").Hit;

const Reel = @This();

pub const notches = 8;
pub const start_notch = 5;
pub const reach_notch = 2;
pub const peen_after = 3;
pub const changes_to_crack = 2;
pub const tangle_ticks = 60;
pub const stall_ticks = 40;

pub const Turn = enum(u2) { none, in, out };
pub const Side = enum { crank, far };
pub const Hold = enum(u2) { free, tangled, stalled };
pub const Outcome = enum { wound, peened, paid, cracked, hauled, stuck };

notch: u8 = start_notch,
last: Turn = .none,
streak: u8 = 0,
changes: u8 = 0,
hold: Hold = .free,
wait: u8 = 0,

pub fn hit(r: *Reel, side: Side) Outcome {
    if (r.hold != .free) return .stuck;
    const turn: Turn = if (side == .crank) .in else .out;
    if (r.last != .none and r.last != turn) {
        r.streak = 0;
        r.changes += 1;
    }
    if (r.changes == changes_to_crack) {
        r.* = .{ .notch = r.notch, .hold = .stalled, .wait = stall_ticks };
        return .cracked;
    }
    r.last = turn;
    r.streak = @min(r.streak + 1, peen_after + 1);
    if (turn == .out) {
        r.notch = @min(r.notch + 1, notches);
        return .paid;
    }
    const peened = r.streak > peen_after;
    r.notch -|= if (peened) 2 else 1;
    if (r.notch == 0) {
        r.* = .{ .notch = 0, .hold = .tangled, .wait = tangle_ticks };
        return .hauled;
    }
    return if (peened) .peened else .wound;
}

/// true on the tick the hold ends: the tangled kite pays out to the start notch and flies,
/// the stalled drum turns again
pub fn tick(r: *Reel) bool {
    if (r.hold == .free) return false;
    r.wait -= 1;
    if (r.wait > 0) return false;
    r.* = if (r.hold == .tangled) .{} else .{ .notch = r.notch };
    return true;
}

pub fn in_reach(r: Reel) bool {
    return r.notch <= reach_notch;
}

pub fn height(r: Reel) f32 {
    return per_notch(r.notch, 4, 40);
}

pub fn arc(r: Reel) f32 {
    return per_notch(r.notch, 24, 72);
}

pub fn dive(r: Reel) f32 {
    return per_notch(r.notch, 16, 64);
}

/// the robots' hook: a hit from behind (the crank's side) winds in, from the front pays out;
/// a crack or a haul opens the reel for its hold
pub fn wind(r: anytype, i: usize, behind: bool) ?Hit {
    const out = r.reels[i].hit(if (behind) .crank else .far);
    if (out == .stuck) return null;
    if (out != .cracked and out != .hauled) return .wound;
    r.state[i] = .open;
    r.timer[i] = if (out == .cracked) stall_ticks else tangle_ticks;
    r.aim[i] = .{ 0, 0 };
    r.drop_count(i);
    return if (out == .cracked) .cracked else .hauled;
}

fn per_notch(notch: u8, low: f32, high: f32) f32 {
    const t: f32 = @as(f32, @floatFromInt(notch)) / notches;
    return low + (high - low) * t;
}

comptime {
    std.debug.assert(reach_notch < start_notch and start_notch < notches);
    std.debug.assert(peen_after >= 1 and changes_to_crack >= 1);
}

const waits = 1 + tangle_ticks + stall_ticks;
const seen_len = (notches + 1) * 3 * (peen_after + 2) * changes_to_crack * waits;

fn index(r: Reel) usize {
    var i: usize = r.notch;
    i = i * 3 + @backingInt(r.last);
    i = i * (peen_after + 2) + r.streak;
    i = i * changes_to_crack + r.changes;
    const w: usize = switch (r.hold) {
        .free => 0,
        .tangled => r.wait,
        .stalled => tangle_ticks + @as(usize, r.wait),
    };
    return i * waits + w;
}

fn check_state(r: Reel) !void {
    const t = std.testing;
    try t.expect(r.notch <= notches and r.changes < changes_to_crack);
    try t.expect(r.streak <= peen_after + 1);
    try t.expectEqual(r.notch == 0, r.hold == .tangled);
    try t.expectEqual(r.hold == .free, r.wait == 0);
    try t.expect(r.wait <= @as(u8, if (r.hold == .tangled) tangle_ticks else stall_ticks));
    if (r.hold != .free) try t.expect(r.last == .none and r.streak == 0 and r.changes == 0);
}

fn check_hit(before: Reel, side: Side, after: Reel, out: Outcome) !void {
    const t = std.testing;
    if (before.hold != .free) return t.expect(out == .stuck and std.meta.eql(before, after));
    const turn: Turn = if (side == .crank) .in else .out;
    const change = before.last != .none and before.last != turn;
    try t.expectEqual(change and before.changes + 1 == changes_to_crack, out == .cracked);
    const one_way = before.last == .in and side == .crank;
    try t.expectEqual(one_way and before.streak >= peen_after and before.notch > 2, out == .peened);
    switch (out) {
        .wound => try t.expect(side == .crank and after.notch + 1 == before.notch),
        .peened => try t.expect(after.notch + 2 == before.notch),
        .paid => try t.expect(side == .far and after.notch == @min(before.notch + 1, notches)),
        .hauled => try t.expect(side == .crank and after.wait == tangle_ticks and
            before.notch <= 2),
        .cracked => try t.expect(after.notch == before.notch and after.hold == .stalled and
            after.wait == stall_ticks),
        .stuck => return error.StuckWhileFree,
    }
}

fn check_tick(before: Reel, after: Reel, released: bool) !void {
    const t = std.testing;
    if (before.hold == .free) return t.expect(!released and std.meta.eql(before, after));
    try t.expectEqual(before.wait == 1, released);
    if (!released) return t.expect(after.wait + 1 == before.wait and after.hold == before.hold);
    try t.expect(after.hold == .free);
    try t.expectEqual(if (before.hold == .tangled) start_notch else before.notch, after.notch);
}

test "every reachable reel state steps by the rules, is freed in time and can be hauled down" {
    const all = std.heap.page_allocator;
    const seen = try all.alloc(bool, seen_len);
    defer all.free(seen);
    @memset(seen, false);
    const stack = try all.alloc(Reel, seen_len);
    defer all.free(stack);
    var depth: usize = 1;
    stack[0] = .{};
    seen[index(.{})] = true;
    var states: usize = 0;
    while (depth > 0) {
        depth -= 1;
        const r = stack[depth];
        states += 1;
        try check_state(r);
        var down = r;
        var k: usize = 0;
        while (down.hold != .tangled) : (k += 1) {
            if (down.hold == .stalled) _ = down.tick() else _ = down.hit(.crank);
            try std.testing.expect(k < stall_ticks + notches + changes_to_crack);
        }
        var next: [3]Reel = .{ r, r, r };
        const outs = .{ next[0].hit(.crank), next[1].hit(.far), next[2].tick() };
        try check_hit(r, .crank, next[0], outs[0]);
        try check_hit(r, .far, next[1], outs[1]);
        try check_tick(r, next[2], outs[2]);
        for (next) |n| {
            if (seen[index(n)]) continue;
            seen[index(n)] = true;
            stack[depth] = n;
            depth += 1;
        }
    }
    try std.testing.expect(states > tangle_ticks + stall_ticks * notches);
}

test "only a wound reel is in reach, the kite lower and its arc and dive smaller" {
    var r: Reel = .{};
    try std.testing.expect(!r.in_reach());
    const high = .{ r.height(), r.arc(), r.dive() };
    while (!r.in_reach()) _ = r.hit(.crank);
    try std.testing.expect(r.height() < high[0] and r.arc() < high[1] and r.dive() < high[2]);
    while (r.hold != .tangled) _ = r.hit(.crank);
    try std.testing.expectEqual(Outcome.stuck, r.hit(.far));
    for (0..tangle_ticks - 1) |_| try std.testing.expect(!r.tick());
    try std.testing.expect(r.tick());
    try std.testing.expectEqual(Reel{}, r);
}

test "two turns of direction crack and stall the drum, one way peens it after three hits" {
    var r: Reel = .{};
    try std.testing.expectEqual(Outcome.paid, r.hit(.far));
    try std.testing.expectEqual(Outcome.wound, r.hit(.crank));
    try std.testing.expectEqual(Outcome.cracked, r.hit(.far));
    try std.testing.expectEqual(Hold.stalled, r.hold);
    try std.testing.expectEqual(Outcome.stuck, r.hit(.crank));
    for (0..stall_ticks) |_| _ = r.tick();
    try std.testing.expectEqual(Reel{ .notch = start_notch }, r);
    var p: Reel = .{ .notch = notches };
    for (0..peen_after) |_| try std.testing.expectEqual(Outcome.wound, p.hit(.crank));
    try std.testing.expectEqual(Outcome.peened, p.hit(.crank));
    try std.testing.expectEqual(notches - peen_after - 2, p.notch);
}

test "a reel robot winds from behind, pays out from the front, opens on a crack" {
    const robots = @import("../robots.zig");
    var r = robots.Robots.init(&.{.{ 64, 64 }}, &.{.kite});
    r.face[0] = .{ 1, 0 };
    const mid = r.middle(0);
    const behind = [2]f32{ mid[0] - 10, mid[1] };
    const front = [2]f32{ mid[0] + 10, mid[1] };
    try std.testing.expectEqual(Hit.wound, r.hit(0, behind, 0, 0));
    try std.testing.expectEqual(start_notch - 1, r.reels[0].notch);
    try std.testing.expectEqual(Hit.wound, r.hit(0, front, 0, 0));
    try std.testing.expectEqual(Hit.cracked, r.hit(0, behind, 0, 0));
    try std.testing.expect(r.open(0));
    try std.testing.expectEqual(@as(u16, stall_ticks), r.timer[0]);
}
