//! one chain he drags: its joints lie, slide and swing, no link longer than it is

/// px: x, y on the view's ground, up; the first joint is the iron on him
points: [joints_most][3]f64 = @splat(@splat(0)),
before: [joints_most][3]f64 = @splat(@splat(0)),
links: u8 = 1,
/// nothing of it moves till he does
lies: bool = false,
/// the other one was too near: they were pushed off each other
pushed: bool = false,

const std = @import("std");
const trig = @import("engine:trig.zig");

// the rule is Chain in agent/workfiles/art/zombie/bodies/chain.py
const Fetter = @This();
pub const links_most = 9;
const joints_most = links_most + 1;

/// px between two joints: pulled straight, pushed together
pub const long = 3.0;
const folded = 2.0;
const falls = @Vector(3, f64){ 0, 0, 0.22 };
/// px a tick the ground takes from a joint that lies, more from the iron at the end
const rubs = 0.055;
const end_rubs = 1.4 * rubs;
/// px a tick: faster than this the ground takes more, by the square, or what he drags slides far
/// past him as he stops
const skids_from = 1.0;
const lies_under = 0.3;
const keeps = 0.985;
/// what a pull moves: the iron at the end is three joints heavy
const end_gives = 1.0 / 3.0;
const passes = 24;
const still = 0.02;

/// laid out from his `anchor` to the way `degrees` points, in a bow
pub fn lay(self: *Fetter, anchor: [3]f64, links: u8, degrees: f64) void {
    const bow = 8;
    const step_px = 2.9;
    self.links = links;
    self.lies = false;
    self.pushed = false;
    self.points[0] = anchor;
    for (1..@as(usize, links) + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(links));
        const angle = (degrees + bow * trig.cos(share * std.math.pi)) * std.math.pi / 180.0;
        const last = self.points[i - 1];
        self.points[i] = .{
            last[0] + step_px * trig.cos(angle),
            last[1] - step_px * trig.sin(angle),
            0,
        };
    }
    self.before = self.points;
}

pub fn joints(self: *const Fetter) []const [3]f64 {
    return self.points[0 .. @as(usize, self.links) + 1];
}

/// what a pull moves of joint `i`
fn gives(self: *const Fetter, i: usize) f64 {
    if (i == 0) return 0;
    return if (i == self.links) end_gives else 1;
}

pub fn step(self: *Fetter, anchor: [3]f64) void {
    if (self.lies and std.meta.eql(anchor, self.points[0])) return;
    const last: usize = self.links;
    const points = self.points[0 .. last + 1];
    const start = self.points;
    var old = start;
    const stood = std.meta.eql(start, self.before);
    for (points[1..], self.before[1 .. last + 1], 1..) |*point, then, i| {
        const now: @Vector(3, f64) = point.*;
        var way = (now - @as(@Vector(3, f64), then)) * splat(keeps);
        if (point[2] <= lies_under) {
            const speed = @sqrt(way[0] * way[0] + way[1] * way[1]);
            const rubbed: f64 = if (i == last) end_rubs else rubs;
            const skids = @max(1, speed / skids_from);
            const left = @max(0, speed - rubbed * skids * skids);
            const share = if (speed > 0) left / speed else 0;
            way *= .{ share, share, 1 };
        }
        point.* = now + way - falls;
        point[2] = @max(0, point[2]);
    }
    points[0] = anchor;
    for (0..passes) |_| {
        var moved = false;
        for (0..last) |i| moved = self.evens(i) or moved;
        // nothing pulls at another any more
        if (!moved) break;
        for (points[1..]) |*point| point[2] = @max(0, point[2]);
    }
    self.reins(&old);
    for (points[1..], old[1 .. last + 1], points[0..last]) |*point, was, held| {
        const moved = @abs(@as(@Vector(3, f64), point.*) - @as(@Vector(3, f64), was));
        const rests = @reduce(.Max, moved) < still and length(from_to(was, held)) <= long + 0.01;
        if (rests) point.* = was;
    }
    self.before = old;
    // at the same place without speed, in and out: the next tick is this one again
    self.lies = stood and std.meta.eql(start, self.points) and std.meta.eql(old, start);
}

// link i neither longer than it is nor folded shorter; whether it was
fn evens(self: *Fetter, i: usize) bool {
    const from = &self.points[i];
    const to = &self.points[i + 1];
    const way = from_to(from.*, to.*);
    const is = @max(1e-6, length(way));
    const goal = std.math.clamp(is, folded, long);
    if (goal == is) return false;
    const near = self.gives(i);
    const far = self.gives(i + 1);
    const pull = way * splat((is - goal) / is / (near + far));
    from.* = @as(@Vector(3, f64), from.*) + pull * splat(near);
    to.* = @as(@Vector(3, f64), to.*) - pull * splat(far);
    return true;
}

/// from the iron on him outward: no link longer than it is; `then`, where the joints were, goes
/// along, so it gives them no speed
fn reins(self: *Fetter, then: *[joints_most][3]f64) void {
    const last: usize = self.links;
    for (self.points[0..last], self.points[1 .. last + 1], then[1 .. last + 1]) |a, *b, *was| {
        const way = from_to(a, b.*);
        const is = length(way);
        if (is <= long) continue;
        self.lies = false;
        const goal = @as(@Vector(3, f64), a) + way * splat(long / is);
        const off = goal - @as(@Vector(3, f64), b.*);
        b.* = @as(@Vector(3, f64), b.*) + off;
        was.* = @as(@Vector(3, f64), was.*) + off;
    }
}

/// after both had their tick: they lie side by side, never in each other
pub fn part(a: *Fetter, b: *Fetter) void {
    if (a.lies and b.lies and !a.pushed) return;
    a.pushed = false;
    const lifted = 1;
    for (2..@as(usize, a.links) + 1) |i| for (2..@as(usize, b.links) + 1) |j| {
        const p = a.points[i];
        const q = b.points[j];
        if (p[2] > lifted or q[2] > lifted) continue;
        const ends = i == a.links or j == b.links;
        const apart: f64 = if (ends) 6.5 else 4.5;
        var way = [2]f64{ q[0] - p[0], q[1] - p[1] };
        var is = @sqrt(way[0] * way[0] + way[1] * way[1]);
        if (is >= apart - 0.1) continue;
        if (is < 1e-6) {
            way = .{ 0, 1 };
            is = 1;
        }
        const pushes = @min(0.5, (apart - is) * 0.5) / is / (a.gives(i) + b.gives(j));
        a.pushed = true;
        a.shoved(i, way, -pushes * a.gives(i));
        b.shoved(j, way, pushes * b.gives(j));
    };
    a.reins(&a.before);
    b.reins(&b.before);
}

fn shoved(self: *Fetter, i: usize, way: [2]f64, share: f64) void {
    self.lies = false;
    for (way, 0..) |axis, k| {
        self.points[i][k] += axis * share;
        self.before[i][k] += axis * share;
    }
}

fn from_to(a: [3]f64, b: [3]f64) @Vector(3, f64) {
    return @as(@Vector(3, f64), b) - @as(@Vector(3, f64), a);
}

fn length(way: @Vector(3, f64)) f64 {
    return @sqrt(@reduce(.Add, way * way));
}

fn splat(share: f64) @Vector(3, f64) {
    return @splat(share);
}
