//! the cannon's shot frames: trail and saw

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const top_shot = @import("top_shot.zig");
const open = @import("open.zig");
const cannon_hit = @import("hit.zig");

const pip_a = Canvas.rows(&.{
    "..ooss.",
    ".osssWs",
    "osWWWWs",
    ".osssWs",
    "..ooss.",
});
const pip_b = Canvas.rows(&.{
    "...oss.",
    "ooosWWs",
    "..osWWs",
    "...oss.",
});

fn trail(canvas: Canvas, x: f64, y: f64, v: f64, g: palette.Color) void {
    var d: f64 = 3;
    while (d < 3 + v * 1.2) : (d += 1) {
        if (!Canvas.keep_at(x - d, y, 1 - (d - 3) / (v * 1.2 + 1))) continue;
        canvas.put(x - d, y, g);
    }
}

fn saw(canvas: Canvas, x: f64, y: f64, k: usize, v: f64) void {
    const r: f64 = 5;
    for (1..3) |b| {
        const back = form_fx.float(b) * @max(2.5, v * 0.45);
        form_fx.oval(
            canvas,
            x - back,
            y,
            r,
            r,
            if (b == 1) .blue else .navy,
            0.5 - form_fx.float(b) * 0.15,
        );
    }
    canvas.disc(x, y, r + 1, .navy, 1.0);
    canvas.disc(x, y, r, .blue, 1.0);
    form_fx.loop(canvas, x, y, r - 1.6, r - 1.6, .sky, 0, 0);
    for (0..3) |q| {
        const a = form_fx.float(k) * 0.8 + form_fx.float(q) * std.math.tau / 3;
        form_fx.ray(canvas, x, y, a, r - 1.5, &.{ .snow, .sky });
    }
    canvas.disc(x, y, 1.2, .snow, 1.0);
    for (0..6) |q| {
        const a = form_fx.float(k) * 0.8 + form_fx.float(q) * std.math.tau / 6;
        canvas.put(x + @cos(a) * (r + 1.6), y + @sin(a) * (r + 1.6), if (q == 0) .snow else .sky);
        canvas.put(x + @cos(a + 0.25) * (r + 0.8), y + @sin(a + 0.25) * (r + 0.8), .sky);
    }
}

pub fn fly(canvas: Canvas, level: usize, k: usize, x: f64, y: f64, v: f64) void {
    switch (level) {
        1 => {
            trail(canvas, x - 1, y, v, .sand);
            form_fx.stamp(canvas, if (k % 2 == 0) pip_a else pip_b, x, y, 1.0);
        },
        2 => saw(canvas, x, y, k, v),
        3 => {
            open.comet(canvas, x, y, k, 1.7, 14 + v * 3);
            for (0..10) |e| {
                const age = form_fx.float((k + e * 2) % 7);
                canvas.put(
                    x - 10 - age * 3.5 - form_fx.float(e),
                    y + age * 0.9 + (form_fx.noise(e, k) - 0.5) * 8,
                    if (e % 2 == 0) .sand else .orange,
                );
            }
        },
        4 => open.helix(canvas, x, y, k, std.math.clamp(v, 3.0, 5.0)),
        else => {},
    }
}

pub fn end(canvas: Canvas, level: usize, k: usize, x: f64, y: f64) void {
    const kf = form_fx.float(k);
    switch (level) {
        1 => switch (k) {
            0 => {
                form_fx.star(canvas, x, y, 4, 3, &.{ .snow, .sand, .orange });
                canvas.disc(x, y, 1.2, .snow, 1.0);
            },
            1, 2, 3, 4 => for (0..3) |q| {
                if (k < 3) form_fx.loop(
                    canvas,
                    x,
                    y,
                    2 + kf * 1.5,
                    1.6 + kf * 1.2,
                    if (k == 1) .sand else .orange,
                    if (k == 2) 4 else 0,
                    0,
                );
                canvas.put(
                    x - 1 + form_fx.float(q) * 1.5,
                    y - 1 + kf * 1.2 + form_fx.float(q % 2),
                    if (k < 3) .sand else .rust,
                );
            },
            else => {},
        },
        2 => switch (k) {
            0 => {
                canvas.disc(x, y, 4, .snow, 1.0);
                form_fx.loop(canvas, x, y, 6, 6, .sky, 0, 0);
            },
            1...7 => {
                form_fx.loop(
                    canvas,
                    x,
                    y,
                    4 + kf * 2.5,
                    3 + kf * 2,
                    if (k < 3) .sky else .blue,
                    if (k > 2) 6 else 0,
                    kf,
                );
                for (0..5) |q| {
                    const a = form_fx.float(q) * std.math.tau / 5 + 0.4;
                    const d = 3 + kf * 2.4;
                    const sx = x + @cos(a) * d;
                    const sy = y + @sin(a) * d + 0.18 * kf * kf;
                    if (sy > form_fx.ground) continue;
                    canvas.line(
                        sx,
                        sy,
                        sx + @cos(a + 1.2) * 2,
                        sy + @sin(a + 1.2) * 2,
                        if (k < 4) &.{.sky} else &.{.blue},
                    );
                    canvas.put(sx, sy, if (k < 3) .snow else .navy);
                }
            },
            else => {},
        },
        3 => cannon_hit.frame(canvas, 3, k, x, y, 13),
        4 => cannon_hit.frame(canvas, 4, k, x, y, 14),
        else => top_shot.end(canvas, k, x, y),
    }
}
