//! the drill as an object, as the game draws it

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const twist = @import("twist.zig");

const drawn = cyborg_drawn.drill_bit;

pub const Drill = drawn.Drill;
pub const length = drawn.length;
pub const tip = drawn.tip;
pub const shot = drawn.shot;
pub const grown = drawn.grown;

pub fn draw(c: Canvas, hand: [2]f64, bit: Drill) void {
    drawn.draw(c, twist.apart(c), hand, bit);
}
