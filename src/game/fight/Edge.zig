//! what a class's blade carries between moves: the hone of a whole chain, a parry's lunge

const std = @import("std");
const combat = @import("combat.zig");

const Edge = @This();

// a landed parry lets the lunge reach further for this many ticks
pub const parry_window = 120;

// lights of the chain landed in order so far
streak: u8 = 0,
honed: bool = false,
// the tick the parry's longer lunge lapses
parry_until: u32 = 0,
// the running move is a lunge out of a parry
lunge_far: bool = false,

pub fn started(e: *Edge, w: combat.Weapon, m: combat.Move, now: u32) void {
    const c = combat.classes.get(w);
    if (m != next_light(e.*, c)) e.streak = 0;
    e.lunge_far = m == .lunge and c.parry_reach > 0 and now < e.parry_until;
    if (e.lunge_far) e.parry_until = 0;
}

// the swing of `m` landed its first blow: a hone spends on it, the chain counts it
pub fn landed(e: *Edge, w: combat.Weapon, m: combat.Move) void {
    const c = combat.classes.get(w);
    e.honed = false;
    if (m != next_light(e.*, c)) return;
    e.streak += 1;
    if (e.streak < c.lights) return;
    e.streak = 0;
    e.honed = c.hone > 0;
}

pub fn hurt(e: *Edge) void {
    e.* = .{};
}

pub fn parried(e: *Edge, w: combat.Weapon, now: u32) void {
    if (combat.classes.get(w).parry_reach > 0) e.parry_until = now + parry_window;
}

// mob hp the next landed swing adds
pub fn bonus(e: Edge, w: combat.Weapon) u8 {
    return if (e.honed) combat.classes.get(w).hone else 0;
}

// px past the move's reach
pub fn reach(e: Edge, w: combat.Weapon) f32 {
    return if (e.lunge_far) combat.classes.get(w).parry_reach else 0;
}

fn next_light(e: Edge, c: combat.Class) ?combat.Move {
    return if (e.streak < c.lights) combat.lights[e.streak] else null;
}

// FIXME: these three example tests (hone, no hone, the parry's lunge) prove less than the edge
// walk below, which checks the same rules over every reachable state of every class: keep
// the walk, cut the examples
test "a light chain landed whole hones the next landed swing, once; a hurt or a miss undoes" {
    const t = std.testing;
    var e: Edge = .{};
    for (combat.lights[0..3]) |m| {
        try t.expectEqual(@as(u8, 0), e.bonus(.hedgecutter));
        e.started(.hedgecutter, m, 0);
        e.landed(.hedgecutter, m);
    }
    try t.expectEqual(@as(u8, 1), e.bonus(.hedgecutter));
    e.started(.hedgecutter, .light1, 0);
    e.landed(.hedgecutter, .light1);
    try t.expectEqual(@as(u8, 0), e.bonus(.hedgecutter));
    e = .{};
    e.started(.hedgecutter, .light1, 0);
    e.landed(.hedgecutter, .light1);
    e.started(.hedgecutter, .light2, 0);
    e.started(.hedgecutter, .light3, 0);
    e.landed(.hedgecutter, .light3);
    try t.expect(!e.honed);
    e = .{ .honed = true };
    e.hurt();
    try t.expect(!e.honed);
}

test "only a class with a hone hones" {
    var e: Edge = .{};
    for (combat.lights[0..2]) |m| {
        e.started(.bridgebreaker, m, 0);
        e.landed(.bridgebreaker, m);
    }
    try std.testing.expectEqual(@as(u8, 0), e.bonus(.bridgebreaker));
}

test "a parry with Wren lets the next lunge inside the window reach further, once" {
    const t = std.testing;
    var e: Edge = .{};
    e.parried(.wren, 100);
    e.started(.wren, .light1, 110);
    try t.expectEqual(@as(f32, 0), e.reach(.wren));
    e.started(.wren, .lunge, 120);
    try t.expectEqual(combat.classes.get(.wren).parry_reach, e.reach(.wren));
    e.started(.wren, .lunge, 130);
    try t.expectEqual(@as(f32, 0), e.reach(.wren));
    e.parried(.wren, 100);
    e.started(.wren, .lunge, 100 + parry_window);
    try t.expectEqual(@as(f32, 0), e.reach(.wren));
    e.parried(.hedgecutter, 100);
    e.started(.hedgecutter, .lunge, 101);
    try t.expectEqual(@as(f32, 0), e.reach(.hedgecutter));
}

// every state the edge reaches per class by every event, at a fixed now (a lapse stands for
// the window running out): the hone only by the class's whole chain landed in order and spent
// by the next landed swing, the far lunge only right after an armed parry, a hurt undoes all
test "edge walk: every reachable state per class keeps the hone and the parry's lunge rules" {
    const now = 1000;
    const Event = union(enum) { start: combat.Move, land: combat.Move, hurt, parry, lapse };
    var events: [2 * std.enums.values(combat.Move).len + 3]Event = undefined;
    var n: usize = 0;
    for (std.enums.values(combat.Move)) |m| {
        events[n] = .{ .start = m };
        events[n + 1] = .{ .land = m };
        n += 2;
    }
    events[n] = .hurt;
    events[n + 1] = .parry;
    events[n + 2] = .lapse;
    for (std.enums.values(combat.Weapon)) |w| {
        const c = combat.classes.get(w);
        var seen: [32]Edge = undefined;
        seen[0] = .{};
        var len: usize = 1;
        var at: usize = 0;
        var honed = false;
        var far = false;
        while (at < len) : (at += 1) {
            const e = seen[at];
            for (events) |ev| {
                var x = e;
                switch (ev) {
                    .start => |m| x.started(w, m, now),
                    .land => |m| x.landed(w, m),
                    .hurt => x.hurt(),
                    .parry => x.parried(w, now),
                    .lapse => x.parry_until = 0,
                }
                try check(c, e, ev, x, now);
                honed = honed or x.honed;
                far = far or x.lunge_far;
                const k = for (seen[0..len], 0..) |s, i| {
                    if (std.meta.eql(s, x)) break i;
                } else null;
                if (k == null) {
                    seen[len] = x;
                    len += 1;
                }
            }
        }
        try std.testing.expectEqual(c.hone > 0, honed);
        try std.testing.expectEqual(c.parry_reach > 0, far);
    }
}

fn check(c: combat.Class, e: Edge, ev: anytype, x: Edge, now: u32) !void {
    if (x.streak >= c.lights) return error.StreakPastTheChain;
    const finished = switch (ev) {
        .land => |m| m == combat.lights[c.lights - 1] and e.streak + 1 == c.lights,
        else => false,
    };
    if (x.honed and !e.honed and !(finished and c.hone > 0)) return error.HonedWithoutChain;
    if (ev == .land and e.honed and x.honed and !finished) return error.HoneNotSpent;
    if (ev == .hurt and !std.meta.eql(x, Edge{})) return error.HurtKeptSomething;
    const armed = e.parry_until > now;
    const lunge = switch (ev) {
        .start => |m| m == .lunge,
        else => false,
    };
    const far = x.lunge_far and (!e.lunge_far or ev == .start);
    if (far and !(lunge and armed and c.parry_reach > 0)) return error.FarLungeUnarmed;
    if (far and x.parry_until > now) return error.ParryNotSpent;
    if (x.parry_until > now and c.parry_reach == 0) return error.ArmedWithoutReach;
}
