//! the hot arm's fire as the strips call it: the game's own (art/form/cyborg/iron/fire.zig)

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const hot_iron = @import("hot_iron.zig");

const fire = cyborg_drawn.iron_fire;
const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const ground = hot_iron.ground;

pub const tail = fire.tail;
pub const star = fire.star;
pub const Boom = fire.Boom;

pub fn boom(pen: Pen, at: [2]f64, age: usize, how: Boom) void {
    fire.boom(pen.pane(), at, age, how);
}

pub fn tongue(
    pen: Pen,
    at: [2]f64,
    aim: f64,
    age: usize,
    long: f64,
    heat: usize,
    seed: usize,
) void {
    fire.tongue(pen.pane(), at, aim, age, .{ .long = long, .heat = heat, .seed = seed });
}

pub fn ring(c: Canvas, x: f64, age: usize, size: f64, _: [3]Color, seed: usize) void {
    fire.ring(c, .{ x, ground }, age, size, seed);
}

pub fn shadow(c: Canvas, x: f64, u: f64, wide: f64, heat: usize) void {
    fire.shadow(c, .{ x, ground }, u, wide, heat);
}

pub fn spark(pen: Pen, x: f64, heat: usize) void {
    fire.spark(pen.pane(), .{ x, ground }, heat);
}

pub fn shards(
    pen: Pen,
    at: [2]f64,
    age: usize,
    n: usize,
    speed: f64,
    heat: usize,
    seed: usize,
) void {
    fire.shards(pen.pane(), at, age, .{ .n = n, .speed = speed, .heat = heat, .seed = seed });
}
