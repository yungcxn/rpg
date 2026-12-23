//! what flies off a blow of the ram, as the game draws it (src/game/art/form/cyborg/punch/grit.zig)

const kit = @import("../kit.zig");
const Canvas = @import("../../Canvas.zig");
const moved = @import("cyborg_drawn").punch_drawn.grit;

pub const Blow = struct { stage: usize, age: usize, seed: usize, last: bool };

pub fn off(c: Canvas, at: [2]f64, how: Blow) void {
    moved.off(c, at, .{
        .stage = how.stage,
        .age = how.age,
        .seed = how.seed,
        .last = how.last,
        .floor = kit.ground,
    });
}

pub fn shell(c: Canvas, at: [2]f64, age: usize, seed: usize) void {
    moved.shell(c, at, kit.ground, age, seed);
}
