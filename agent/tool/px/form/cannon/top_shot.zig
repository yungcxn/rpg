//! the cannon's top shot frames: rings and moon

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");

const tau = std.math.tau;

const tilts = [2]f64{ -0.42, 0.48 };
const ring_rx = 21;
const ring_ry = 6.5;
const moon_speed = 0.32;

fn on(x: f64, y: f64, rx: f64, ry: f64, tilt: f64, a: f64) [2]f64 {
    const px = @cos(a) * rx;
    const py = @sin(a) * ry;
    return .{ x + px * @cos(tilt) - py * @sin(tilt), y + px * @sin(tilt) + py * @cos(tilt) };
}

const Ring = struct { rx: f64, ry: f64, tilt: f64, dash: usize = 0, turn: f64 = 0 };

fn ring_half(
    canvas: Canvas,
    x: f64,
    y: f64,
    ring: Ring,
    front: bool,
    edge: palette.Color,
    rim: palette.Color,
) void {
    const steps: usize = @intFromFloat(@trunc((ring.rx + ring.ry) * 4));
    const shift: usize = @intFromFloat(@trunc(ring.turn * 10));
    for (0..steps) |s| {
        const a = form_fx.float(s) / form_fx.float(steps) * tau;
        if ((@sin(a) >= 0) != front) continue;
        if (ring.dash > 0 and ((s + shift) / ring.dash) % 2 == 1) continue;
        const outer = on(x, y, ring.rx, ring.ry, ring.tilt, a);
        const inner = on(x, y, ring.rx - 1, ring.ry - 1, ring.tilt, a);
        canvas.put(inner[0], inner[1], rim);
        canvas.put(outer[0], outer[1], edge);
    }
}

fn moon(canvas: Canvas, x: f64, y: f64, depth: f64, s: f64) void {
    if (depth >= 0) {
        canvas.disc(x, y, 3.7 * s, .wine, 1.0);
        canvas.disc(x, y, 2.9 * s, .red, 1.0);
        canvas.disc(x - 0.5, y - 0.5, 1.6 * s, .pink, 1.0);
        canvas.put(x - 0.5, y - 0.5, .snow);
    } else {
        canvas.disc(x, y, 3 * s, .wine, 1.0);
        canvas.disc(x, y, 1.8 * s, .purple, 1.0);
    }
}

fn moons_at(k: usize, s: f64) [3][3]f64 {
    var out: [3][3]f64 = undefined;
    for (0..3) |m| {
        const ring = m % 2;
        const dir: f64 = if (ring == 0) 1 else -1.15;
        const a = form_fx.float(k) * moon_speed * dir + form_fx.float(m) * 2.1;
        const p = on(0, 0, ring_rx * s, ring_ry * s, tilts[ring], a);
        out[m] = .{ p[0], p[1], @sin(a) };
    }
    return out;
}

fn moon_track(canvas: Canvas, x: f64, y: f64, k: usize, m: usize, s: f64) void {
    const ring = m % 2;
    const dir: f64 = if (ring == 0) 1 else -1.15;
    for (1..4) |b| {
        const lag = form_fx.float(k) - form_fx.float(b) * 0.45;
        const a = lag * moon_speed * dir + form_fx.float(m) * 2.1;
        if ((@sin(a) >= 0) != (@sin(
            form_fx.float(k) * moon_speed * dir + form_fx.float(m) * 2.1,
        ) >= 0)) continue;
        const p = on(x, y, ring_rx * s, ring_ry * s, tilts[ring], a);
        canvas.put(p[0], p[1], if (b == 1) .red else .wine);
    }
}

fn tail(canvas: Canvas, x: f64, y: f64, r: f64, k: usize, v: f64, s: f64) void {
    const kf = form_fx.float(k);
    var i: usize = 0;
    while (i < 8) : (i += 1) {
        const d = form_fx.float(i + 1) * (2.6 + v * 0.35) * s;
        const rr = r * (0.92 - form_fx.float(i) * 0.1);
        const wave = @sin(kf * 0.9 + form_fx.float(i)) * 0.8;
        const outer: palette.Color = switch (i) {
            0, 1 => .red,
            2...5 => .purple,
            else => .wine,
        };
        form_fx.ragged(canvas, x - d, y + wave, rr, 1.3, outer, k * 7 + i, 1.0);
        if (i < 5) {
            const g: palette.Color = switch (i) {
                0, 1 => .pink,
                2, 3 => .red,
                else => .purple,
            };
            form_fx.ragged(canvas, x - d + 1, y + wave, rr * 0.5, 0.8, g, k * 3 + i, 1.0);
        }
    }
    for (0..6) |e| {
        const age = form_fx.float((k + e * 3) % 6);
        const dx = x - r - 4 - form_fx.float(e) * 3 - age * 1.5;
        const dy = y + (form_fx.noise(e, 3) - 0.5) * r + age * age * 0.35;
        canvas.put(dx, dy, if (e % 2 == 0) .pink else .red);
        canvas.put(dx + 1, dy, .red);
    }
}

fn head(canvas: Canvas, x: f64, y: f64, r: f64, k: usize, v: f64) void {
    const stretch = 1 + @min(v, 14) * 0.035;
    const squash = (stretch - 1) * 3;
    form_fx.oval(canvas, x, y, (r + 1) * stretch, r + 1 - squash, .wine, 1.0);
    form_fx.oval(canvas, x + 0.5, y, r * stretch, r - squash, .purple, 1.0);
    form_fx.ragged(canvas, x + 1.5, y, r * 0.72, 0.8, .red, k + 17, 1.0);
    form_fx.oval(canvas, x + 2.5, y, r * 0.5 * stretch, r * 0.45, .pink, 1.0);
    canvas.disc(x + 3.2, y, r * 0.26, .snow, 1.0);
    if (v <= 1) return;
    const bow = r + 3 + v * 0.15;
    var a: f64 = -1.15;
    while (a <= 1.15) : (a += 0.08) {
        const bx = x + @cos(a) * bow * stretch * 0.85 + 1;
        const by = y + @sin(a) * bow;
        canvas.put(bx, by, if (@abs(a) < 0.6) .snow else .pink);
        if (@abs(a) < 0.8) canvas.put(bx - 1, by, .pink);
    }
}

fn shot(canvas: Canvas, x: f64, y: f64, s: f64, k: usize, v: f64) void {
    const r = 10 * s;
    const moons = moons_at(k, s);
    tail(canvas, x, y, r, k, v, s);
    for (tilts) |t| {
        ring_half(
            canvas,
            x,
            y,
            .{ .rx = ring_rx * s, .ry = ring_ry * s, .tilt = t },
            false,
            .wine,
            .purple,
        );
    }
    for (moons, 0..) |m, i| if (m[2] < 0) {
        moon_track(canvas, x, y, k, i, s);
        moon(canvas, x + m[0], y + m[1], m[2], s);
    };
    head(canvas, x, y, r, k, v);
    for (tilts, 0..) |t, i| {
        const edge: palette.Color = if (i == 0) .pink else .red;
        const ring: Ring = .{ .rx = ring_rx * s, .ry = ring_ry * s, .tilt = t };
        ring_half(canvas, x, y, ring, true, edge, .red);
    }
    for (moons, 0..) |m, i| if (m[2] >= 0) {
        moon_track(canvas, x, y, k, i, s);
        moon(canvas, x + m[0], y + m[1], m[2], s);
    };
}

fn pop(canvas: Canvas, x: f64, y: f64, a: usize) void {
    const af = form_fx.float(a);
    switch (a) {
        0 => {
            canvas.disc(x, y, 3.5, .pink, 1.0);
            canvas.disc(x, y, 2.2, .snow, 1.0);
            form_fx.star(canvas, x, y, 7, 5, &.{ .snow, .pink, .red });
        },
        1, 2 => {
            form_fx.loop(canvas, x, y, 3 + af * 2, 3 + af * 2, .pink, 0, 0);
            form_fx.loop(canvas, x, y, 2 + af * 2, 2 + af * 2, .red, 0, 0);
            for (0..6) |q| {
                const qa = form_fx.float(q) * tau / 6 + af;
                canvas.put(x + @cos(qa) * (4 + af * 2.5), y + @sin(qa) * (4 + af * 2.5), .snow);
            }
        },
        3, 4, 5 => form_fx.loop(canvas, x, y, 6 + af * 1.5, 6 + af * 1.5, .purple, 5, af),
        else => {},
    }
}

const throws = [3][3]f64{ .{ -0.9, 6, 3 }, .{ -2.3, 5, 5 }, .{ 0.25, 7, 7 } };

fn fling(canvas: Canvas, k: usize, x: f64, y: f64) void {
    const kf = form_fx.float(k);
    for (throws) |th| {
        const at: usize = @intFromFloat(th[2]);
        const go = @min(kf, th[2]);
        const d = go * th[1];
        const mx = x + @cos(th[0]) * d;
        const my = @min(form_fx.ground - 3, y + @sin(th[0]) * d + 0.25 * go * go);
        if (k >= 1 and k < at) {
            canvas.line(mx - @cos(th[0]) * 6, my - @sin(th[0]) * 6, mx, my, &.{.wine});
            canvas.line(mx - @cos(th[0]) * 3, my - @sin(th[0]) * 3, mx, my, &.{.red});
            moon(canvas, mx, my, 1, 1);
        } else if (k >= at) pop(canvas, mx, my, k - at);
    }
}

fn burst(canvas: Canvas, k: usize, x: f64, y: f64) void {
    const s = form_fx.float(k) - 2;
    const inner: f64 = switch (k) {
        2, 3 => 8 + s * 1.6,
        4, 5 => 12 + s * 3,
        else => 0,
    };
    if (k >= 2 and k < 6) for (0..14) |q| {
        const a = form_fx.float(q) * tau / 14 + 0.2;
        const from = inner + 2;
        form_fx.ray(
            canvas,
            x + @cos(a) * from,
            y + @sin(a) * from,
            a,
            12 + s * 4,
            if (q % 2 == 0) &.{ .snow, .pink, .red } else &.{ .pink, .red },
        );
    };
    switch (k) {
        2, 3 => {
            form_fx.ragged(canvas, x, y, inner + 4, 2.0, .red, k, 1.0);
            form_fx.ragged(canvas, x, y, inner + 2, 1.6, .pink, k + 9, 1.0);
            canvas.disc(x, y, inner, .snow, 1.0);
        },
        4, 5 => {
            form_fx.loop(canvas, x, y, inner + 1, inner + 1, .red, 0, 0);
            form_fx.loop(canvas, x, y, inner, inner, .snow, 0, 0);
            form_fx.loop(canvas, x, y, inner - 1, inner - 1, .snow, 0, 0);
            form_fx.loop(canvas, x, y, inner - 2, inner - 2, .pink, 0, 0);
            if (k == 4) canvas.disc(x, y, 3, .pink, 1.0);
        },
        6 => {
            form_fx.loop(canvas, x, y, 20, 20, .pink, 9, 0);
            form_fx.loop(canvas, x, y, 19, 19, .red, 9, 0.4);
        },
        else => {},
    }
}

pub fn end(cv_in: Canvas, k: usize, x: f64, y: f64) void {
    var canvas = cv_in;
    canvas.remap = null;
    const kf = form_fx.float(k);
    if (k < 2) {
        for (0..12) |q| {
            const a = form_fx.float(q) * tau / 12 + kf * 0.3;
            const d0 = 24 - kf * 8;
            form_fx.ray(
                canvas,
                x + @cos(a) * d0,
                y + @sin(a) * d0 * 0.85,
                a + std.math.pi,
                7,
                &.{ .purple, .red, .pink },
            );
        }
        const tight = 12 - kf * 2;
        for (tilts) |t| {
            ring_half(
                canvas,
                x,
                y,
                .{ .rx = tight, .ry = tight * 0.32, .tilt = t },
                false,
                .pink,
                .red,
            );
        }
        canvas.disc(x, y, 6 - kf * 2.5, .red, 1.0);
        canvas.disc(x, y, 4.5 - kf * 2.5, .snow, 1.0);
        for (tilts) |t| {
            ring_half(
                canvas,
                x,
                y,
                .{ .rx = tight, .ry = tight * 0.32, .tilt = t },
                true,
                .snow,
                .pink,
            );
        }
        moon(canvas, x + tight - 1, y - 3, 1, 1);
        moon(canvas, x - tight + 1, y + 2, 1, 1);
        moon(canvas, x + 2, y + 4, 1, 1);
        return;
    }
    if (k > 6 and k < 24) {
        const cool = @max(0.0, kf - 12) * 0.7;
        form_fx.oval(canvas, x, form_fx.ground - 1, 17 - cool, 3 - cool * 0.15, .wine, 1.0);
        if (k < 18) form_fx.oval(canvas, x, form_fx.ground - 1, 9 - cool, 1.6, .ink, 1.0);
    }
    if (k < 10) for (tilts, 0..) |t, i| {
        const g: palette.Color = if (k < 5) (if (i == 0) .pink else .red) else .purple;
        const ring: Ring = .{
            .rx = 12 + kf * 5,
            .ry = 3.8 + kf * 1.6,
            .tilt = t,
            .dash = if (k > 4) 3 else 0,
            .turn = kf,
        };
        ring_half(canvas, x, y, ring, false, g, g);
        ring_half(canvas, x, y, ring, true, g, g);
    };
    burst(canvas, k, x, y);
    fling(canvas, k, x, y);
    if (k >= 3 and k < 18) {
        const s = kf - 3;
        form_fx.loop(
            canvas,
            x,
            form_fx.ground - 2,
            12 + s * 7,
            3 + s * 1.6,
            if (k < 7) .snow else .pink,
            if (k > 8) 11 else 0,
            0,
        );
        if (k >= 5) form_fx.loop(
            canvas,
            x,
            form_fx.ground - 2,
            6 + (s - 2) * 5,
            2 + (s - 2) * 1.1,
            .purple,
            9,
            s,
        );
        sparks(canvas, x, y, s, 22, 41);
    }
}

fn sparks(canvas: Canvas, x: f64, y: f64, kf: f64, n: usize, seed: usize) void {
    for (0..n) |e| {
        const a = -std.math.pi * (0.05 + 0.9 * form_fx.noise(e, seed));
        const v = 2 + form_fx.noise(seed, e) * 2.2;
        const ex = x + @cos(a) * v * kf * 1.4;
        const ey = y + @sin(a) * v * kf + 0.25 * kf * kf;
        if (ey > form_fx.ground) continue;
        const g: palette.Color = switch (e % 3) {
            0 => .snow,
            1 => .pink,
            else => .red,
        };
        canvas.put(ex, ey, g);
        if (kf < 4) canvas.put(ex - @cos(a), ey - @sin(a), g);
    }
}

pub fn fly(cv_in: Canvas, k: usize, x: f64, y: f64, v: f64) void {
    var canvas = cv_in;
    canvas.remap = null;
    shot(canvas, x, y, 1, k, v);
}

pub fn swell(cv_in: Canvas, k: usize, x: f64, y: f64) void {
    var canvas = cv_in;
    canvas.remap = null;
    const kf = form_fx.float(k);
    const s = 0.45 + kf * 0.17;
    for (0..8) |q| {
        const a = form_fx.float(q) * tau / 8 + kf * 0.25;
        form_fx.ray(
            canvas,
            x,
            y,
            a,
            9 * s + 8 + form_fx.float(q % 2) * 6,
            &.{ .snow, .pink, .red },
        );
    }
    form_fx.loop(canvas, x, y, 14 * s + 4, 14 * s + 4, .red, if (k > 0) 8 else 0, 0);
    shot(canvas, x, y, s, k, 0);
}

test "the moons stay on their rings, front and back by depth" {
    const moons = moons_at(5, 1);
    for (moons, 0..) |m, i| {
        const t = tilts[i % 2];
        const u = m[0] * @cos(t) + m[1] * @sin(t);
        const w = -m[0] * @sin(t) + m[1] * @cos(t);
        const on_ring = (u * u) / (ring_rx * ring_rx) + (w * w) / (ring_ry * ring_ry);
        try std.testing.expectApproxEqAbs(@as(f64, 1), on_ring, 1e-6);
        try std.testing.expectEqual(w >= 0, m[2] >= 0);
    }
}
