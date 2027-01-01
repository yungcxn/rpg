//! the Colony's sinews px by px: bead to bead, the bare knots of a line that has room, a thread

// python: agent/workfiles/art/alien/colony.py (cord, draw); its clock counts frames of two ticks
const std = @import("std");
const trig = @import("engine:trig.zig");
const AlienShape = @import("Shape.zig");
const number = @import("../../base/number.zig");

/// from a to b, `origin` the px that lies at the picture's 0,0: 1 one sinew, 2 two strands wound,
/// 3 a spine
pub fn cord(shape: *AlienShape, level: u2, a: [2]f64, b: [2]f64, origin: [2]f64, clock: u32) void {
    const way = [2]f64{ b[0] - a[0], b[1] - a[1] };
    const length = @sqrt(way[0] * way[0] + way[1] * way[1]);
    if (length < 4) return;
    const n: usize = @intFromFloat(@max(3, number.half_even(length * 1.6)));
    const line: Line = .{
        .from = .{ number.half_even(a[0] - origin[0]), number.half_even(a[1] - origin[1]) },
        .way = way,
        .n = @floatFromInt(n),
        .sag = @min(5, @max(0, 30 - length) * 0.16),
        .turned = @as(f64, @floatFromInt(clock)) * 0.3,
    };
    switch (level) {
        0 => unreachable,
        1 => for (0..n + 1) |i| {
            const at = line.px(i);
            shape.put(at[0], at[1], if (i % 5 < 3) .snow else .sky);
        },
        2 => for ([_]bool{ false, true }) |bright| for (0..n + 1) |i| {
            const at = line.px(i);
            const upper = i / 4 % 2 == 0;
            const down: i32 = @intFromBool(upper != bright);
            shape.put(at[0], at[1] + down, if (bright) .snow else .blue);
        },
        3 => {
            for (0..n + 1) |i| {
                const at = line.px(i);
                shape.put(at[0], at[1], .navy);
                shape.put(at[0], at[1] + 1, .navy);
            }
            var i: usize = 2;
            while (i < n) : (i += 5) {
                const at = line.px(i);
                shape.put(at[0], at[1] - 1, .snow);
                shape.put(at[0], at[1], .snow);
                shape.put(at[0], at[1] + 1, .sky);
                shape.put(at[0] + 1, at[1], .sky);
            }
        },
    }
    shape.outline(.ink);
}

const Line = struct {
    from: [2]f64,
    way: [2]f64,
    n: f64,
    sag: f64,
    turned: f64,

    fn px(line: *const Line, i: usize) [2]i32 {
        const k = @as(f64, @floatFromInt(i)) / line.n;
        const wave = trig.sin(k * std.math.pi) * line.sag + trig.sin(k * 6 - line.turned);
        return .{
            @intFromFloat(line.from[0] + number.half_even(line.way[0] * k)),
            @intFromFloat(line.from[1] + number.half_even(line.way[1] * k + wave)),
        };
    }
};

/// room for `n` more beads behind the last one at a; `side` 1: he looks right, `speed` px a frame
pub fn knots(
    shape: *AlienShape,
    under: *AlienShape,
    a: [2]f64,
    origin: [2]f64,
    side: f64,
    speed: f64,
    clock: u32,
    n: usize,
) void {
    var at = a;
    for (0..n) |i| {
        const nth: f64 = @floatFromInt(i);
        const swing = trig.sin(@as(f64, @floatFromInt(clock)) * 0.13 - nth) * 0.8;
        const back: f64 = if (i == 0) 8 else 5;
        const sinks: f64 = if (i == 0) 3 else 1;
        const next = [2]f64{
            at[0] - side * back - speed * 0.4 * nth,
            at[1] + sinks + nth * 2.2 - swing,
        };
        const way = [2]f64{ next[0] - at[0], next[1] - at[1] };
        const length = @sqrt(way[0] * way[0] + way[1] * way[1]);
        const steps = @max(2, number.half_even(length));
        const from = on(at, origin);
        under.clear();
        for (0..@as(usize, @intFromFloat(steps))) |j| {
            const k = @as(f64, @floatFromInt(j)) / steps;
            under.put_at(from[0] + number.half_even(way[0] * k), from[1] + number.half_even(
                way[1] * k,
            ), .blue);
        }
        under.outline(.ink);
        shape.lay(under);
        const knot = on(next, origin);
        under.clear();
        under.put_at(knot[0], knot[1], .snow);
        under.put_at(knot[0] + 1, knot[1], .sky);
        under.put_at(knot[0], knot[1] + 1, .sky);
        under.put_at(knot[0] + 1, knot[1] + 1, .blue);
        under.outline(.ink);
        shape.lay(under);
        at = next;
    }
}

/// what the oldest hangs on, `n` px long
pub fn strand(shape: *AlienShape, a: [2]f64, origin: [2]f64, clock: u32, n: usize) void {
    const from = on(a, origin);
    const swings = @as(f64, @floatFromInt(clock)) * 0.1;
    for (0..n) |i| {
        const down: f64 = @floatFromInt(i);
        const across = if (i + 1 < n) number.half_even(1.5 * trig.sin(down * 0.5 + swings)) else 0;
        shape.put_at(from[0] + across, from[1] + down, .sky);
    }
    shape.outline(.ink);
}

fn on(at: [2]f64, origin: [2]f64) [2]f64 {
    return .{ number.half_even(at[0] - origin[0]), number.half_even(at[1] - origin[1]) };
}

test {
    _ = @import("test_sinew.zig");
}
