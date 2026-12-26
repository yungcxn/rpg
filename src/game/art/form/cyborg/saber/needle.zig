//! the blade turned straight down: half as wide, a needle's point, a steel guard over his fists

const cyborg_ink = @import("../ink.zig");
const splinters = @import("splinters.zig");

pub const long = 19;
const point = 11;

/// its edge comes as the layer is laid
pub fn paint(layer: anytype, level: usize, from: [2]f64, deg: f64, far: f64) void {
    const ramp = splinters.ramps[level];
    const neck = cyborg_ink.polar(from, deg, far - point);
    const tip = cyborg_ink.polar(from, deg, far + 2);
    cyborg_ink.bar(layer, from, neck, 3, 3, &.{ ramp[2], ramp[0], ramp[2] });
    cyborg_ink.bar(layer, neck, tip, 3, 0.5, &.{ ramp[2], ramp[0] });
}

pub fn guard(pen: anytype, from: [2]f64, deg: f64) void {
    const middle = cyborg_ink.polar(from, deg, 2);
    const near = cyborg_ink.polar(middle, deg - 90, 5);
    const far = cyborg_ink.polar(middle, deg + 90, 5);
    cyborg_ink.bar(pen, near, far, 3, 3, &.{.ink});
    cyborg_ink.bar(pen, near, far, 1, 1, &.{.sky});
}
