//! what a class's blade carries between moves: the hone of a whole chain

const std = @import("std");
const combat = @import("combat.zig");
const class = @import("class.zig");

const Edge = @This();

// lights of the chain landed in order so far
streak: u8 = 0,
honed: bool = false,

pub fn started(self: *Edge, weapon: combat.Weapon, move: combat.Move) void {
    if (move != next_light(self.*, class.by_weapon.getPtrConst(weapon))) self.streak = 0;
}

// `move` landed its first blow: a hone spends on it, the chain counts it
pub fn landed(self: *Edge, weapon: combat.Weapon, move: combat.Move) void {
    const about = class.by_weapon.getPtrConst(weapon);
    self.honed = false;
    if (move != next_light(self.*, about)) return;
    self.streak += 1;
    if (self.streak < about.lights) return;
    self.streak = 0;
    self.honed = about.hone > 0;
}

pub fn hurt(self: *Edge) void {
    self.* = .{};
}

// mob hp the next landed swing adds
pub fn bonus(self: Edge, weapon: combat.Weapon) u16 {
    return if (self.honed) class.by_weapon.getPtrConst(weapon).hone else 0;
}

fn next_light(self: Edge, about: *const combat.Class) ?combat.Move {
    return if (self.streak < about.lights) combat.lights[self.streak] else null;
}

// every state the edge reaches per class by every event: the hone only by the class's whole
// chain landed in order and spent by the next landed swing, a hurt undoes all
test "edge walk: every reachable state per class keeps the hone rules" {
    const Event = union(enum) { start: combat.Move, land: combat.Move, hurt };
    var events: [2 * std.enums.values(combat.Move).len + 1]Event = undefined;
    var count: usize = 0;
    for (std.enums.values(combat.Move)) |m| {
        events[count] = .{ .start = m };
        events[count + 1] = .{ .land = m };
        count += 2;
    }
    events[count] = .hurt;
    for (std.enums.values(combat.Weapon)) |weapon| {
        const about = class.by_weapon.getPtrConst(weapon);
        var seen: [32]Edge = undefined;
        seen[0] = .{};
        var len: usize = 1;
        var at: usize = 0;
        var honed = false;
        while (at < len) : (at += 1) {
            const edge = seen[at];
            for (events) |event| {
                var after = edge;
                switch (event) {
                    .start => |m| after.started(weapon, m),
                    .land => |m| after.landed(weapon, m),
                    .hurt => after.hurt(),
                }
                try check(about, edge, event, after);
                honed = honed or after.honed;
                const known = for (seen[0..len], 0..) |s, i| {
                    if (std.meta.eql(s, after)) break i;
                } else null;
                if (known == null) {
                    seen[len] = after;
                    len += 1;
                }
            }
        }
        try std.testing.expectEqual(about.hone > 0, honed);
    }
}

fn check(about: *const combat.Class, before: Edge, event: anytype, after: Edge) !void {
    if (after.streak >= about.lights) return error.StreakPastTheChain;
    const finished = switch (event) {
        .land => |m| m == combat.lights[about.lights - 1] and before.streak + 1 == about.lights,
        .start, .hurt => false,
    };
    const newly_honed = after.honed and !before.honed;
    if (newly_honed and !(finished and about.hone > 0)) return error.HonedWithoutChain;
    const kept_hone = before.honed and after.honed;
    if (event == .land and kept_hone and !finished) return error.HoneNotSpent;
    if (event == .hurt and !std.meta.eql(after, Edge{})) return error.HurtKeptSomething;
}
