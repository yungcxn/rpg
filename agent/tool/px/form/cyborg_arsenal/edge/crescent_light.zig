//! the moon round the point of a thrust: the game's drawing on a strip

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const swept_blade = @import("swept_blade.zig");

pub const Moon = cyborg_drawn.thrust_moon.Moon;

pub fn draw(layer: Canvas, level: usize, moon: Moon) void {
    cyborg_drawn.thrust_moon.draw(layer, level, moon, swept_blade.floor);
}
