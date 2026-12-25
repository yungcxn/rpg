//! what the drill does to the ground, as the game draws it

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

pub fn dust(c: Canvas, x: f64, age: usize, r: f64) void {
    cyborg_drawn.loose_earth.dust(c, .{ x, kit.ground }, age, r);
}
