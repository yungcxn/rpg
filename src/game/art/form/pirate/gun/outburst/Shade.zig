//! the shadow of a thing in the air: a pen that finds how broad its foot is, then lays it down

const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");

// px beside its middle
from: f64 = 99,
to: f64 = -99,

const Shade = @This();
// what is higher over its foot throws none
const foot = 5;

pub fn put(shade: *Shade, x: f64, y: f64, _: palette.Color) void {
    if (y < -foot) return;
    shade.from = @min(shade.from, x);
    shade.to = @max(shade.to, x);
}

pub fn lay(shade: *const Shade, on: anytype, at: [2]f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    for ([4]f64{ 1, 0, 1, 3 }, 0..) |inset, row| {
        var across = shade.from + inset;
        while (across <= shade.to - inset) : (across += 1) {
            pen.put(x + across, y - 1 + cyborg_ink.float(row), .green);
        }
    }
}
