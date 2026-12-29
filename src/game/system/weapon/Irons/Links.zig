//! one chain of the irons: its links lie, drag and fly, none longer than it is, none in his legs

/// px: x, y on the ground as it is, not as it is seen (land_of), up
points: [links_most + 1][3]f64 = @splat(@splat(0)),
before: [links_most + 1][3]f64 = @splat(@splat(0)),
links: u8 = 1,
/// px a link is long
long: f64 = 1,

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");

// the rule is Rope in agent/workfiles/art/zombie/irons.py
const Links = @This();
const links_most = 11;
pub const falls = 0.22;
/// a px down the view is so much less of the ground
pub const slant = 0.58;

const keeps = 0.97;
const passes = 12;
const lies_under = 0.3;
const rubs = 0.1;
const fastest = 9;
/// two links next to each other fold up to this share of one
const folds = 0.62;
const gives = 1.01;
const settles = 20;
/// px an end may be off before what hangs there is pulled along
const spare = 0.15;

pub fn land_of(seen: [3]f64) [3]f64 {
    return .{ seen[0], seen[1] / slant, seen[2] };
}

/// laid in a bow on the ground between its ends, px as seen
pub fn lay(self: *Links, long: f64, total: f64, start: [3]f64, end: [3]f64) void {
    self.links = @intCast(number.count_of(total / long));
    self.long = long;
    const count: f64 = @floatFromInt(self.links);
    const ends = @as(usize, self.links) + 1;
    for (self.points[0..ends], self.before[0..ends], 0..) |*point, *old, i| {
        const share = @as(f64, @floatFromInt(i)) / count;
        const bow = 9 * trig.sin(share * std.math.pi);
        point.* = .{
            number.mix(start[0], end[0], share),
            number.mix(start[1], end[1], share) / slant + bow,
            0,
        };
        old.* = point.*;
    }
}

/// a tick between its two ends; `feet` his, px as seen
pub fn step(self: *Links, start: [3]f64, end: [3]f64, feet: [2]f64) void {
    const last: usize = self.links;
    for (self.points[1..last], self.before[1..last]) |*point, *old| {
        const was = point.*;
        var way: [3]f64 = undefined;
        for (&way, was, old.*) |*axis, now, then| axis.* = (now - then) * keeps;
        if (point[2] <= lies_under) {
            const slides = trig.hypot(way[0], way[1]);
            const share = if (slides > 0) @max(0, slides - rubs) / slides else 0;
            way[0] *= share;
            way[1] *= share;
        }
        const speed = length_of(way);
        const share = if (speed > fastest) fastest / speed else 1;
        point.* = .{
            point[0] + way[0] * share,
            point[1] + way[1] * share,
            @max(0, point[2] + way[2] * share - falls),
        };
        old.* = was;
    }
    self.points[0] = land_of(start);
    self.points[last] = land_of(end);
    for (0..passes) |_| {
        for (0..last) |i| self.evens(i);
        for (self.points[1..last]) |*point| {
            point[2] = @max(0, point[2]);
            round_legs(point, feet);
        }
    }
    _ = self.fit(start, end);
}

// link i neither longer than it is nor folded shorter
fn evens(self: *Links, i: usize) void {
    const last: usize = self.links;
    const from = &self.points[i];
    const to = &self.points[i + 1];
    const way = between(from.*, to.*);
    const is = @max(1e-6, length_of(way));
    const least = self.long * folds;
    const goal = std.math.clamp(is, least, self.long);
    if (goal == is) return;
    const moves_from: f64 = if (i > 0) 1 else 0;
    const moves_to: f64 = if (i + 1 < last) 1 else 0;
    const share = (is - goal) / is / @max(1, moves_from + moves_to);
    for (from, to, way) |*a, *b, axis| {
        a.* += axis * share * moves_from;
        b.* -= axis * share * moves_to;
    }
}

// a link on the ground lies round his legs, never in them
fn round_legs(point: *[3]f64, feet: [2]f64) void {
    if (point[2] > 6) return;
    const wide = 5.0;
    const deep = 3.4;
    const across = point[0] - feet[0];
    const down = point[1] * slant - feet[1];
    const inside = across * across / (wide * wide) + down * down / (deep * deep);
    if (inside >= 1) return;
    if (inside < 0.02) {
        point[1] = (feet[1] + deep) / slant;
        return;
    }
    const out = 1 / @sqrt(inside);
    point[0] = feet[0] + across * out;
    point[1] = (feet[1] + down * out) / slant;
}

/// both ends held, no link too long: px that are missing at the far end, null: none
pub fn fit(self: *Links, start: [3]f64, end: [3]f64) ?[3]f64 {
    const last: usize = self.links;
    const goal = land_of(end);
    self.points[0] = land_of(start);
    self.points[last] = goal;
    var off: [3]f64 = .{ 0, 0, 0 };
    for (0..settles) |_| {
        var moved = false;
        var i = last;
        while (i > 1) : (i -= 1) {
            if (self.reins(self.points[i], &self.points[i - 1])) moved = true;
        }
        for (0..last) |k| {
            if (self.reins(self.points[k], &self.points[k + 1])) moved = true;
        }
        off = between(goal, self.points[last]);
        self.points[last] = goal;
        if (!moved) break;
    }
    const count: f64 = @floatFromInt(last);
    // what is left, under a px, all links share
    for (self.points[1..last], 1..) |*point, i| {
        const share = @as(f64, @floatFromInt(i)) / count;
        for (point, off) |*axis, own| axis.* -= own * share;
    }
    return if (length_of(off) > spare) off else null;
}

// the next end of a link comes along once it is as long as it is
fn reins(self: *const Links, from: [3]f64, to: *[3]f64) bool {
    const most = self.long * gives;
    const way = between(from, to.*);
    const square = way[0] * way[0] + way[1] * way[1] + way[2] * way[2];
    if (square <= most * most) return false;
    const share = most / @sqrt(square);
    for (to, from, way) |*axis, root, own| axis.* = root + own * share;
    return true;
}

fn between(from: [3]f64, to: [3]f64) [3]f64 {
    return .{ to[0] - from[0], to[1] - from[1], to[2] - from[2] };
}

pub fn length_of(way: [3]f64) f64 {
    return @sqrt(way[0] * way[0] + way[1] * way[1] + way[2] * way[2]);
}

test "irons: a chain laid between two hands sags to the ground, no link longer than it is" {
    const t = std.testing;
    var links: Links = .{};
    const start = [3]f64{ 100, 60, 6 };
    const end = [3]f64{ 75, 60, 6 };
    links.lay(3.3, 37, start, end);
    for (0..100) |_| links.step(start, end, .{ 98, 59 });
    try t.expectEqual(11, links.links);
    var lowest: f64 = 99;
    for (links.points[0..links.links], links.points[1 .. @as(usize, links.links) + 1]) |a, b| {
        try t.expect(length_of(between(a, b)) < 3.3 * gives + spare);
        lowest = @min(lowest, b[2]);
    }
    try t.expect(lowest < 1);
}
