//! the cannon's hit frames: embers and sparks

const std = @import("std");
const Canvas = @import("../Canvas.zig");
const fx = @import("../fx.zig");
const cannon = @import("../cannon.zig");

pub fn hit(cv: Canvas, level: usize, k: usize, x: f64, y: f64, seed: usize) void {
    const kf = fx.float(k);
    switch (level) {
        1 => switch (k) {
            0 => {
                fx.star(cv, x - 2, y, 4, 3, &.{ .snow, .sand, .orange });
                cv.disc(x - 2, y, 1.3, .snow, 1.0);
            },
            1, 2 => {
                for (0..5) |q| {
                    const a = -std.math.pi * (0.15 + 0.7 * fx.float(q) / 4) + std.math.pi;
                    const d = 2 + kf * 2;
                    cv.put(
                        x - 2 + @cos(a) * d,
                        y + @sin(a) * d + kf * 0.5,
                        if (k == 1) .sand else .orange,
                    );
                }
            },
            else => {},
        },
        2 => switch (k) {
            0, 1 => {
                fx.oval(cv, x - 3, y, 2 - kf, 5, .blue, 1.0);
                fx.oval(cv, x - 3, y, 1, 3.5, .snow, 1.0);
                for (0..7) |q| {
                    const a = -std.math.pi * (0.55 + 0.4 * fx.noise(q, seed + k));
                    const d = 2 + fx.noise(seed, q + k) * 6;
                    fx.ray(cv, x - 3, y - 2, a, d, &.{ .snow, .sky });
                }
            },
            2, 3, 4 => {
                const s = kf - 2;
                fx.loop(
                    cv,
                    x,
                    y,
                    4 + s * 3,
                    4 + s * 2.5,
                    if (k == 2) .snow else .sky,
                    if (k == 4) 6 else 0,
                    s,
                );
                for (0..4) |q| {
                    const a = fx.float(q) * std.math.tau / 4 + 0.6;
                    const d = 3 + s * 3.5;
                    fx.ray(
                        cv,
                        x + @cos(a) * d,
                        y + @sin(a) * d,
                        a,
                        2.5,
                        if (k < 4) &.{ .snow, .sky } else &.{.blue},
                    );
                }
            },
            else => {},
        },
        3 => switch (k) {
            0 => {
                cv.disc(x, y, 10, .sand, 1.0);
                cv.disc(x, y, 7, .snow, 1.0);
            },
            1, 2, 3 => {
                fx.ragged(cv, x, y, 9 + kf * 2.6, 2.6, .red, seed + k, 1.0);
                fx.ragged(cv, x, y, 7 + kf * 2, 2.2, .orange, seed + k + 9, 1.0);
                fx.ragged(cv, x, y, 4 + kf * 1.2, 1.4, .sand, seed + k + 3, 1.0);
                if (k == 1) cv.disc(x, y, 2.4, .snow, 1.0);
                fx.loop(
                    cv,
                    x,
                    fx.ground - 1,
                    6 + kf * 5,
                    1.6 + kf,
                    if (k < 3) .orange else .red,
                    if (k > 1) 6 else 0,
                    0,
                );
                embers(cv, x, y, kf, 14, seed);
            },
            4, 5, 6, 7, 8 => {
                const s = kf - 3;
                fx.ragged(
                    cv,
                    x - 1,
                    y - 3 - s * 2.4,
                    5 + s * 1.2,
                    1.6,
                    .rust,
                    seed + 4,
                    1.0 - s * 0.16,
                );
                fx.ragged(
                    cv,
                    x + 4,
                    y - 6 - s * 3,
                    4 + s * 0.8,
                    1.3,
                    .wine,
                    seed + 5,
                    0.9 - s * 0.18,
                );
                if (k < 7) fx.ragged(cv, x, y, 4.5 - s * 0.7, 1.2, .orange, seed + k, 0.75);
                embers(cv, x, y, kf, 14, seed);
            },
            else => {},
        },
        4 => switch (k) {
            0 => {
                cv.disc(x, y, 7, .peach, 1.0);
                cv.disc(x, y, 5, .snow, 1.0);
                fx.star(cv, x, y, 21, 15, &.{ .snow, .snow, .peach, .pink });
            },
            1, 2, 3, 4, 5, 6 => {
                if (k < 4) {
                    fx.ragged(cv, x, y, 12 - kf * 1.5, 2.8, .purple, seed + k, 1.0);
                    fx.ragged(cv, x, y, 9.5 - kf * 1.5, 2.2, .pink, seed + k + 7, 1.0);
                    fx.ragged(cv, x, y, 6 - kf, 1.6, .peach, seed + k + 3, 1.0);
                }
                fx.loop(
                    cv,
                    x,
                    y,
                    6 + kf * 4.4,
                    4.5 + kf * 3.2,
                    if (k < 3) .peach else .pink,
                    if (k > 2) 7 else 0,
                    0,
                );
                fx.loop(
                    cv,
                    x,
                    fx.ground - 1,
                    6 + kf * 5,
                    1.5 + kf * 0.8,
                    if (k < 3) .peach else .purple,
                    if (k > 2) 7 else 0,
                    0,
                );
                if (k < 5) fx.loop(cv, x, y, 3 + kf * 2.2, 2 + kf * 1.5, .purple, 5, kf);
                const sw = 13 - kf * 2.2;
                if (sw > 1) fx.star(cv, x, y, sw, sw * 0.7, &.{ .snow, .peach, .pink });
                if (k < 3) cv.disc(x, y, 3 - kf, .snow, 1.0);
                for (0..6) |q| {
                    const a = fx.float(q) * std.math.tau / 6 + 0.5;
                    const d = 5 + kf * 4.6;
                    const px = x + @cos(a) * d;
                    const py = y + @sin(a) * d * 0.8;
                    if (k < 5) {
                        fx.hoop(cv, px, py, if (k < 3) .peach else .pink);
                        fx.hoop(cv, px, py, .pink);
                        cv.put(px, py, if (k < 3) .snow else .peach);
                    } else cv.put(px, py, .purple);
                }
                for (0..8) |m| {
                    const a = fx.noise(m, seed) * std.math.tau;
                    const d = 4 + kf * (2 + fx.noise(seed, m) * 2);
                    if (k > 1) cv.put(
                        x + @cos(a) * d,
                        y + @sin(a) * d * 0.7 - kf * 0.6,
                        if (m % 2 == 0) .peach else .purple,
                    );
                }
            },
            else => {},
        },
        else => {
            switch (k) {
                0 => {
                    cv.disc(x, y, 10, .sky, 1.0);
                    cv.disc(x, y, 8, .snow, 1.0);
                    for (0..8) |q| fx.ray(
                        cv,
                        x,
                        y,
                        fx.float(q) * std.math.tau / 8 + 0.2,
                        20,
                        &.{ .snow, .snow, .sky },
                    );
                },
                1...10 => {
                    const s = kf;
                    fx.loop(
                        cv,
                        x,
                        y + 2,
                        6 + s * 4,
                        3 + s * 1.8,
                        if (k < 4) .snow else .sky,
                        if (k > 5) 9 else 0,
                        0,
                    );
                    if (k >= 2) fx.loop(
                        cv,
                        x,
                        y + 2,
                        4 + (s - 1) * 3,
                        2 + (s - 1) * 1.3,
                        cannon.prism[k % cannon.prism.len],
                        7,
                        s,
                    );
                    if (k < 4) {
                        cv.disc(x, y, 8 - s * 2, .sky, 1.0);
                        cv.disc(x, y, 6 - s * 2, .snow, 1.0);
                    }
                    sparks(cv, x, y, s, 14, seed);
                },
                else => {},
            }
        },
    }
}

fn embers(cv: Canvas, x: f64, y: f64, kf: f64, n: usize, seed: usize) void {
    for (0..n) |e| {
        const a = -std.math.pi * (0.1 + 0.8 * fx.noise(e, seed));
        const v = 1.6 + fx.noise(seed, e) * 1.8;
        const ex = x + @cos(a) * v * kf * 1.4;
        const ey = y + @sin(a) * v * kf + 0.25 * kf * kf;
        if (ey > fx.ground) continue;
        const frame: usize = @intFromFloat(kf);
        const color: @import("palette").Color = color: {
            if ((e + frame) % 3 == 0) break :color .snow;
            if (e % 2 == 0) break :color .sand;
            break :color .orange;
        };
        cv.put(ex, ey, color);
    }
}

fn sparks(cv: Canvas, x: f64, y: f64, kf: f64, n: usize, seed: usize) void {
    for (0..n) |e| {
        const a = -std.math.pi * (0.05 + 0.9 * fx.noise(e, seed));
        const v = 2 + fx.noise(seed, e) * 2.2;
        const ex = x + @cos(a) * v * kf * 1.4;
        const ey = y + @sin(a) * v * kf + 0.25 * kf * kf;
        if (ey > fx.ground) continue;
        const g = if (e % 3 == 0) .snow else cannon.prism[
            (e + @as(
                usize,
                @intFromFloat(kf),
            )) % cannon.prism.len
        ];
        cv.put(ex, ey, g);
        if (kf < 4) cv.put(ex - @cos(a), ey - @sin(a), g);
    }
}
