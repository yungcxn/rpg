//! noise without steps, its cells 3 px, at any place: along a whole row its corners are kept

const std = @import("std");
const number = @import("../../../../base/number.zig");

pub fn at(x: f64, y: f64, seed: u32) f64 {
    var row: Row = .init(y, seed);
    return row.at(x);
}

pub const Row = struct {
    line: i32,
    under: f64,
    seed: u32,
    cell: i32 = std.math.minInt(i32),
    left: f64 = 0,
    right: f64 = 0,

    pub fn init(y: f64, seed: u32) Row {
        const down = y * (1.0 / 3.0);
        const line = @floor(down);
        return .{ .line = @intFromFloat(line), .under = down - line, .seed = seed };
    }

    pub fn at(row: *Row, x: f64) f64 {
        const across = x * (1.0 / 3.0);
        const whole = @floor(across);
        const cell: i32 = @intFromFloat(whole);
        if (cell != row.cell) {
            row.left = if (cell -% 1 == row.cell) row.right else row.corner(cell);
            row.right = row.corner(cell + 1);
            row.cell = cell;
        }
        return number.mix(row.left, row.right, across - whole);
    }

    fn corner(row: *const Row, cell: i32) f64 {
        const over = number.noise(cell, row.line, row.seed);
        return number.mix(over, number.noise(cell, row.line + 1, row.seed), row.under);
    }
};

test "soft: a row is the noise of its places, at whole px the one all fx have" {
    const t = std.testing;
    for (0..12) |y| {
        var row: Row = .init(@as(f64, @floatFromInt(y)) - 5.5, 9);
        for (0..40) |x| {
            const across = @as(f64, @floatFromInt(x)) * 0.8 - 14;
            const apart = at(across, @as(f64, @floatFromInt(y)) - 5.5, 9);
            try t.expectApproxEqAbs(apart, row.at(across), 1e-12);
        }
        const whole: i32 = @intCast(y);
        const same = number.soft_noise(whole - 6, 4 - whole, 3);
        const own = at(@floatFromInt(whole - 6), @floatFromInt(4 - whole), 3);
        try t.expectApproxEqAbs(same, own, 1e-12);
    }
}
