//! x to a fixed power for x from 0 to 1, read off a table: no pow on the frame path

const std = @import("std");

const steps = 1024;

/// a curve of `exponent`, between two steps a straight line
pub fn Of(comptime exponent: f64) type {
    return struct {
        const table = made: {
            @setEvalBranchQuota(4_000_000);
            var out: [steps + 1]f64 = undefined;
            for (&out, 0..) |*to, i| to.* = std.math.pow(f64, @as(f64, i) / steps, exponent);
            break :made out;
        };

        pub fn of(x: f64) f64 {
            const at = std.math.clamp(x, 0, 1) * steps;
            const low: usize = @intFromFloat(@min(steps - 1, at));
            const part = at - @as(f64, @floatFromInt(low));
            return table[low] + (table[low + 1] - table[low]) * part;
        }
    };
}

test "curve: the ends and the curve between them" {
    const t = std.testing;
    try t.expectEqual(0, Of(1.8).of(0));
    try t.expectEqual(1, Of(1.8).of(1));
    try t.expectApproxEqAbs(std.math.pow(f64, 0.37, 1.8), Of(1.8).of(0.37), 1e-6);
}
