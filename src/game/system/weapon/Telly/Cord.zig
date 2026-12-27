//! the old screen's cable: a rope between his hand and the set, it sags, lies on the ground, lags

/// px in the world, y down the ground, and up from it
points: [count][3]f32 = @splat(.{ 0, 0, 0 }),
before: [count][3]f32 = @splat(.{ 0, 0, 0 }),
hung: bool = false,

const std = @import("std");

const Cord = @This();
pub const count = 10;
const keeps = 0.94;
const falls = 0.2;
const passes = 10;
const steps = 2;
/// px over the ground its middle lies
const lies = 0.4;
/// px an end is torn away at most before it is laid anew
const jumps_px = 60;

/// between `hand` and `plug`, `long` px of it; called every other tick
pub fn step(self: *Cord, hand: [3]f32, plug: [3]f32, long: f32) void {
    const off = @max(@abs(hand[0] - self.points[0][0]), @abs(hand[1] - self.points[0][1]));
    if (!self.hung or off > jumps_px) self.hang(hand, plug);
    const gap = @max(long, distance(hand, plug)) / (count - 1);
    for (0..steps) |_| {
        for (&self.points, &self.before) |*point, *was| {
            const own = point.*;
            for (point, was.*, 0..) |*axis, old, i| {
                axis.* += (own[i] - old) * keeps;
                if (i == 2) axis.* = @max(lies, axis.* - falls);
            }
            was.* = own;
        }
        for (0..passes) |_| self.tighten(hand, plug, gap);
        self.points[0] = hand;
        self.points[count - 1] = plug;
    }
}

fn hang(self: *Cord, hand: [3]f32, plug: [3]f32) void {
    for (&self.points, 0..) |*point, i| {
        const share = @as(f32, @floatFromInt(i)) / (count - 1);
        for (point, hand, plug) |*axis, a, b| axis.* = a + (b - a) * share;
    }
    self.before = self.points;
    self.hung = true;
}

fn tighten(self: *Cord, hand: [3]f32, plug: [3]f32, gap: f32) void {
    self.points[0] = hand;
    self.points[count - 1] = plug;
    for (self.points[0 .. count - 1], self.points[1..]) |*a, *b| {
        const far = distance(a.*, b.*);
        if (far <= gap) continue;
        const share = (far - gap) / far / 2;
        for (a, b) |*p, *q| {
            const moved = (q.* - p.*) * share;
            p.* += moved;
            q.* -= moved;
        }
    }
}

fn distance(a: [3]f32, b: [3]f32) f32 {
    var sum: f32 = 0;
    for (a, b) |p, q| sum += (p - q) * (p - q);
    return @sqrt(sum);
}

test "telly: it hangs from both ends, never under the ground, and is laid anew when torn away" {
    const t = std.testing;
    var cord: Cord = .{};
    for (0..80) |_| cord.step(.{ 100, 100, 12 }, .{ 120, 100, 8 }, 34);
    try t.expectEqual([3]f32{ 100, 100, 12 }, cord.points[0]);
    try t.expectEqual([3]f32{ 120, 100, 8 }, cord.points[count - 1]);
    var lowest: f32 = 99;
    for (cord.points) |point| lowest = @min(lowest, point[2]);
    try t.expect(lowest >= lies and lowest < 4);
    cord.step(.{ 400, 100, 12 }, .{ 420, 100, 8 }, 34);
    for (cord.points) |point| try t.expect(point[0] > 380);
}
