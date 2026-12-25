//! what the wheel tears off the big foe's front

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_bite = @import("cyborg_drawn").wheel_bite;

pub fn plate(c: Canvas, x: f64, age: usize) void {
    wheel_bite.plate(c, .{ x, kit.ground + 1 }, age);
}
