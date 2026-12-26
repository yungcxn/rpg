//! the x tears open from its middle outward: he who wore it is seen at once

const std = @import("std");
const number = @import("../../../base/number.zig");
const Apart = @import("Apart.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const brush = @import("brush.zig");

pub const life = 4;

/// its four px sizes at 1: half an arm, how thick, how far open
const halves = [life]f64{ 19, 23, 26, 27 };
const thicks = [life]f64{ 5, 4.4, 3.2, 2 };
const opens = [life]f64{ 6, 11, 16, 21 };

pub const Worn = struct {
    /// the ground under him, his middle over it
    at: [2]f64,
    up: f64,
    /// of the pirate's blade
    level: u2,
    big: bool = false,
};

/// over the foe; it shines by itself
pub fn draw(pen: anytype, split: Worn, age: u32) void {
    if (age >= life) return;
    const size = if (split.big) 1.3 else ([3]f64{ 1, 1.05, 1.1 })[split.level - 1];
    const spot: scraps_shape.Spot(@TypeOf(pen)) = .{ .pen = pen, .at = .{
        number.half_even(split.at[0]),
        number.half_even(split.at[1] + 2) - number.half_even(split.up),
    } };
    var apart: Apart = undefined;
    const shape = apart.begin(spot.at, 32);
    for ([2]f64{ 1, -1 }) |slope| brush.stroke(shape, .{
        .slope = slope,
        .half = halves[age] * size,
        .thick = thicks[age] * size,
        .tones = if (age < 2) .{ .snow, .sand } else .{ .sand, .orange },
        .seed = 5,
        .open = opens[age] * size,
    });
    apart.lay(spot.pen);
}

test "split: it keeps the px compared with the picked strips' own drawing" {
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..life + 1) |age| for ([_]bool{ false, true }) |big| for (1..4) |level| {
        const split: Worn = .{
            .at = .{ 60.4, 70.6 },
            .up = 9,
            .level = @intCast(level),
            .big = big,
        };
        draw(pen, split, @intCast(age));
    };
    try std.testing.expectEqual(@as(u64, 9205964900100010257), sum);
}
