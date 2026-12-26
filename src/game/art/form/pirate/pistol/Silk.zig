//! the red silk off his hilt, a coin at its end: a rope that lags, so its owner keeps its points

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const coin = @import("coin.zig");

const Silk = @This();

points: [most]Point = undefined,
/// 0: not hung yet
count: u8 = 0,

const most = 9;
// px between two of its points
const link = 2;

// a place on the field's line he stands on: world px across, px over the ground
const Point = struct { at: [2]f32, speed: [2]f32 };

/// how many points it has; level 1 has none
fn long(level: u2) u8 {
    return ([4]u8{ 0, 0, 6, 9 })[level];
}

/// where it is tied: under his hand
pub fn tied(hand: [2]f64, feet_y: f64, left: bool) [2]f64 {
    return .{ hand[0] - @as(f64, if (left) -1 else 1), feet_y - hand[1] - 4 };
}

/// once a strip frame; `knot`: `tied`; `t`: strip frames, any count; after a leap it hangs anew
pub fn step(silk: *Silk, level: u2, knot: [2]f64, left: bool, t: u32) void {
    const ahead: f64 = if (left) -1 else 1;
    const count = long(level);
    if (count == 0) return;
    if (silk.count != count or @abs(silk.points[0].at[0] - knot[0]) > 40) {
        silk.count = count;
        for (silk.points[0..count], 0..) |*point, i| {
            const down = cyborg_ink.float(i);
            point.* = .{
                .at = .{ @floatCast(knot[0] - ahead * down * 1.6), @floatCast(knot[1] - down) },
                .speed = @splat(0),
            };
        }
    }
    const time = cyborg_ink.float(t);
    silk.points[0].at = .{ @floatCast(knot[0]), @floatCast(knot[1]) };
    var over: [2]f64 = knot;
    for (silk.points[1..count], 1..) |*point, i| {
        const own = cyborg_ink.float(i);
        const blows = 0.09 * ahead * (1 + 1.2 * trig.sin(time * 0.19 - own * 0.7));
        const lifts = 0.2 * trig.sin(time * 0.23 - own * 0.9) - 0.16;
        const speed = [2]f64{ point.speed[0] * 0.8 + blows, point.speed[1] * 0.8 + lifts };
        const off = [2]f64{
            point.at[0] + speed[0] - over[0],
            @max(1, point.at[1] + speed[1]) - over[1],
        };
        const far = trig.hypot(off[0], off[1]);
        const share = link / if (far > 0) far else 1;
        over = .{ over[0] + off[0] * share, over[1] + off[1] * share };
        point.* = .{
            .at = .{ @floatCast(over[0]), @floatCast(over[1]) },
            .speed = .{ @floatCast(speed[0]), @floatCast(speed[1]) },
        };
    }
}

/// its end, for a feather that comes off it: world px across, px over the ground
pub fn end(silk: *const Silk) [2]f64 {
    const last = silk.points[silk.count - 1].at;
    return .{ last[0], last[1] };
}

/// behind him, on the line of his `feet`; lit by the hour, the coin shines
pub fn draw(silk: *const Silk, pen: anytype, feet: [2]f64, t: u32) void {
    if (silk.count == 0) return;
    const spot = scraps_shape.spot(cyborg_ink.in_light(pen, &.{}), feet);
    var apart: Apart = undefined;
    const shape = apart.begin(spot.at, 64);
    const wide = silk.count == most;
    const points = silk.points[0..silk.count];
    for (points[0 .. points.len - 1], points[1..], 0..) |from, to, i| {
        const banded = (i + t / 8) % 4 == 0;
        const top: f64 = if (wide and i < 4) -1 else 0;
        for (0..3) |third| {
            const k = cyborg_ink.float(third) * (1.0 / 3.0);
            const x = number.half_even(number.mix(from.at[0], to.at[0], k) - feet[0]);
            const y = -number.half_even(number.mix(from.at[1], to.at[1], k));
            var q = top;
            while (q <= 0) : (q += 1) shape.put(x, y + q, if (banded) .wine else .red);
            if (i + 2 < points.len) shape.put(x, y + 1, .wine);
        }
    }
    apart.lay(spot.pen);
    const last = silk.end();
    const at: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        spot.at[0] + number.half_even(last[0] - feet[0]),
        spot.at[1] - number.half_even(last[1]),
    } };
    const turn = cyborg_ink.float(t) * 0.16 + cyborg_ink.float(silk.count - 1);
    coin.disc(at, @intFromFloat(turn), 2, false);
}

test "silk: swung about it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for ([_]u2{ 1, 2, 3 }) |level| for ([_]bool{ false, true }) |left| {
        var silk: Silk = .{};
        for (0..120) |n| {
            const t: u32 = @intCast(n);
            const swings = trig.sin(cyborg_ink.float(t) * 0.2);
            const feet: [2]f64 = .{ 60 + cyborg_ink.float(t) * 0.5, 70 };
            const hand: [2]f64 = .{ feet[0] + 12 * swings, 60 - 6 * swings };
            silk.step(level, tied(hand, feet[1], left), left, t);
            silk.draw(pen, feet, t);
        }
    };
    try std.testing.expectEqual(@as(u64, 18370608976410342269), sum);
}

test "silk: its links keep their length, none sinks away, a leap hangs it anew" {
    const t = std.testing;
    var silk: Silk = .{};
    for (0..200) |n| {
        const across: f64 = if (n < 150) 60 + cyborg_ink.float(n % 20) else 200;
        silk.step(3, .{ across, 12 }, false, @intCast(n));
        for (silk.points[0 .. most - 1], silk.points[1..]) |from, to| {
            const off = [2]f32{ to.at[0] - from.at[0], to.at[1] - from.at[1] };
            try t.expectApproxEqAbs(link, std.math.hypot(off[0], off[1]), 1e-3);
            try t.expect(to.at[1] > -link);
        }
    }
    try t.expect(silk.end()[0] > 200 - link * most);
}
