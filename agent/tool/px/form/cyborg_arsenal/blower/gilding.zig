//! what a level adds to the glass (the game's own drawing, art/form/cyborg/pipe/gilding.zig)

const cyborg_drawn = @import("cyborg_drawn");
const blower_glass = @import("glass.zig");

pub const threads = cyborg_drawn.pipe_gilding.threads;
pub const leaves = cyborg_drawn.pipe_gilding.leaves;
pub const Spray = cyborg_drawn.pipe_gilding.Spray;

pub fn spray(s: blower_glass.Scene, at: [2]f64, age: usize, seed: usize, how: Spray) void {
    var scratch: cyborg_drawn.Scratch = undefined;
    cyborg_drawn.pipe_gilding.spray(s.pane(&scratch), at, age, seed, how);
}
