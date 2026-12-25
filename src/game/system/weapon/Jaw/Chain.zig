//! the torn chain at his neck: it falls and drags behind as a rope does

/// px in the world, y down, the last one up from the ground
links: [most][3]f32 = @splat(.{ 0, 0, 0 }),
before: [most][3]f32 = @splat(.{ 0, 0, 0 }),
/// how many it has, 0: it is not there
count: u8 = 0,

const std = @import("std");

const Chain = @This();
const most = 9;

/// its links and the px from one to the next by level
const lengths = [3]u8{ 8, 4, 9 };
const gaps = [3]f32{ 2.4, 2.3, 2.6 };
const keeps = 0.86;
const drags = 0.5;
const falls = 0.5;
const passes = 5;
/// px it is torn away over at most before it is laid anew
const jumps_px = 60;

pub fn all(self: *const Chain) []const [3]f32 {
    return self.links[0..self.count];
}

/// it hangs from `at`, called every other tick
pub fn step(self: *Chain, at: [3]f32, gain: usize) void {
    const far = @max(@abs(at[0] - self.links[0][0]), @abs(at[1] - self.links[0][1]));
    if (self.count != lengths[gain] or far > jumps_px) self.hang(at, gain);
    for (self.links[1..self.count], self.before[1..self.count]) |*link, *was| {
        const grip: f32 = if (link[2] <= 0) drags else 1;
        const x = link[0] + (link[0] - was[0]) * keeps * grip;
        const y = link[1] + (link[1] - was[1]) * keeps * grip;
        const up = @max(0, link[2] + (link[2] - was[2]) * keeps - falls);
        was.* = link.*;
        link.* = .{ x, y, up };
    }
    self.links[0] = at;
    for (0..passes) |_| self.tighten(gaps[gain]);
}

fn hang(self: *Chain, at: [3]f32, gain: usize) void {
    self.count = lengths[gain];
    for (self.links[0..self.count], 0..) |*link, i| {
        const down = @as(f32, @floatFromInt(i)) * gaps[gain];
        link.* = .{ at[0] - @as(f32, @floatFromInt(i)), at[1], @max(0, at[2] - down) };
    }
    self.before = self.links;
}

fn tighten(self: *Chain, gap: f32) void {
    for (self.links[0 .. self.count - 1], self.links[1..self.count], 0..) |*held, *link, i| {
        const way = @as(@Vector(3, f32), link.*) - @as(@Vector(3, f32), held.*);
        const long = @sqrt(@reduce(.Add, way * way));
        if (long == 0) continue;
        const off = (long - gap) / long;
        const share: f32 = if (i == 0) 1 else 0.5;
        const moved = way * @as(@Vector(3, f32), @splat(off * share));
        link.* = @as(@Vector(3, f32), link.*) - moved;
        if (i > 0) held.* = @as(@Vector(3, f32), held.*) + moved;
        link[2] = @max(0, link[2]);
    }
}

test "it hangs down to the ground, follows him and stays as long as it is" {
    const t = std.testing;
    var chain: Chain = .{};
    for (0..60) |i| chain.step(.{ @floatFromInt(i), 0, 14 }, 0);
    try t.expectEqual(lengths[0], chain.all().len);
    try t.expectEqual([3]f32{ 59, 0, 14 }, chain.links[0]);
    try t.expect(chain.links[7][2] < 4 and chain.links[7][0] < 59);
    for (chain.links[0..7], chain.links[1..8]) |a, b| {
        const way = @as(@Vector(3, f32), a) - @as(@Vector(3, f32), b);
        try t.expect(@sqrt(@reduce(.Add, way * way)) < 2 * gaps[0]);
    }
}
