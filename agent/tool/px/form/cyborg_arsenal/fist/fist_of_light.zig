//! the charge of the punch, as the game draws it (src/game/art/form/cyborg/punch/fist_of_light.zig)

const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const moved = @import("cyborg_drawn").punch_drawn.fist_of_light;

pub const ramps = moved.ramps;
pub const Look = moved.Look;
pub const radius = moved.radius;

pub fn draw(c: Canvas, at: [2]f64, how: Look) void {
    var grounded = how;
    grounded.floor = kit.ground;
    moved.draw(c, at, grounded);
}
