//! how a mark in the grass goes: whole at first, then torn open bit by bit

const number = @import("../../../../base/number.zig");
const soft = @import("soft.zig");

pub const life = 40;
const whole_until = 0.3;

roll: u32,
// how much of the noise is gone, nothing under 0
torn: f64,

const Mark = @This();

pub fn init(seed: u32, age: u32) Mark {
    var rolls: number.Rolls = .init(seed);
    const gone = @as(f64, @floatFromInt(age)) * (1.0 / @as(f64, life));
    return .{ .roll = rolls.below(99), .torn = (gone - whole_until) * 1.45 };
}

/// a row of it, `y` px under its middle
pub fn row(mark: Mark, y: f64) Row {
    return .{
        .shift = @floatFromInt(mark.roll),
        .torn = mark.torn,
        .noise = .init(y * 1.4, mark.roll),
    };
}

pub const Row = struct {
    shift: f64,
    torn: f64,
    noise: soft.Row,

    pub fn keeps(self: *Row, x: f64) bool {
        return self.torn < 0 or self.noise.at(x * 0.7 + self.shift) > self.torn;
    }
};
