//! what a rocket leaves where it ends: the game's own drawing (cyborg_drawn), and the lit grass

const std = @import("std");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");

const Color = palette.Color;
const float = form_fx.float;
const ground = form_fx.ground;
const blast = cyborg_drawn.blast;

pub const Flare = blast.Flare;

var scratch: cyborg_drawn.Scratch = undefined;

pub fn flare(c: Canvas, how: Flare, age: usize) void {
    blast.flare(c, &scratch, how, age);
}

/// the grass lit round a bright thing; the game's own light does it there
pub fn light(c: Canvas, x: f64, r: f64, near: Color) void {
    if (r < 1) return;
    for (0..c.h) |row| for (0..c.w) |column| {
        const px = float(column);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - ground) * 2.4) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + column];
        const grass = index == @backingInt(Color.green) or index == @backingInt(Color.lime);
        if (!grass) continue;
        if (d < 0.5 and Canvas.keep_at(px, py, 0.7 - d)) {
            c.set(column, row, near);
        } else if (Canvas.keep_at(px, py, @min(1, 1.3 * (1 - d)))) c.set(column, row, .lime);
    };
}

pub fn scorch(c: Canvas, x: f64, r: f64, age: usize, life: f64, seed: usize) void {
    blast.scorch(c, .{ .x = x, .y = ground, .r = r, .life = life, .seed = seed }, age);
}

pub fn dust(c: Canvas, x: f64, y: f64, big: f64, age: usize, tones: [3]Color) void {
    blast.dust(c, x, y, big, age, @intFromFloat(@abs(x)), tones);
}
