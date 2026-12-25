//! the way of a rocket: hopped off his back, up slow, slower over the top, then it falls

const std = @import("std");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");

// a point is how far along the way and how far down (a picture's y); a bend a curve from its first
// point to its last, drawn to the one between
pub fn curve(bend: [3][2]f64, u: f64) [2]f64 {
    const v = 1 - u;
    return .{
        v * v * bend[0][0] + 2 * u * v * bend[1][0] + u * u * bend[2][0],
        v * v * bend[0][1] + 2 * u * v * bend[1][1] + u * u * bend[2][1],
    };
}

/// up from the hang to the top, and from there down on the goal
pub fn bends(from: [2]f64, top: [2]f64, goal: [2]f64) [2][3][2]f64 {
    return .{
        .{ from, .{ (from[0] + top[0]) / 2, top[1] }, top },
        .{ top, .{ goal[0] - (goal[0] - top[0]) * 0.25, top[1] }, goal },
    };
}

fn length(bend: [3][2]f64, comptime steps: usize) f64 {
    var sum: f64 = 0;
    var was = bend[0];
    for (1..steps) |i| {
        const at = curve(bend, @as(f64, @floatFromInt(i)) / (steps - 1));
        sum += trig.hypot(at[0] - was[0], at[1] - was[1]);
        was = at;
    }
    return sum;
}

/// the point `share` of the bend's length along it, and the way it goes there
pub fn along(bend: [3][2]f64, share: f64) struct { at: [2]f64, way: [2]f64 } {
    const steps = 24;
    const whole = length(bend, steps + 1) * share;
    var gone: f64 = 0;
    var was = bend[0];
    for (1..steps + 1) |i| {
        const at = curve(bend, @as(f64, @floatFromInt(i)) / steps);
        const step = trig.hypot(at[0] - was[0], at[1] - was[1]);
        const way = [2]f64{ at[0] - was[0], at[1] - was[1] };
        if (step > 0 and (gone + step >= whole or i == steps)) {
            const part = @min(1, (whole - gone) / step);
            return .{ .at = .{ was[0] + way[0] * part, was[1] + way[1] * part }, .way = way };
        }
        gone += step;
        was = at;
    }
    return .{ .at = bend[2], .way = .{ 0, 1 } };
}

const fall_steps = 1024;
// a power is no call for the frame path
const falls = blk: {
    @setEvalBranchQuota(400_000);
    var out: [fall_steps + 2]f64 = undefined;
    for (&out, 0..) |*share, i| {
        const u = @as(f64, @floatFromInt(i)) / fall_steps;
        share.* = std.math.pow(f64, u, 2.1);
    }
    break :blk out;
};

// the share of the way down after `u` of its time
fn fallen(u: f64) f64 {
    const place = u * fall_steps;
    const under: usize = @intFromFloat(place);
    return falls[under] + (falls[under + 1] - falls[under]) * (place - @floor(place));
}

/// the time from the length of the way, in the strips' frames
pub const Pace = struct {
    climb: f64,
    fall: f64,
    // px
    up: f64,
    down: f64,

    pub fn of(from: [2]f64, top: [2]f64, goal: [2]f64, comptime steps: usize) Pace {
        const both = bends(from, top, goal);
        const up = length(both[0], steps);
        const down = length(both[1], steps);
        return .{
            .climb = @max(4, @round(up / 7.8)),
            .fall = @max(4, @round(@sqrt(down) * 0.82)),
            .up = up,
            .down = down,
        };
    }

    pub fn long(pace: Pace) f64 {
        return pace.climb + pace.fall;
    }

    /// the bend it is on after `time`, and the share of that bend behind it
    pub fn share_at(pace: Pace, time: f64) struct { bend: u1, share: f64 } {
        if (time <= pace.climb) {
            const u = @max(0, time / pace.climb);
            return .{ .bend = 0, .share = 0.25 * u + 0.75 * u * u * (3 - 2 * u) };
        }
        return .{ .bend = 1, .share = fallen(@min(1, (time - pace.climb) / pace.fall)) };
    }

    pub fn run_at(pace: Pace, time: f64) f64 {
        const now = pace.share_at(time);
        return if (now.bend == 0) pace.up * now.share else pace.up + pace.down * now.share;
    }

    /// the time it has gone `run` px
    pub fn when(pace: Pace, run: f64) f64 {
        var low: f64 = 0;
        var high = pace.long();
        for (0..24) |_| {
            const mid = (low + high) / 2;
            if (pace.run_at(mid) < run) low = mid else high = mid;
        }
        return high;
    }
};

// frames from the kick until it is up
pub const kicked = 9;

/// off the back first, over his head after: the shares of the way aside and up, `age` frames
/// after the kick, and the px it has sunk since; hung it sways
pub fn hop(age: f64) struct { aside: f64, up: f64, sunk: f64 } {
    return .{
        .aside = ease.smoothstep(@floatCast(@min(1, @max(0, age - 1.5) / 9))),
        .up = ease.out(.cubic, @min(1, age / kicked)),
        .sunk = @max(0, age - kicked) * 0.14 + trig.sin(age * 0.5) * 0.5,
    };
}

test "it climbs, hangs over the top and falls, never back, and ends on its goal" {
    const t = std.testing;
    const goal = [2]f64{ 90, -12 };
    const from = [2]f64{ 0, -40 };
    const pace: Pace = .of(from, .{ 68, -52 }, goal, 32);
    const both = bends(from, .{ 68, -52 }, goal);
    var was = from;
    var fastest: f64 = 0;
    for (0..@as(usize, @intFromFloat(pace.long())) + 1) |i| {
        const now = pace.share_at(@floatFromInt(i));
        const at = along(both[now.bend], now.share).at;
        try t.expect(at[0] >= was[0]);
        if (now.bend == 0) try t.expect(at[1] <= was[1]) else try t.expect(at[1] >= was[1]);
        fastest = @max(fastest, trig.hypot(at[0] - was[0], at[1] - was[1]));
        was = at;
    }
    try t.expect(trig.hypot(was[0] - goal[0], was[1] - goal[1]) < 0.01);
    // the last step is the fastest of all
    const before = pace.share_at(pace.long() - 1);
    const last = along(both[1], before.share).at;
    try t.expectEqual(fastest, trig.hypot(was[0] - last[0], was[1] - last[1]));
}
