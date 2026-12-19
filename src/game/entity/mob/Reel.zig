//! the kite's reel: hits turn the drum a notch, the notch sets the kite's height and sweep arc

const std = @import("std");
const mob = @import("../mob.zig");
const Mobs = @import("../Mobs.zig");
const kind = @import("kind.zig");
const engine_fixed = @import("engine:fixed.zig");

const Reel = @This();

pub const notches = 8;
const start_notch = 5;
const reach_notch = 2;
const peen_after = 3;
const changes_to_crack = 2;
const tangle_ticks = 60;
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

pub fn hit(self: *Reel, side: Side) Outcome {
    if (self.hold != .free) return .stuck;
    const turn: Turn = if (side == .crank) .in else .out;
    if (self.last != .none and self.last != turn) {
        self.streak = 0;
        self.changes += 1;
    }
    if (self.changes == changes_to_crack) {
        self.* = .{ .notch = self.notch, .hold = .stalled, .wait = stall_ticks };
        return .cracked;
    }
    self.last = turn;
    self.streak = @min(self.streak + 1, peen_after + 1);
    if (turn == .out) {
        self.notch = @min(self.notch + 1, notches);
        return .paid;
    }
    const peened = self.streak > peen_after;
    self.notch -|= if (peened) 2 else 1;
    if (self.notch == 0) {
        self.* = .{ .notch = 0, .hold = .tangled, .wait = tangle_ticks };
        return .hauled;
    }
    return if (peened) .peened else .wound;
}

/// true on the tick the hold ends: the tangled kite pays out to the start notch and flies,
/// the stalled drum turns again
pub fn tick(self: *Reel) bool {
    if (self.hold == .free) return false;
    self.wait -= 1;
    if (self.wait > 0) return false;
    self.* = if (self.hold == .tangled) .{} else .{ .notch = self.notch };
    return true;
}

pub fn in_reach(self: Reel) bool {
    return self.notch <= reach_notch;
}

pub fn height(self: Reel) f32 {
    return per_notch(self.notch, 4, 40);
}

/// the wire's length in whole px
pub fn arc(self: Reel) i32 {
    return arc_low + arc_per_notch * self.notch;
}

const arc_low = 24;
const arc_per_notch = 6;

/// the wire's reach either side of the facing in a sweep, radians
pub const spread = 1.2;
/// a body this far past the wire's end still meets it
const wire_slack = 4;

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
    self: Reel,
    from: @Vector(2, f32),
    angle: f32,
) struct { shadow: @Vector(2, f32), z: f32 } {
    const len: f32 = @floatFromInt(self.arc());
    return .{
        .shadow = .{ from[0] + @cos(angle) * len, from[1] + @sin(angle) * len },
        .z = self.height(),
    };
}

/// the wedge the wire swept from way `start` round to way `end` (under half a turn), out to
/// its length plus slack
pub fn swept(
    self: Reel,
    from: @Vector(2, i32),
    start: @Vector(2, i32),
    end: @Vector(2, i32),
    at: @Vector(2, i32),
) bool {
    const offset = at - from;
    const reach = (self.arc() + wire_slack) * engine_fixed.one;
    if (!engine_fixed.within(offset, .{ 0, 0 }, reach)) return false;
    return engine_fixed.cross(start, offset) >= 0 and engine_fixed.cross(offset, end) >= 0;
}

/// the mob's wire phase and how far through it: the attack's timers drive the sweep
pub fn phase_of(mobs: *const Mobs, i: usize) struct { Phase, f32 } {
    const attack = mobs.strike(i);
    const left: f32 = @floatFromInt(mobs.timer[i]);
    return switch (mobs.state[i]) {
        .windup => .{ .windup, 1 - left / @as(f32, @floatFromInt(attack.windup)) },
        .lunge => .{ .sweep, 1 - left / @as(f32, @floatFromInt(attack.active)) },
        .recover => .{ .recover, 1 - left / @as(f32, @floatFromInt(attack.recover)) },
        else => .{ .rest, 0 },
    };
}

pub fn face_angle(mobs: *const Mobs, i: usize) f32 {
    const face: @Vector(2, f32) = @floatFromInt(mobs.face[i]);
    return std.math.atan2(face[1], face[0]);
}

/// the mobs' hook: the wire, sweeping, meets `at` within the tick's wedge (a tick either side,
/// so the timer's order in the tick never lets it skip a body)
pub fn sweeps(mobs: *const Mobs, i: usize, at: @Vector(2, i32)) bool {
    if (mobs.state[i] != .lunge or mobs.reels[i].hold != .free) return false;
    const done = @as(i32, sweep_ticks) - mobs.timer[i];
    const start = sweep_turns[@intCast(std.math.clamp(done - 1, 0, sweep_ticks))];
    const end = sweep_turns[@intCast(std.math.clamp(done + 1, 0, sweep_ticks))];
    const face = mobs.face[i];
    const start_way = engine_fixed.rotate(face, start);
    return mobs.reels[i].swept(mobs.middle(i), start_way, engine_fixed.rotate(face, end), at);
}

// the reel mobs' sweep: its ticks, and the wire's turn off the facing after k of them
const sweep_ticks = kind.table.get(.kite).attacks[0].active;
const sweep_turns = blk: {
    var out: [sweep_ticks + 1]@Vector(2, i32) = undefined;
    for (&out, 0..) |*turn, k| {
        const share = @as(f32, @floatFromInt(k)) / sweep_ticks;
        turn.* = engine_fixed.turn_of(-spread + 2 * spread * share);
    }
    break :blk out;
};

comptime {
    // a tick's wedge (a tick either side) stays under half a turn, and every reel mob sweeps alike
    std.debug.assert(2 * 2 * spread / @as(f32, sweep_ticks) < std.math.pi);
    for (std.enums.values(mob.Kind)) |tag| {
        const row = kind.table.get(tag);
        const alike = row.attacks.len == 1 and row.attacks[0].active == sweep_ticks;
        if (row.winding and !alike) @compileError("a reel mob sweeping unlike the kite");
    }
}

/// the mobs' hook: a hit from behind (the crank's side) winds in, from the front pays out;
/// a crack or a haul opens the reel for its hold
pub fn wind(mobs: *Mobs, i: usize, behind: bool) ?mob.Hit {
    const outcome = mobs.reels[i].hit(if (behind) .crank else .far);
    if (outcome == .stuck) return null;
    if (outcome != .cracked and outcome != .hauled) return .wound;
    mobs.state[i] = .open;
    mobs.timer[i] = if (outcome == .cracked) stall_ticks else tangle_ticks;
    mobs.aim[i] = .{ 0, 0 };
    mobs.drop_count(i);
    return if (outcome == .cracked) .cracked else .hauled;
}

fn per_notch(notch: u8, low: f32, high: f32) f32 {
    const share: f32 = @as(f32, @floatFromInt(notch)) / notches;
    return low + (high - low) * share;
}

comptime {
    std.debug.assert(reach_notch < start_notch and start_notch < notches);
    std.debug.assert(peen_after >= 1 and changes_to_crack >= 1);
}

const waits = 1 + tangle_ticks + stall_ticks;
const seen_len = (notches + 1) * 3 * (peen_after + 2) * changes_to_crack * waits;

fn index(self: Reel) usize {
    var i: usize = self.notch;
    i = i * 3 + @backingInt(self.last);
    i = i * (peen_after + 2) + self.streak;
    i = i * changes_to_crack + self.changes;
    const wait_part: usize = switch (self.hold) {
        .free => 0,
        .tangled => self.wait,
        .stalled => tangle_ticks + @as(usize, self.wait),
    };
    return i * waits + wait_part;
}

fn check_state(state: Reel) !void {
    const t = std.testing;
    try t.expect(state.notch <= notches and state.changes < changes_to_crack);
    try t.expect(state.streak <= peen_after + 1);
    try t.expectEqual(state.notch == 0, state.hold == .tangled);
    try t.expectEqual(state.hold == .free, state.wait == 0);
    try t.expect(state.wait <= @as(u8, if (state.hold == .tangled) tangle_ticks else stall_ticks));
    if (state.hold != .free) {
        try t.expect(state.last == .none and state.streak == 0);
        try t.expectEqual(0, state.changes);
    }
}

fn check_hit(before: Reel, side: Side, after: Reel, out: Outcome) !void {
    const t = std.testing;
    if (before.hold != .free) return t.expect(out == .stuck and std.meta.eql(before, after));
    const turn: Turn = if (side == .crank) .in else .out;
    const change = before.last != .none and before.last != turn;
    try t.expectEqual(change and before.changes + 1 == changes_to_crack, out == .cracked);
    const one_way = before.last == .in and side == .crank;
    const peens = one_way and before.streak >= peen_after and before.notch > 2;
    try t.expectEqual(peens, out == .peened);
    switch (out) {
        .wound => try t.expect(side == .crank and after.notch + 1 == before.notch),
        .peened => try t.expect(after.notch + 2 == before.notch),
        .paid => try t.expect(side == .far and after.notch == @min(before.notch + 1, notches)),
        .hauled => {
            try t.expect(side == .crank and before.notch <= 2);
            try t.expectEqual(tangle_ticks, after.wait);
        },
        .cracked => {
            try t.expect(after.notch == before.notch and after.hold == .stalled);
            try t.expectEqual(stall_ticks, after.wait);
        },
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
        const state = stack[depth];
        states += 1;
        try check_state(state);
        var down = state;
        var steps: usize = 0;
        while (down.hold != .tangled) : (steps += 1) {
            if (down.hold == .stalled) _ = down.tick() else _ = down.hit(.crank);
            try std.testing.expect(steps < stall_ticks + notches + changes_to_crack);
        }
        var next: [3]Reel = .{ state, state, state };
        const outs = .{ next[0].hit(.crank), next[1].hit(.far), next[2].tick() };
        try check_hit(state, .crank, next[0], outs[0]);
        try check_hit(state, .far, next[1], outs[1]);
        try check_tick(state, next[2], outs[2]);
        for (next) |after| {
            if (seen[index(after)]) continue;
            seen[index(after)] = true;
            stack[depth] = after;
            depth += 1;
        }
    }
    try std.testing.expect(states > tangle_ticks + stall_ticks * notches);
}

test "only a wound reel is in reach, the kite lower and its sweep arc smaller" {
    var reel: Reel = .{};
    try std.testing.expect(!reel.in_reach());
    const high = .{ reel.height(), reel.arc() };
    while (!reel.in_reach()) _ = reel.hit(.crank);
    try std.testing.expect(reel.height() < high[0] and reel.arc() < high[1]);
    while (reel.hold != .tangled) _ = reel.hit(.crank);
    try std.testing.expectEqual(Outcome.stuck, reel.hit(.far));
    for (0..tangle_ticks - 1) |_| try std.testing.expect(!reel.tick());
    try std.testing.expect(reel.tick());
    try std.testing.expectEqual(Reel{}, reel);
}

test "two turns of direction crack and stall the drum, one way peens it after three hits" {
    var reel: Reel = .{};
    try std.testing.expectEqual(Outcome.paid, reel.hit(.far));
    try std.testing.expectEqual(Outcome.wound, reel.hit(.crank));
    try std.testing.expectEqual(Outcome.cracked, reel.hit(.far));
    try std.testing.expectEqual(Hold.stalled, reel.hold);
    try std.testing.expectEqual(Outcome.stuck, reel.hit(.crank));
    for (0..stall_ticks) |_| _ = reel.tick();
    try std.testing.expectEqual(Reel{ .notch = start_notch }, reel);
    var full: Reel = .{ .notch = notches };
    for (0..peen_after) |_| try std.testing.expectEqual(Outcome.wound, full.hit(.crank));
    try std.testing.expectEqual(Outcome.peened, full.hit(.crank));
    try std.testing.expectEqual(notches - peen_after - 2, full.notch);
}

test "a reel mob winds from behind, pays out from the front, opens on a crack" {
    var mobs = Mobs.init(&.{.{ 64, 64 }}, &.{.kite});
    mobs.face[0] = .{ engine_fixed.one, 0 };
    const mid = mobs.middle(0);
    const behind = mid - @Vector(2, i32){ engine_fixed.sub(10), 0 };
    const front = mid + @Vector(2, i32){ engine_fixed.sub(10), 0 };
    try std.testing.expectEqual(mob.Hit.wound, mobs.hit(0, behind, 0, 0));
    try std.testing.expectEqual(start_notch - 1, mobs.reels[0].notch);
    try std.testing.expectEqual(mob.Hit.wound, mobs.hit(0, front, 0, 0));
    try std.testing.expectEqual(mob.Hit.cracked, mobs.hit(0, behind, 0, 0));
    try std.testing.expect(mobs.open(0));
    try std.testing.expectEqual(@as(u16, stall_ticks), mobs.timer[0]);
}

test "the wire trails behind at rest, sweeps the facing's wedge only, and only out to its length" {
    const reel: Reel = .{};
    const at = @Vector(2, f32){ 100, 100 };
    const arc_px: f32 = @floatFromInt(reel.arc());
    const rest = reel.flight(at, wire_angle(0, .rest, 0));
    try std.testing.expectApproxEqAbs(at[0] - arc_px, rest.shadow[0], 0.01);
    try std.testing.expectApproxEqAbs(at[1], rest.shadow[1], 0.01);
    for (std.enums.values(Phase)[1..], 0..) |p, k| {
        const before = std.enums.values(Phase)[k];
        try std.testing.expectApproxEqAbs(wire_angle(0, before, 1), wire_angle(0, p, 0), 0.0001);
    }
    const face = @Vector(2, i32){ engine_fixed.one, 0 };
    const start = engine_fixed.rotate(face, sweep_turns[0]);
    const end = engine_fixed.rotate(face, sweep_turns[sweep_ticks]);
    const from = engine_fixed.from_px(.{ 100, 100 });
    const tip = from + engine_fixed.from_px(.{ reel.arc(), 0 });
    const inside = from + engine_fixed.from_px(.{ 10, -5 });
    const past_slack = from + engine_fixed.from_px(.{ reel.arc() + wire_slack + 1, 0 });
    const behind = from + engine_fixed.from_px(.{ -10, 0 });
    const late = from + engine_fixed.from_px(.{ 10, 5 });
    try std.testing.expect(reel.swept(from, start, end, tip));
    try std.testing.expect(reel.swept(from, start, end, inside));
    try std.testing.expect(!reel.swept(from, start, end, past_slack));
    try std.testing.expect(!reel.swept(from, start, end, behind));
    try std.testing.expect(!reel.swept(from, start, face, late));
    var wound = reel;
    wound.notch = reach_notch;
    try std.testing.expect(!wound.swept(from, start, end, tip));
}

test "a kite's sweep meets the player standing in front, not one behind the reel" {
    var mobs = Mobs.init(&.{.{ 64, 64 }}, &.{.kite});
    mobs.face[0] = .{ engine_fixed.one, 0 };
    mobs.state[0] = .lunge;
    const front = mobs.middle(0) + engine_fixed.from_px(.{ 20, 0 });
    const behind = mobs.middle(0) - engine_fixed.from_px(.{ 20, 0 });
    var met = false;
    var ticks: u16 = mobs.strike(0).active;
    while (ticks > 0) : (ticks -= 1) {
        mobs.timer[0] = ticks;
        met = met or sweeps(&mobs, 0, front);
        try std.testing.expect(!sweeps(&mobs, 0, behind));
    }
    try std.testing.expect(met);
}
