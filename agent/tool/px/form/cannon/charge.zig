//! the cannon's charge frames

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const cannon = @import("../cannon.zig");

pub fn frame(
    canvas: Canvas,
    t: usize,
    c: usize,
    stage: usize,
    x: f64,
    y: f64,
    bx: f64,
    gy: f64,
) void {
    const cs = form_fx.float(c - cannon.reach[stage]);
    switch (stage) {
        0 => {
            if (c >= 3) {
                if (t % 2 == 0) canvas.put(x, y, .snow);
                form_fx.converge(canvas, t, 3, 6, 9, x, y, 0, &.{.sky}, 1);
            }
        },
        1 => {
            form_fx.converge(canvas, t, 8, 7, 18, x, y, 3, &.{ .sky, .snow, .sky }, 2);
            canvas.disc(x, y, 1.3, .sky, 1.0);
            canvas.put(x, y, .snow);
        },
        2 => {
            form_fx.converge(canvas, t, 5, 8, 22, x, y, 1, &.{ .orange, .sand }, 3);
            form_fx.converge(canvas, t + 3, 5, 8, 18, x, y, 0, &.{ .sand, .snow }, 4);
            for (0..9) |e| {
                const climb = @mod(
                    form_fx.float(t) * (1.2 + form_fx.noise(e, 21)) + form_fx.noise(e, 22) * 26,
                    26,
                );
                const ex = bx - 9 + form_fx.noise(e, 23) * 18 + @sin(
                    form_fx.float(t) * 0.5 + form_fx.float(e),
                ) * 1.2;
                canvas.put(
                    ex,
                    gy - 2 - climb,
                    color: {
                        if (climb < 8) break :color .sand;
                        if (climb < 17) break :color .orange;
                        break :color .red;
                    },
                );
            }
            const pulse = form_fx.float(t % 6) / 6.0;
            form_fx.loop(canvas, bx, gy, 8 + pulse * 4, 2.2 + pulse, .orange, 0, 0);
            if (t % 3 == 0) form_fx.ray(
                canvas,
                x,
                y,
                -std.math.pi / 2.0 + (form_fx.noise(t, 31) - 0.5) * 2,
                6,
                &.{ .sand, .orange },
            );
            const grow = @min(1.4, cs * 0.06);
            const r: f64 = (if (t % 4 < 2) @as(f64, 3.4) else 2.8) + grow;
            form_fx.ragged(canvas, x, y, r + 1.2, 0.8, .red, t, 1.0);
            form_fx.orb(canvas, x, y, r, &.{ .orange, .sand, .snow }, 0.6);
        },
        3 => {
            wind(
                canvas,
                t,
                x,
                y,
                6 + @as(usize, @intFromFloat(@min(8.0, cs * 0.25))),
                40,
                &.{ .peach, .pink, .purple },
                11,
            );
            for (0..5) |p| {
                const lift = @mod(form_fx.float(t) * 0.7 + form_fx.noise(p, 13) * 8, 8);
                const color: palette.Color = if (p % 2 == 0) .rust else .wine;
                canvas.put(bx - 12 + form_fx.noise(p, 14) * 26, gy - lift, color);
            }
            for (0..2) |o| {
                for (0..4) |j| {
                    const a = form_fx.float(
                        t,
                    ) * 0.75 - form_fx.float(j) * 0.32 + form_fx.float(o) * std.math.pi;
                    const ox = x - 2 + @cos(a) * 10;
                    const oy = y + @sin(a) * 4.5;
                    if (j == 0) {
                        form_fx.orb(canvas, ox, oy, 1.8, &.{ .pink, .peach, .snow }, 0);
                    } else canvas.put(ox, oy, switch (j) {
                        1 => .peach,
                        2 => .pink,
                        else => .purple,
                    });
                }
            }
            form_fx.converge(canvas, t, 6, 9, 27, x, y, 1, &.{ .pink, .peach }, 5);
            form_fx.converge(canvas, t + 4, 6, 9, 22, x, y, 0, &.{ .peach, .snow }, 6);
            if (t % 2 == 0) bolt(
                canvas,
                x,
                y,
                x + (form_fx.noise(t, 1) - 0.5) * 30,
                y + 4 + form_fx.noise(t, 2) * 10,
                t,
                &.{ .peach, .snow },
            );
            if (t % 4 == 1) bolt(
                canvas,
                x,
                y,
                bx + (form_fx.noise(t, 8) - 0.5) * 24,
                gy,
                t + 5,
                &.{ .pink, .snow },
            );
            const pulse = form_fx.float(t % 6) / 6.0;
            form_fx.loop(canvas, bx, gy, 10 + pulse * 5, 2.8 + pulse, .pink, 0, 0);
            form_fx.loop(
                canvas,
                bx,
                gy,
                7 + pulse * 3,
                2 + pulse * 0.6,
                .purple,
                6,
                form_fx.float(t) * 0.2,
            );
            const grow = @min(3.0, cs * 0.1);
            const r = (if (t % 4 < 2) @as(f64, 4.6) else 4.0) + grow;
            form_fx.ragged(canvas, x, y, r + 1.4, 1.0, .purple, t, 1.0);
            form_fx.orb(canvas, x, y, r, &.{ .purple, .pink, .peach, .snow }, 0.6);
        },
        else => {
            form_fx.loop(canvas, bx, gy - 12, 22, 17, .sky, 9, form_fx.float(t) * 0.12);
            form_fx.loop(canvas, bx, gy - 12, 26, 20, .navy, 13, -form_fx.float(t) * 0.08);
            for (0..14) |s| {
                const sx = bx - 18 + form_fx.float(s) * 2.8 + (form_fx.noise(s, 9) - 0.5) * 2;
                const len = 3 + form_fx.noise(s, 2) * 6;
                const climb = @mod(
                    form_fx.float(t) * (2.4 + form_fx.noise(s, 4)) + form_fx.noise(s, 7) * 40,
                    40,
                );
                const sy = gy - climb;
                const g = cannon.prism[(s + t / 2) % cannon.prism.len];
                var d: f64 = 0;
                while (d < len) : (d += 1) canvas.put(sx, sy - d, if (d == 0) .snow else g);
            }
            wind(canvas, t, x, y, 12, 56, &.{ .snow, .sky, .blue }, 17);
            for (0..8) |r| {
                const a = form_fx.float(r) * std.math.tau / 8 + form_fx.float(t) * 0.18;
                const len: f64 = if (r % 2 == 0) @as(f64, 11) else 6;
                form_fx.ray(
                    canvas,
                    x + @cos(a) * 4,
                    y + @sin(a) * 4,
                    a,
                    len,
                    if (r % 2 == 0) &.{ .snow, .sky, .blue } else &.{ .peach, .clear },
                );
            }
            form_fx.converge(canvas, t, 12, 8, 34, x, y, 2, &.{ .sky, .peach, .sand, .lime }, 7);
            if (t % 2 == 0) {
                const side: f64 = if (t % 4 == 0) -1 else 1;
                bolt(
                    canvas,
                    bx + side * (10 + form_fx.noise(t, 5) * 8),
                    gy,
                    x,
                    y,
                    t,
                    &.{ .sky, .snow },
                );
            }
            const pulse = form_fx.float(t % 4) / 4.0;
            form_fx.loop(canvas, bx, gy, 13 + pulse * 6, 3.4 + pulse, .snow, 0, 0);
            form_fx.loop(
                canvas,
                bx,
                gy,
                9 + pulse * 3,
                2.4,
                cannon.prism[t % cannon.prism.len],
                5,
                form_fx.float(t) * 0.3,
            );
            const grow = @min(4.0, cs * 0.16);
            const r = (if (t % 2 == 0) @as(f64, 6.2) else 5.4) + grow;
            form_fx.ragged(canvas, x, y, r + 1.6, 1.0, .navy, t, 1.0);
            form_fx.orb(canvas, x, y, r, &.{ .blue, .sky, .snow, .snow }, 0.8);
            canvas.put(x + 2, y - 1, .snow);
        },
    }
    for (cannon.reach[1..], 1..) |r, s| {
        if (s > stage or c < r or c - r > 6) continue;
        const k = form_fx.float(c - r);
        const ramp = cannon.ramps[s];
        const big = 2.5 + form_fx.float(s) * (if (s >= 2) @as(f64, 2.4) else 1.6);
        form_fx.loop(
            canvas,
            x,
            y,
            3 + k * big,
            2 + k * big * 0.75,
            if (k < 1) .snow else ramp[2],
            if (k >= 3) 5 else 0,
            0,
        );
        if (k < 3) form_fx.loop(
            canvas,
            x,
            y,
            2 + k * big * 0.7,
            1.5 + k * big * 0.5,
            ramp[3],
            0,
            0,
        );
        if (k < 2) {
            const w = 5 + form_fx.float(s) * 4 - k * 3;
            form_fx.star(canvas, x, y, w, w * 0.7, &.{ .snow, .snow, ramp[2] });
        }
        if (s >= 3 and k >= 1) {
            form_fx.loop(
                canvas,
                bx,
                gy,
                6 + k * form_fx.float(s) * 3,
                2 + k * form_fx.float(s) * 0.7,
                if (k < 3) .snow else ramp[2],
                if (k > 3) 7 else 0,
                0,
            );
        }
    }
}

pub fn wind(
    canvas: Canvas,
    t: usize,
    x: f64,
    y: f64,
    n: usize,
    r0: f64,
    colors: []const palette.Color,
    seed: usize,
) void {
    for (0..n) |p| {
        const life: usize = 7;
        const shifted = t + p * life / n;
        const age = shifted % life;
        const round = shifted / life;
        const a = form_fx.noise(p + seed * 31, round) * std.math.tau;
        const r = r0 * (1 - form_fx.float(age) / form_fx.float(life)) + 3;
        const len = 3 + r * 0.12;
        const ax = x + @cos(a) * r;
        const ay = y + @sin(a) * r * 0.75;
        const bx = x + @cos(a) * (r + len);
        const by = y + @sin(a) * (r + len) * 0.75;
        const pick = (p + round) % colors.len;
        canvas.line(ax, ay, bx, by, colors[pick .. pick + 1]);
    }
}

fn bolt(
    canvas: Canvas,
    ax: f64,
    ay: f64,
    bx: f64,
    by: f64,
    t: usize,
    colors: []const palette.Color,
) void {
    const n: usize = 5;
    var px = ax;
    var py = ay;
    for (1..n + 1) |i| {
        const u = form_fx.float(i) / form_fx.float(n);
        const jitter = if (i == n) 0 else (form_fx.noise(i, t) - 0.5) * 6;
        const qx = ax + (bx - ax) * u + jitter;
        const qy = ay + (by - ay) * u + (form_fx.noise(t, i) - 0.5) * 3;
        canvas.line(px, py, qx, qy, colors[i % colors.len .. i % colors.len + 1]);
        px = qx;
        py = qy;
    }
}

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

pub fn flash_of(stage: usize, t: usize, c: usize, x: f64, y: f64) ?form_fx.Tint {
    if (stage > 0 and c - cannon.reach[stage] < 2) return .{ .solid = .snow, .x = x, .y = y };
    return switch (stage) {
        0 => null,
        1 => if (t % 4 < 2) .{
            .ramp = &.{ .navy, .blue, .sky, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 4.5,
        } else null,
        2 => if (t % 2 == 0) .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .x = x,
            .y = y,
            .radius = 99,
        } else .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 5,
        },
        3 => if (t % 2 == 0) .{
            .ramp = &.{ .purple, .pink, .peach, .snow },
            .shift = 1,
            .x = x,
            .y = y,
            .radius = 99,
        } else .{
            .ramp = &.{ .purple, .pink, .peach, .snow },
            .shift = 2,
            .x = x,
            .y = y,
            .radius = 7,
        },
        else => switch (t % 3) {
            0 => .{ .solid = .snow, .x = x, .y = y },
            1 => .{
                .ramp = &.{ .navy, .blue, .sky, .snow },
                .shift = 1,
                .x = x,
                .y = y,
                .radius = 99,
            },
            else => .{
                .ramp = &.{ .navy, .blue, .sky, .snow },
                .shift = 2,
                .x = x,
                .y = y,
                .radius = 9,
            },
        },
    };
}
