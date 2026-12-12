//! the kite's reel: hits turn the drum a notch, the notch sets the kite's height and sweep arc

const std = @import("std");
const types = @import("types.zig");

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

/// the wire's reach either side of the facing in a sweep, radians
pub const spread = 1.2;
/// a body this far past the wire's end still meets it
pub const wire_slack = 4;

pub const Phase = enum { rest, windup, sweep, recover };

/// the wire's angle on the ground: it trails behind the reel, swings out to one side in the
/// windup, sweeps across the facing, then trails back; `t` runs 0..1 through the phase
pub fn wire_angle(face: f32, phase: Phase, t: f32) f32 {
    const behind = face - std.math.pi;
    const from: f32, const to: f32 = switch (phase) {
        .rest => .{ behind, behind },
        .windup => .{ behind, face - spread },
        .sweep => .{ face - spread, face + spread },
        .recover => .{ face + spread, face + std.math.pi },
    };
    return from + (to - from) * std.math.clamp(t, 0, 1);
}

/// the kite's shadow on the ground and its height over it, the wire at `angle` from `from`
pub fn flight(
    r: Reel,
    from: @Vector(2, f32),
    angle: f32,
) struct { shadow: @Vector(2, f32), z: f32 } {
    const len = r.arc();
    return .{
        .shadow = .{ from[0] + @cos(angle) * len, from[1] + @sin(angle) * len },
        .z = r.height(),
    };
}

/// the wedge the wire swept from angle `a` to `b` (a <= b), out to its length plus slack
pub fn swept(r: Reel, from: @Vector(2, f32), a: f32, b: f32, at: @Vector(2, f32)) bool {
    const d = at - from;
    if (@reduce(.Add, d * d) > (r.arc() + wire_slack) * (r.arc() + wire_slack)) return false;
    const past = std.math.mod(f32, std.math.atan2(d[1], d[0]) - a, 2 * std.math.pi) catch 0;
    return past <= b - a;
}

/// the mob's wire phase and how far through it: the attack's timers drive the sweep
pub fn phase_of(r: anytype, i: usize) struct { Phase, f32 } {
    const a = r.strike(i);
    const left: f32 = @floatFromInt(r.timer[i]);
    return switch (r.state[i]) {
        .windup => .{ .windup, 1 - left / @as(f32, @floatFromInt(a.windup)) },
        .lunge => .{ .sweep, 1 - left / @as(f32, @floatFromInt(a.active)) },
        .recover => .{ .recover, 1 - left / @as(f32, @floatFromInt(a.recover)) },
        else => .{ .rest, 0 },
    };
}

pub fn face_angle(r: anytype, i: usize) f32 {
    return std.math.atan2(r.face[i][1], r.face[i][0]);
}

/// the mobs' hook: the wire, sweeping, meets `at` within the tick's wedge (a tick either side,
/// so the timer's order in the tick never lets it skip a body)
pub fn sweeps(r: anytype, i: usize, at: @Vector(2, f32)) bool {
    if (r.state[i] != .lunge or r.reels[i].hold != .free) return false;
    const face = face_angle(r, i);
    const n: f32 = @floatFromInt(r.strike(i).active);
    const left: f32 = @floatFromInt(r.timer[i]);
    const a = wire_angle(face, .sweep, (n - left - 1) / n);
    const b = wire_angle(face, .sweep, (n - left + 1) / n);
    return r.reels[i].swept(r.middle(i), a, b, at);
}

/// the mobs' hook: a hit from behind (the crank's side) winds in, from the front pays out;
/// a crack or a haul opens the reel for its hold
pub fn wind(r: anytype, i: usize, behind: bool) ?types.Hit {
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

test "only a wound reel is in reach, the kite lower and its sweep arc smaller" {
    var r: Reel = .{};
    try std.testing.expect(!r.in_reach());
    const high = .{ r.height(), r.arc() };
    while (!r.in_reach()) _ = r.hit(.crank);
    try std.testing.expect(r.height() < high[0] and r.arc() < high[1]);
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

test "a reel mob winds from behind, pays out from the front, opens on a crack" {
    const Mobs = @import("../Mobs.zig");
    var r = Mobs.init(&.{.{ 64, 64 }}, &.{.kite});
    r.face[0] = .{ 1, 0 };
    const mid = r.middle(0);
    const behind = @Vector(2, f32){ mid[0] - 10, mid[1] };
    const front = @Vector(2, f32){ mid[0] + 10, mid[1] };
    try std.testing.expectEqual(types.Hit.wound, r.hit(0, behind, 0, 0));
    try std.testing.expectEqual(start_notch - 1, r.reels[0].notch);
    try std.testing.expectEqual(types.Hit.wound, r.hit(0, front, 0, 0));
    try std.testing.expectEqual(types.Hit.cracked, r.hit(0, behind, 0, 0));
    try std.testing.expect(r.open(0));
    try std.testing.expectEqual(@as(u16, stall_ticks), r.timer[0]);
}

test "the wire trails behind at rest, sweeps the facing's wedge only, and only out to its length" {
    const r: Reel = .{};
    const at = @Vector(2, f32){ 100, 100 };
    const rest = r.flight(at, wire_angle(0, .rest, 0));
    try std.testing.expectApproxEqAbs(at[0] - r.arc(), rest.shadow[0], 0.01);
    try std.testing.expectApproxEqAbs(at[1], rest.shadow[1], 0.01);
    for (std.enums.values(Phase)[1..], 0..) |p, k| {
        const before = std.enums.values(Phase)[k];
        try std.testing.expectApproxEqAbs(wire_angle(0, before, 1), wire_angle(0, p, 0), 0.0001);
    }
    const a = wire_angle(0, .sweep, 0);
    const b = wire_angle(0, .sweep, 1);
    try std.testing.expect(r.swept(at, a, b, .{ at[0] + r.arc(), at[1] }));
    try std.testing.expect(r.swept(at, a, b, .{ at[0] + 10, at[1] - 5 }));
    try std.testing.expect(!r.swept(at, a, b, .{ at[0] + r.arc() + wire_slack + 1, at[1] }));
    try std.testing.expect(!r.swept(at, a, b, .{ at[0] - 10, at[1] }));
    try std.testing.expect(!r.swept(at, a, (a + b) / 2, .{ at[0] + 10, at[1] + 5 }));
    var wound = r;
    wound.notch = reach_notch;
    try std.testing.expect(!wound.swept(at, a, b, .{ at[0] + r.arc(), at[1] }));
}

test "a kite's sweep meets the player standing in front, not one behind the reel" {
    const Mobs = @import("../Mobs.zig");
    var r = Mobs.init(&.{.{ 64, 64 }}, &.{.kite});
    r.face[0] = .{ 1, 0 };
    r.state[0] = .lunge;
    const m = r.middle(0);
    const front = @Vector(2, f32){ m[0] + 20, m[1] };
    var met = false;
    var t: u16 = r.strike(0).active;
    while (t > 0) : (t -= 1) {
        r.timer[0] = t;
        met = met or sweeps(&r, 0, front);
        try std.testing.expect(!sweeps(&r, 0, .{ m[0] - 20, m[1] }));
    }
    try std.testing.expect(met);
}
