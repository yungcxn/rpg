//! what a class's blade carries between moves: the hone of a whole chain

const std = @import("std");
const combat = @import("combat.zig");

const Edge = @This();

// lights of the chain landed in order so far
streak: u8 = 0,
honed: bool = false,

pub fn started(e: *Edge, w: combat.Weapon, m: combat.Move) void {
    if (m != next_light(e.*, combat.classes.get(w))) e.streak = 0;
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

// mob hp the next landed swing adds
pub fn bonus(e: Edge, w: combat.Weapon) u16 {
    return if (e.honed) combat.classes.get(w).hone else 0;
}

fn next_light(e: Edge, c: combat.Class) ?combat.Move {
    return if (e.streak < c.lights) combat.lights[e.streak] else null;
}

// every state the edge reaches per class by every event: the hone only by the class's whole
// chain landed in order and spent by the next landed swing, a hurt undoes all
test "edge walk: every reachable state per class keeps the hone rules" {
    const Event = union(enum) { start: combat.Move, land: combat.Move, hurt };
    var events: [2 * std.enums.values(combat.Move).len + 1]Event = undefined;
    var n: usize = 0;
    for (std.enums.values(combat.Move)) |m| {
        events[n] = .{ .start = m };
        events[n + 1] = .{ .land = m };
        n += 2;
    }
    events[n] = .hurt;
    for (std.enums.values(combat.Weapon)) |w| {
        const c = combat.classes.get(w);
        var seen: [32]Edge = undefined;
        seen[0] = .{};
        var len: usize = 1;
        var at: usize = 0;
        var honed = false;
        while (at < len) : (at += 1) {
            const e = seen[at];
            for (events) |ev| {
                var x = e;
                switch (ev) {
                    .start => |m| x.started(w, m),
                    .land => |m| x.landed(w, m),
                    .hurt => x.hurt(),
                }
                try check(c, e, ev, x);
                honed = honed or x.honed;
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
    }
}

fn check(c: combat.Class, e: Edge, ev: anytype, x: Edge) !void {
    if (x.streak >= c.lights) return error.StreakPastTheChain;
    const finished = switch (ev) {
        .land => |m| m == combat.lights[c.lights - 1] and e.streak + 1 == c.lights,
        else => false,
    };
    if (x.honed and !e.honed and !(finished and c.hone > 0)) return error.HonedWithoutChain;
    if (ev == .land and e.honed and x.honed and !finished) return error.HoneNotSpent;
    if (ev == .hurt and !std.meta.eql(x, Edge{})) return error.HurtKeptSomething;
}
