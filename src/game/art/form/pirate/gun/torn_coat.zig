//! his coat torn back over the barrel as he flies on it: a man leaps there and no cannon

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Scratch = @import("../../cyborg/Scratch.zig");
const number = @import("../../../base/number.zig");
const scraps_shape = @import("../flag/Scraps/shape.zig");
const PxSum = @import("piece/PxSum.zig");
const Color = palette.Color;

/// over the gun; `at` the ground under him, `up` his height, `sunk` px he crouches
pub const Torn = struct {
    at: [2]f64,
    up: f64,
    sunk: f64 = 0,
    left: bool = false,
    level: u2,
    // strip frames, any count
    t: u32,
};

const longest = 17;
// px from his feet its root is on his shoulder
const root = [2]f64{ 4, -11 };
// from here on ahead it lies under his chest
const chest = 3;

pub fn torn(on: anytype, coat: Torn) void {
    if (coat.up <= 1) return;
    const high = number.half_even(coat.up);
    const pen = scraps_shape.spot(on, .{ coat.at[0], coat.at[1] }).in_light(&.{});
    const shifted: Behind(@TypeOf(pen)) = .{
        .pen = pen,
        .up = high,
        .left = coat.left,
    };
    var scratch: Scratch = undefined;
    const own = scraps_shape.spot(shifted, .{ 0, 0 });
    const apart = own.apart(&scratch, longest + 4);
    const long = @min(longest, number.half_even(6 + coat.up * 2));
    const now = cyborg_ink.float(coat.t);
    const count: u32 = @intFromFloat(long);
    for (0..count) |nth| {
        const i = cyborg_ink.float(nth);
        const far = i / long;
        const middle = root[1] + coat.sunk - 1.5 * far + 1.4 * trig.sin(i * 0.5 - now * 0.9) * far;
        const half = 2.6 * (1 - far * 0.75);
        const fold = nth % 5 == 4;
        var y = number.half_even(middle - half);
        while (y <= number.half_even(middle + half)) : (y += 1) {
            const shaded: Color = if (y > middle + half * 0.35 or fold) .wine else .red;
            const hem = coat.level > 1 and y >= middle + half - 0.8;
            apart.put(root[0] - i, y, if (hem) .sand else shaded);
        }
    }
    own.edged(&scratch, .ink);
}

// what lies ahead of his chest is left out, his mirrored body is a px off a mirrored point
fn Behind(comptime Pen: type) type {
    return struct {
        pen: Pen,
        up: f64,
        left: bool,

        pub fn put(self: @This(), x: f64, y: f64, color: Color) void {
            if (x >= chest) return;
            self.pen.put(if (self.left) -x - 1 else x, y - self.up, color);
        }
    };
}

test "coat: torn back as long as he is high, none on the ground, its px pinned" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    torn(pen, .{ .at = .{ 20, 90 }, .up = 1, .level = 3, .t = 4 });
    try t.expectEqual(0, sum);
    for (1..4) |level| for ([_]bool{ true, false }) |left| for (0..9) |up| torn(pen, .{
        .at = .{ 20, 90 },
        .up = @floatFromInt(up),
        .sunk = 2,
        .left = left,
        .level = @intCast(level),
        .t = @intCast(up),
    });
    try t.expectEqual(@as(u64, 17344831653942211200), sum);
}
