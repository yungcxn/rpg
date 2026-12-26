//! the saber of light in his fist: the game's drawing, laid on a strip

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cutout = @import("cutout.zig");

pub const Held = cyborg_drawn.beam_blade.Held;

pub fn draw(c: Canvas, layer: Canvas, held: Held) void {
    cyborg_drawn.beam_blade.paint(layer, held);
    kit.lay(c, layer, cutout.ramps[held.level][3], kit.ground - 1);
}
