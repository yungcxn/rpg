//! the light of the drill as the game draws it, on a strip's canvas

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

const drawn = cyborg_drawn.thread;
const Scratch = cyborg_drawn.Scratch;
const ground = kit.ground;

pub const tier = drawn.tier;
pub const amber = drawn.amber;
pub const frost = drawn.frost;
pub const threads = drawn.threads;
pub const Side = drawn.Side;
pub const blot = drawn.blot;
pub const forks = drawn.forks;

var scratch: Scratch = undefined;

/// what is drawn apart before it is laid on the frame: one at a time
pub fn apart(c: Canvas) *Scratch {
    scratch.begin(.{ 0, 0 }, .{ c.w, c.h });
    return &scratch;
}

const Wheel = struct {
    size: f64,
    ramp: [4]kit.Color = amber,
    blades: usize = 6,
    seed: usize = 0,
};

pub fn pinwheel(c: Canvas, at: [2]f64, age: usize, how: Wheel) void {
    drawn.pinwheel(c, apart(c), at, age, .{
        .size = how.size,
        .ramp = how.ramp,
        .blades = how.blades,
        .seed = how.seed,
        .floor = 63,
    });
}

pub fn chips(c: Canvas, at: [2]f64, age: usize, level: usize, aim: f64, seed: usize) void {
    drawn.chips(c, at, age, .{ .level = level, .aim = aim, .seed = seed, .ground = ground });
}
