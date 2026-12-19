//! the cannon's opening frames

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");

pub fn frame(canvas: Canvas, level: usize, k: usize, x: f64, y: f64, t: usize) void {
    const kf = form_fx.float(k);
    switch (level) {
        1 => if (k == 0) {
            form_fx.star(canvas, x, y, 4, 3, &.{ .snow, .sand, .orange });
            canvas.disc(x, y, 1.2, .snow, 1.0);
        } else {
            form_fx.loop(canvas, x + 1, y, 3, 3, .sand, 0, 0);
            canvas.put(x + 1, y, .snow);
        },
        2 => {
            form_fx.loop(
                canvas,
                x + 2,
                y,
                4 + kf * 3,
                4 + kf * 3,
                if (k == 0) .snow else .sky,
                if (k == 1) 6 else 0,
                kf,
            );
            form_fx.oval(canvas, x + 2, y, 3.5 - kf, 4.5 - kf, .sky, 1.0);
            form_fx.oval(canvas, x + 2, y, 2.2 - kf * 0.5, 3 - kf, .snow, 1.0);
            form_fx.star(canvas, x + 2, y, 7 - kf * 2, 5 - kf, &.{ .snow, .sky });
        },
        3 => {
            for (0..8) |r| {
                const a = form_fx.float(r) * std.math.tau / 8 + kf * 0.4;
                form_fx.ray(
                    canvas,
                    x + 1,
                    y,
                    a,
                    6 + kf * 4 + form_fx.float(r % 2) * 3,
                    &.{ .snow, .sand, .orange },
                );
            }
            form_fx.ragged(canvas, x + 1, y, 3.5 + kf * 2.2, 1.2, .orange, t, 1.0);
            form_fx.orb(canvas, x + 1, y, 1.5 + kf, &.{ .sand, .snow }, 0);
        },
        4 => {
            const w = 6 + kf * 3;
            form_fx.ray(canvas, x, y, -0.7, w, &.{ .snow, .peach, .pink });
            form_fx.ray(canvas, x, y, 0.7, w, &.{ .snow, .peach, .pink });
            form_fx.ray(canvas, x, y, std.math.pi - 0.7, w * 0.6, &.{ .peach, .pink });
            form_fx.ray(canvas, x, y, std.math.pi + 0.7, w * 0.6, &.{ .peach, .pink });
            form_fx.loop(canvas, x + 2, y, 4 + kf * 3, 3 + kf * 3, .pink, if (k > 0) 6 else 0, 0);
            form_fx.orb(canvas, x + 1, y, 4 - kf * 0.8, &.{ .purple, .pink, .peach, .snow }, 0);
            if (k >= 1) {
                const ramp: []const palette.Color = &.{ .purple, .pink, .peach, .snow };
                form_fx.orb(canvas, x + 3 + kf, y - kf * 2.5, 3, ramp, 0.6);
                form_fx.orb(canvas, x + 3 + kf, y + kf * 2.5, 2.4, &.{ .purple, .pink }, 0);
            }
        },
        else => {
            const r = 4 + kf * 2;
            for (0..8) |q| {
                const a = form_fx.float(q) * std.math.tau / 8 + kf * 0.25;
                form_fx.ray(
                    canvas,
                    x + 2,
                    y,
                    a,
                    r + 6 + form_fx.float(q % 2) * 5,
                    &.{ .snow, .sky, .blue, .clear },
                );
            }
            form_fx.loop(canvas, x + 2, y, r + 3, r + 3, .sky, if (k > 0) 8 else 0, 0);
            form_fx.orb(canvas, x + 2, y, r, &.{ .blue, .sky, .snow, .snow }, 1);
        },
    }
}

pub fn comet(canvas: Canvas, x: f64, y: f64, k: usize, s: f64, tail: f64) void {
    var d: f64 = 1;
    while (d <= tail) : (d += 1) {
        const t = d / tail;
        const h = s * 3.8 * std.math.pow(f64, 1 - t, 0.7) + (form_fx.noise(
            @intFromFloat(d),
            k,
        ) - 0.5) * 1.6;
        var dy = -h;
        while (dy <= h) : (dy += 1) {
            const e = @abs(dy) / @max(h, 0.6);
            const g: palette.Color = g: {
                if (e < 0.3 and d < 6) break :g .snow;
                if (e < 0.55) break :g .sand;
                if (e < 0.85) break :g .orange;
                break :g .red;
            };
            if (t > 0.6 and !Canvas.keep_at(x - d, y + dy, 1.4 - t)) continue;
            canvas.put(x - d, y + dy, g);
        }
    }
    form_fx.ragged(canvas, x, y, s * 4.2, 0.9, .red, k, 1.0);
    canvas.disc(x + 0.5, y, s * 3.3, .orange, 1.0);
    canvas.disc(x + 1, y, s * 2.3, .sand, 1.0);
    canvas.disc(x + 1.5, y, s * 1.2, .snow, 1.0);
}

fn helix_pos(x: f64, y: f64, k: f64, o: usize) [3]f64 {
    const ph = k * 0.8 + form_fx.float(o) * std.math.pi;
    return .{ x, y + @sin(ph) * 10, @cos(ph) };
}

pub fn helix(canvas: Canvas, x: f64, y: f64, k: usize, sp: f64) void {
    var d: f64 = 0;
    while (d < 30) : (d += 1) {
        const h = 5.4 * std.math.pow(
            f64,
            1 - d / 30,
            0.7,
        ) + (form_fx.noise(@intFromFloat(d), k) - 0.5) * 1.2;
        var dy = -h;
        while (dy <= h) : (dy += 1) {
            const e = @abs(dy) / @max(h, 0.5);
            const color: palette.Color = color: {
                if (e < 0.4 and d < 8) break :color .snow;
                if (e < 0.7) break :color .peach;
                if (e < 0.9) break :color .pink;
                break :color .purple;
            };
            canvas.put(x - d, y + dy, color);
        }
    }
    form_fx.orb(canvas, x + 1, y, 4.6, &.{ .purple, .pink, .peach, .snow }, 1.2);
    var j: usize = 12;
    while (j >= 1) : (j -= 1) {
        for (0..2) |o| {
            const p = helix_pos(
                x - form_fx.float(j) * sp * 0.4,
                y,
                form_fx.float(k) - form_fx.float(j) * 0.4,
                o,
            );
            const q = helix_pos(
                x - form_fx.float(j - 1) * sp * 0.4,
                y,
                form_fx.float(k) - form_fx.float(j - 1) * 0.4,
                o,
            );
            if (j > 9 and !Canvas.keep_at(p[0], p[1], 0.5)) continue;
            if (j < 7) {
                canvas.line(p[0], p[1], q[0], q[1], &.{ .pink, .pink });
                canvas.line(p[0], p[1], q[0], q[1], if (j < 4) &.{.snow} else &.{.peach});
            } else canvas.line(p[0], p[1], q[0], q[1], &.{.purple});
        }
    }
    const a = helix_pos(x, y, form_fx.float(k), 0);
    const b = helix_pos(x, y, form_fx.float(k), 1);
    if (@abs(a[1] - b[1]) > 3) {
        const top = @min(a[1], b[1]);
        const bot = @max(a[1], b[1]);
        var yy = top + 2;
        while (yy < bot - 1) : (yy += 1) {
            const jx = (form_fx.noise(@intFromFloat(yy + 40), k) - 0.5) * 3;
            canvas.put(
                x + 1 + jx,
                yy,
                if (form_fx.noise(k, @intFromFloat(yy + 40)) > 0.5) .snow else .peach,
            );
        }
    } else form_fx.star(canvas, x + 1, y, 6, 4, &.{ .snow, .peach });
    const back = if (a[2] < b[2]) a else b;
    const fore = if (a[2] < b[2]) b else a;
    form_fx.orb(canvas, back[0], back[1], 5.0, &.{ .purple, .pink, .peach }, 0.6);
    form_fx.orb(canvas, fore[0], fore[1], 6.6, &.{ .purple, .pink, .peach, .snow }, 1.4);
    for (0..6) |m| {
        const age = form_fx.float((k + m * 3) % 8);
        canvas.put(
            x - 6 - age * 3 - form_fx.float(m),
            y + (form_fx.noise(m, k / 2) - 0.5) * (8 + age * 2),
            if (m % 2 == 0) .snow else .peach,
        );
    }
}
