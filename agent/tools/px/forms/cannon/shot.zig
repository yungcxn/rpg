//! the cannon's shot frames: trail and saw

const std = @import("std");
const Canvas = @import("../Canvas.zig");
const fx = @import("../fx.zig");
const top_shot = @import("top_shot.zig");
const open = @import("open.zig");
const hit_part = @import("hit.zig");

const pip_a = [_][]const u8{
    "..ooss.",
    ".osssWs",
    "osWWWWs",
    ".osssWs",
    "..ooss.",
};
const pip_b = [_][]const u8{
    "...oss.",
    "ooosWWs",
    "..osWWs",
    "...oss.",
};

fn trail(cv: Canvas, x: f64, y: f64, v: f64, g: u8) void {
    var d: f64 = 3;
    while (d < 3 + v * 1.2) : (d += 1) {
        if (!Canvas.keep_at(x - d, y, 1 - (d - 3) / (v * 1.2 + 1))) continue;
        cv.put(x - d, y, g);
    }
}

fn saw(cv: Canvas, x: f64, y: f64, k: usize, v: f64) void {
    const r: f64 = 5;
    for (1..3) |b| {
        const back = fx.float(b) * @max(2.5, v * 0.45);
        fx.oval(cv, x - back, y, r, r, if (b == 1) 'b' else 'n', 0.5 - fx.float(b) * 0.15);
    }
    cv.disc(x, y, r + 1, 'n', 1.0);
    cv.disc(x, y, r, 'b', 1.0);
    fx.loop(cv, x, y, r - 1.6, r - 1.6, 'y', 0, 0);
    for (0..3) |q| {
        const a = fx.float(k) * 0.8 + fx.float(q) * std.math.tau / 3;
        fx.ray(cv, x, y, a, r - 1.5, "Wy");
    }
    cv.disc(x, y, 1.2, 'W', 1.0);
    for (0..6) |q| {
        const a = fx.float(k) * 0.8 + fx.float(q) * std.math.tau / 6;
        cv.put(x + @cos(a) * (r + 1.6), y + @sin(a) * (r + 1.6), if (q == 0) 'W' else 'y');
        cv.put(x + @cos(a + 0.25) * (r + 0.8), y + @sin(a + 0.25) * (r + 0.8), 'y');
    }
}

pub fn fly(cv: Canvas, lv: usize, k: usize, x: f64, y: f64, v: f64) void {
    switch (lv) {
        1 => {
            trail(cv, x - 1, y, v, 's');
            fx.stamp(cv, if (k % 2 == 0) &pip_a else &pip_b, x, y, 1.0);
        },
        2 => saw(cv, x, y, k, v),
        3 => {
            open.comet(cv, x, y, k, 1.7, 14 + v * 3);
            for (0..10) |e| {
                const age = fx.float((k + e * 2) % 7);
                cv.put(
                    x - 10 - age * 3.5 - fx.float(e),
                    y + age * 0.9 + (fx.noise(e, k) - 0.5) * 8,
                    if (e % 2 == 0) 's' else 'o',
                );
            }
        },
        4 => open.helix(cv, x, y, k, std.math.clamp(v, 3.0, 5.0)),
        else => {},
    }
}

pub fn end(cv: Canvas, lv: usize, k: usize, x: f64, y: f64) void {
    const kf = fx.float(k);
    switch (lv) {
        1 => switch (k) {
            0 => {
                fx.star(cv, x, y, 4, 3, "Wso");
                cv.disc(x, y, 1.2, 'W', 1.0);
            },
            1, 2, 3, 4 => for (0..3) |q| {
                if (k < 3) fx.loop(
                    cv,
                    x,
                    y,
                    2 + kf * 1.5,
                    1.6 + kf * 1.2,
                    if (k == 1) 's' else 'o',
                    if (k == 2) 4 else 0,
                    0,
                );
                cv.put(
                    x - 1 + fx.float(q) * 1.5,
                    y - 1 + kf * 1.2 + fx.float(q % 2),
                    if (k < 3) 's' else 'u',
                );
            },
            else => {},
        },
        2 => switch (k) {
            0 => {
                cv.disc(x, y, 4, 'W', 1.0);
                fx.loop(cv, x, y, 6, 6, 'y', 0, 0);
            },
            1...7 => {
                fx.loop(
                    cv,
                    x,
                    y,
                    4 + kf * 2.5,
                    3 + kf * 2,
                    if (k < 3) 'y' else 'b',
                    if (k > 2) 6 else 0,
                    kf,
                );
                for (0..5) |q| {
                    const a = fx.float(q) * std.math.tau / 5 + 0.4;
                    const d = 3 + kf * 2.4;
                    const sx = x + @cos(a) * d;
                    const sy = y + @sin(a) * d + 0.18 * kf * kf;
                    if (sy > fx.ground) continue;
                    cv.line(
                        sx,
                        sy,
                        sx + @cos(a + 1.2) * 2,
                        sy + @sin(a + 1.2) * 2,
                        if (k < 4) "y" else "b",
                    );
                    cv.put(sx, sy, if (k < 3) 'W' else 'n');
                }
            },
            else => {},
        },
        3 => hit_part.hit(cv, 3, k, x, y, 13),
        4 => hit_part.hit(cv, 4, k, x, y, 14),
        else => top_shot.end(cv, k, x, y),
    }
}
