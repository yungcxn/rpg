//! where a blow of the gun reaches on the field, px from the spot it goes out from

const std = @import("std");
const Mobs = @import("../../../entity/Mobs.zig");

const Zone = @This();

/// its middle, off the spot
at: [2]f32 = .{ 0, 0 },
shape: Shape,

const Shape = union(enum) {
    /// a strip along `way` (`one` long), so far to each side of it
    lane: struct { way: [2]f32, from: f32, to: f32, side: f32 },
    /// a ring's ground, flat on the field
    round: struct { wide: f32, deep: f32 },
};

pub fn lane(way: [2]f32, from: f32, to: f32, side: f32) Zone {
    return .{ .shape = .{ .lane = .{ .way = way, .from = from, .to = to, .side = side } } };
}

pub fn round(at: [2]f32, wide: f32, deep: f32) Zone {
    return .{ .at = at, .shape = .{ .round = .{ .wide = wide, .deep = deep } } };
}

/// what a body is wider than a man, to each side
pub fn stout(mobs: *const Mobs, i: usize) f32 {
    const man = 16;
    return @floatFromInt(@divTrunc(@max(0, mobs.body_of(i)[2] - man), 2));
}

/// px ahead along `way` and across it
pub fn along(way: [2]f32, off: [2]f32) [2]f32 {
    return .{ off[0] * way[0] + off[1] * way[1], off[1] * way[0] - off[0] * way[1] };
}

/// whether feet `off` the spot lie in it, their body `wider` than a man's
pub fn meets(zone: Zone, off: [2]f32, wider: f32) bool {
    const dx = off[0] - zone.at[0];
    const dy = off[1] - zone.at[1];
    switch (zone.shape) {
        .lane => |strip| {
            const place = along(strip.way, .{ dx, dy });
            if (place[0] < strip.from - wider or place[0] > strip.to + wider) return false;
            return @abs(place[1]) <= strip.side + wider;
        },
        .round => |ring| {
            const wide = ring.wide + wider;
            const deep = ring.deep + wider / 2;
            const x = dx * deep;
            const y = dy * wide;
            return x * x + y * y <= wide * wide * deep * deep;
        },
    }
}

/// the whole px round it, for what has no feet
pub fn box(zone: Zone, spot: [2]f32) [4]i32 {
    const x = spot[0] + zone.at[0];
    const y = spot[1] + zone.at[1];
    switch (zone.shape) {
        .lane => |strip| {
            const a = [2]f32{ strip.way[0] * strip.from, strip.way[1] * strip.from };
            const b = [2]f32{ strip.way[0] * strip.to, strip.way[1] * strip.to };
            const side = [2]f32{ @abs(strip.way[1]) * strip.side, @abs(strip.way[0]) * strip.side };
            return spanned(
                .{ x + @min(a[0], b[0]) - side[0], y + @min(a[1], b[1]) - side[1] },
                .{ x + @max(a[0], b[0]) + side[0], y + @max(a[1], b[1]) + side[1] },
            );
        },
        .round => |ring| return spanned(
            .{ x - ring.wide, y - ring.deep },
            .{ x + ring.wide, y + ring.deep },
        ),
    }
}

fn spanned(low: [2]f32, high: [2]f32) [4]i32 {
    return .{
        @intFromFloat(low[0]),
        @intFromFloat(low[1]),
        @intFromFloat(high[0] - low[0]),
        @intFromFloat(high[1] - low[1]),
    };
}

test "zone: a lane lies along its way, a ring flat, a broad body is met sooner" {
    const t = std.testing;
    const slant = lane(.{ 0.71, 0.71 }, 0, 40, 10);
    try t.expect(slant.meets(.{ 24, 24 }, 0));
    try t.expect(!slant.meets(.{ 24, -24 }, 0));
    try t.expect(!slant.meets(.{ 34, 34 }, 0) and slant.meets(.{ 34, 34 }, 10));
    const ring = round(.{ 0, 14 }, 30, 14);
    try t.expect(ring.meets(.{ 28, 14 }, 0) and !ring.meets(.{ 0, 30 }, 0));
    try t.expectEqual([4]i32{ 70, 100, 60, 28 }, ring.box(.{ 100, 100 }));
    const up = lane(.{ 0, -1 }, 0, 40, 10);
    try t.expectEqual([4]i32{ 90, 60, 20, 40 }, up.box(.{ 100, 100 }));
}
