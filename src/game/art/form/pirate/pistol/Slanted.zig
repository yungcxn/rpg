//! a box lying at any angle, a row of the screen at a time: from which px to which it may be in it

const std = @import("std");

const Slanted = @This();

/// a unit vector: the way the box lies
along: [2]f64,
/// its two ends along it, its two sides across it: `y * along[0] - x * along[1]`
ends: [2]f64,
sides: [2]f64,

const Span = struct { from: f64, to: f64 };
// a px more to both sides than what the numbers' own errors may cost
const room = 1e-6;
const upright = 1e-6;
const level_room = 1e-3;

/// whole px of row `y` round the box's own 0, 0; a px of them may lie outside, none is left out
pub fn row(box: *const Slanted, y: f64, within: Span) Span {
    var out = within;
    const x, const down = box.along;
    clip(&out, x, y * down, box.ends);
    clip(&out, -down, y * x, box.sides);
    return .{ .from = @ceil(out.from - room), .to = @floor(out.to + room) };
}

// where `per_px * x + there` is between the two of `bounds`
fn clip(out: *Span, per_px: f64, there: f64, bounds: [2]f64) void {
    if (@abs(per_px) < upright) {
        // the whole row is in it or none of it
        if (there < bounds[0] - level_room or there > bounds[1] + level_room) out.to = out.from - 1;
        return;
    }
    const one = (bounds[0] - there) / per_px;
    const other = (bounds[1] - there) / per_px;
    out.from = @max(out.from, @min(one, other));
    out.to = @min(out.to, @max(one, other));
}

test "slanted: no px of the box is left out of its rows, at any angle" {
    const t = std.testing;
    for (0..48) |i| {
        const aim = @as(f64, @floatFromInt(i)) * std.math.tau / 48;
        const box: Slanted = .{
            .along = .{ @cos(aim), @sin(aim) },
            .ends = .{ -4, 17.5 },
            .sides = .{ -3.5, 5 },
        };
        var inside: usize = 0;
        var given: usize = 0;
        for (0..61) |j| for (0..61) |k| {
            const y = @as(f64, @floatFromInt(j)) - 30;
            const x = @as(f64, @floatFromInt(k)) - 30;
            const span = box.row(y, .{ .from = -30, .to = 30 });
            const u = x * box.along[0] + y * box.along[1];
            const v = y * box.along[0] - x * box.along[1];
            const is_in = u >= -4 and u <= 17.5 and v >= -3.5 and v <= 5;
            const is_given = x >= span.from and x <= span.to;
            if (is_in) try t.expect(is_given);
            inside += @intFromBool(is_in);
            given += @intFromBool(is_given);
        };
        try t.expect(given >= inside and given < inside + inside / 3);
    }
}
