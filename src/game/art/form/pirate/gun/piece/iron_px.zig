//! an iron ball: round, lit from its upper left, ink round it

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const Color = palette.Color;

// px to each side of its middle, the ink with them
const reach = 6;
const side = reach * 2 + 1;

pub const Ball = [side][side]Color;

/// the chain's
pub const small = of(2);

pub fn of(comptime radius: f64) Ball {
    @setEvalBranchQuota(100_000);
    var out: Ball = undefined;
    for (&out, 0..) |*row, y| for (row, 0..) |*color, x| {
        const across = @as(f64, @floatFromInt(x)) - reach;
        const down = @as(f64, @floatFromInt(y)) - reach;
        color.* = iron_at(across, down, radius) orelse edge: {
            for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |near| {
                if (iron_at(across + near[0], down + near[1], radius) != null) break :edge .ink;
            }
            break :edge .clear;
        };
    };
    return out;
}

fn iron_at(x: f64, y: f64, radius: f64) ?Color {
    // its rim .2 px out: no lone px stands out of it
    if (trig.hypot(x, y) >= radius + 0.2) return null;
    const wide_light = radius > 2 and x + y >= -3 and @max(x, y) == -1;
    if (wide_light or (x == -1 and y == -1)) return .snow;
    if (x + y < -1) return .sky;
    return if (x + y < 2) .blue else .navy;
}

pub fn ball(on: anytype, at: [2]f64, round: *const Ball) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const left = number.half_even(at[0]) - reach;
    const top = number.half_even(at[1]) - reach;
    for (round, 0..) |*row, y| for (row, 0..) |color, x| {
        if (color != .clear) pen.put(left + cyborg_ink.float(x), top + cyborg_ink.float(y), color);
    };
}
