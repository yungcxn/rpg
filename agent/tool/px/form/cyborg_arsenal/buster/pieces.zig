//! the grass near the cannon's heavies: lit, or gone dark under a storm

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");

const Color = palette.Color;
const float = form_fx.float;
const ground = form_fx.ground;

/// the grass near a light
pub fn shine(c: Canvas, x: f64, reach: f64, near: Color) void {
    if (reach < 1) return;
    recolor(c, x, reach, near, .lime);
}

/// the grass gone dark under a storm
pub fn gloom(c: Canvas, x: f64, reach: f64) void {
    if (reach < 1) return;
    recolor(c, x, reach, .navy, .navy);
}

fn recolor(c: Canvas, x: f64, reach: f64, near: Color, far: Color) void {
    for (0..c.h) |row| for (0..c.w) |col| {
        const px = float(col);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - ground) * 2.6) / reach;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (Canvas.keep_at(px, py, 0.7 - d * 1.3)) {
            c.set(col, row, near);
        } else if (Canvas.keep_at(px, py, 1.2 * (1 - d))) c.set(col, row, far);
    };
}
