//! the cannon's charge frames: the game's own drawing, the ground it darkens

const std = @import("std");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const cannon = @import("../cannon.zig");

pub const frame = cyborg_drawn.load_light.frame;
pub const wind = cyborg_drawn.load_light.wind;
pub const flash_of = cyborg_drawn.load_light.flash_of;

pub fn gloom(canvas: Canvas, cx: f64, cy: f64, r: f64, amount: f64) void {
    for (0..canvas.h) |yi| for (0..canvas.w) |xi| {
        const x = form_fx.float(xi);
        const y = form_fx.float(yi);
        const d = std.math.hypot(x - cx, (y - cy) * 2.6) / r;
        if (d > 1) continue;
        const ground_index: u4 = @intCast(canvas.px[yi * canvas.w + xi]);
        const ground_px: palette.Color = @fromBackingInt(ground_index);
        if (ground_px != .green and ground_px != .lime) continue;
        if (d > 0.7 and !Canvas.keep_at(x, y, amount * (1 - d) / 0.3)) continue;
        canvas.set(xi, yi, if (ground_px == .green) .navy else .blue);
    };
}

pub fn pool(canvas: Canvas, c: usize, stage: usize, cx: f64) void {
    if (stage == 4) {
        const radius = @min(44.0, 18 + form_fx.float(c - cannon.reach[4]) * 1.8);
        gloom(canvas, cx + 2, form_fx.ground - 1, radius, 1.0);
    } else if (stage == 3 and c > 70) gloom(
        canvas,
        cx + 2,
        form_fx.ground - 1,
        @min(20.0, form_fx.float(c - 70)),
        1.0,
    );
}
