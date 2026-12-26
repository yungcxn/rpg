//! the blade smeared along its own swing: the game's drawing, laid on a strip

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");

/// the grass line: a blade that goes on under it is in the earth
pub const floor = kit.ground - 1;
pub const Swing = cyborg_drawn.blade_smear.Swing;
pub const Side = cyborg_drawn.blade_smear.Side;
pub const paint = cyborg_drawn.blade_smear.paint;

pub fn draw(c: Canvas, layer: Canvas, level: usize, swing: Swing) void {
    paint(layer, level, swing, floor);
    if (swing.age < swing.life) kit.lay(c, layer, cutout.ramps[level][3], floor);
}
