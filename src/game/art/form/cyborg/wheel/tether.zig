//! what ties the loose wheel to his arm: the fork, the cable, the ribbon it drags

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const wheel_rim = @import("rim.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// the arm's fork, shut on the axle or open with nothing in it
pub fn fork(pen: anytype, hand: [2]f64, hub: [2]f64, held: bool) void {
    if (held) {
        cyborg_ink.bar(pen, hand, hub, 2, 2, &.{ .sky, .navy });
        pen.put(hub[0], hub[1], .sand);
        return;
    }
    const long = @max(1, trig.hypot(hub[0] - hand[0], hub[1] - hand[1]));
    const way = [2]f64{ (hub[0] - hand[0]) / long, (hub[1] - hand[1]) / long };
    for ([2]f64{ -1.6, 1.6 }) |off| {
        const root = [2]f64{ hand[0] - way[0] * 2, hand[1] - way[1] * 2 };
        const end = [2]f64{
            hand[0] + way[0] * 4 - way[1] * off,
            hand[1] + way[1] * 4 + way[0] * off,
        };
        cyborg_ink.bar(pen, root, end, 3, 1, &.{ .snow, .sky, .purple });
    }
    pen.put(hand[0], hand[1], .sand);
}

/// hangs by `sag` px and lies on the ground; under one px it is taut and hums
pub fn hung(pen: anytype, a: [2]f64, b: [2]f64, sag: f64, t: usize, floor: f64) void {
    const taut = sag < 1;
    const hum: f64 = if (taut) float(t % 2) - 0.5 else 0;
    const long = trig.hypot(b[0] - a[0], b[1] - a[1]) + sag;
    const via = [2]f64{ (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 2 * sag + hum };
    const count: usize = @intFromFloat(@max(1, long * 2));
    // its shadow lies beside it, else the next px of it would be under that
    const steep = @abs(b[1] - a[1]) > 3 * @abs(b[0] - a[0]);
    for (0..count + 1) |i| {
        const p = cyborg_ink.bend(a, via, b, float(i) / float(count));
        const y = @min(p[1], floor + 1);
        const link = (i / 2 + 10 - t % 6) % 6;
        const strand: Color = if (taut) .sky else .blue;
        if (steep) pen.put(p[0] + 1, y, .ink) else pen.put(p[0], y + 1, .ink);
        const lit: Color = if (taut) .snow else .sky;
        pen.put(p[0], y, switch (link) {
            0, 1 => lit,
            5 => .navy,
            else => strand,
        });
    }
}

/// what a fast wheel drags behind it: `path` runs from its place now into the past
pub fn ribbon(pen: anytype, path: []const [2]f64, wide: f64, colors: [3]Color) void {
    for (0..path.len -| 1) |i| {
        const u = float(i) / float(path.len - 1);
        const w = wide * (1 - u);
        if (u > 0.55 and noise(i, 3) < u - 0.4) continue;
        cyborg_ink.bar(pen, path[i], path[i + 1], w, w * 0.9, &.{colors[if (u < 0.6) 1 else 2]});
    }
    for (0..path.len / 2) |i| {
        const u = 1 - float(i * 2) / float(path.len);
        cyborg_ink.bar(pen, path[i], path[i + 1], wide * 0.5 * u, wide * 0.45 * u, &.{colors[0]});
    }
}

const cold_ribbon = [3]Color{ .snow, .sky, .blue };

/// hot it drags the level's own colour
pub fn ribbon_of(heat: f64, level: usize) [3]Color {
    if (heat < 1) return cold_ribbon;
    const accent = wheel_rim.accents[level];
    return .{ accent[0], accent[1], accent[2] };
}

test "tether: the light runs along it however long the run has lasted" {
    const Tally = struct {
        lit: usize = 0,
        pub fn put(tally: *@This(), _: f64, _: f64, color: Color) void {
            tally.lit += @intFromBool(color == .snow);
        }
    };
    var early: Tally = .{};
    var late: Tally = .{};
    hung(&early, .{ 0, 0 }, .{ 40, 0 }, 0, 4, 20);
    hung(&late, .{ 0, 0 }, .{ 40, 0 }, 0, 4 + 6 * 2000, 20);
    try std.testing.expect(early.lit > 0);
    try std.testing.expectEqual(early.lit, late.lit);
}
