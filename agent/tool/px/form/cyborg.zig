//! the cyborg form's strip frames: ram, hover, rail and saber

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");

const dummy_top = Canvas.ground_y - 11;

fn in_set(value: usize, comptime set: []const usize) bool {
    return std.mem.indexOfScalar(usize, set, value) != null;
}

pub fn ram(env: Env) ![]Canvas {
    const rig = try env.rig("ram", Env.cyborg_spec);
    const dx = [_]f64{ 0, 3, 12, 24, 27, 30, 38, 48, 58, 62 };
    const dy = [_]f64{ 0, 0, 0, 0, 0, -2, -5, -9, -11, -11 };
    const lengths = [_]f64{ 5, 9, 10 };
    const out = try env.arena.alloc(Canvas, 10);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(1);
        const cx = 22 + dx[i];
        const gy = Canvas.ground_y + dy[i];
        const hit = in_set(i, &.{ 3, 4 });
        const dummy_dx: f64 = if (i < 3) 0 else 3;
        const behind = dy[i] < 0;
        if (behind) try rig.put(env.arena, c.*, i, cx, gy, .{});
        try c.dummy(env.arena, 55 + dummy_dx, dummy_top, .{ .flash = hit });
        if (!behind) {
            c.shadow(cx, gy + 1);
            try rig.put(env.arena, c.*, i, cx, gy, .{});
        }
        if (in_set(i, &.{ 1, 2, 3 })) c.jet(cx - 6, gy - 16, -1, 0.1, lengths[i - 1], 2.4);
        if (in_set(i, &.{ 5, 6, 7 })) c.jet(cx - 6, gy - 15, -1, 0.55, lengths[i - 5], 2.4);
        if (i == 1) for (0..3) |k| c.disc(cx - 8 - form_fx.float(k) * 3, gy - 1, 1.2, .peach, 0.7);
        if (i == 3) c.spark(54, Canvas.ground_y - 8, 2);
        if (i == 4) c.spark(55, Canvas.ground_y - 7, 1);
    }
    return out;
}

pub fn hover(env: Env) ![]Canvas {
    const rig = try env.rig("hover", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, 8);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(2);
        const pond = Canvas.ground_y - 6;
        for (pond..c.h) |y| for (0..c.w) |x| {
            c.set(x, y, if ((y + x / 9) % 7 != 0) .blue else .sky);
        };
        var y: usize = pond;
        while (y < c.h) : (y += 3) for (0..c.w) |x| {
            if ((x + i * 6 + y * 5) % 24 < 5) {
                c.set(x, y, if (y % 2 != 0) .sky else .snow);
            }
        };
        for (0..c.w) |x| c.set(x, pond, .sky);
        const cx = 54;
        const gy: f64 = Canvas.ground_y - 4 + (if (i % 2 == 1) @as(f64, -1) else 0);
        try rig.put(env.arena, c.*, i, cx, gy, .{});
        for ([_]f64{ -4, 3 }) |ox| {
            c.disc(cx + ox, Canvas.ground_y - 1, 1.3, .sand, 1.0);
            c.put(cx + ox, Canvas.ground_y, .orange);
        }
        c.ring(cx - 1, Canvas.ground_y + 3, 8 + form_fx.float(i % 4) * 2, .snow, 0.6);
    }
    return out;
}

pub fn rail(env: Env) ![]Canvas {
    const rig = try env.rig("rail", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, 8);
    const x0: f64 = 20;
    const x1: f64 = 68;
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(3);
        if (i >= 1 and i <= 3) {
            c.ring(x1, Canvas.ground_y - 1, 7, .sand, 1.0);
            c.ring(x1, Canvas.ground_y - 1, 4, .snow, 0.6);
        }
        if (i == 4) c.ring(x1, Canvas.ground_y - 1, 9, .snow, 0.5);
        if (i == 0 or i == 1) {
            c.shadow(x0, Canvas.ground_y + 1);
            try rig.put(env.arena, c.*, i, x0, Canvas.ground_y, .{});
            if (i == 1) {
                const neck = rig.mark("neck", i, x0, Canvas.ground_y);
                c.spark(neck.x + 3, neck.y - 3, 2);
            }
        } else if (i == 2) {
            try rig.put(env.arena, c.*, i, x0 + 3, Canvas.ground_y, .{ .keep = 0.45 });
            var x: usize = 26;
            while (x < 64) : (x += 1) {
                if (x % 3 == 0) continue;
                c.put(form_fx.float(x), Canvas.ground_y - 14, .snow);
                if (x % 2 != 0) c.put(form_fx.float(x), Canvas.ground_y - 15, .pink);
            }
        } else {
            c.shadow(x1, Canvas.ground_y + 1);
            try rig.put(
                env.arena,
                c.*,
                i,
                x1,
                Canvas.ground_y,
                .{ .recolor = if (i == 3) .snow else null },
            );
            if (i == 3) {
                c.spark(x1 + 4, Canvas.ground_y - 14, 3);
                for (0..4) |k| c.put(x1 - 6 - form_fx.float(k), Canvas.ground_y - 14, .snow);
            }
        }
    }
    return out;
}

pub fn saber(env: Env) ![]Canvas {
    const rig = try env.rig("saber", Env.cyborg_spec);
    const dx = [_]f64{ 0, 0, 2, 2, 3, 6, 6, 10, 10, 10 };
    const push = [_]f64{ 0, 0, 0, 0, 0, 0, 0, 2, 3, 3 };
    const angle = [_]f64{ 0, -78, 4, 18, 196, -28, 188, 8, 8, 0 };
    const out = try env.arena.alloc(Canvas, 10);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(4);
        const cx = 36 + dx[i];
        const gy: f64 = Canvas.ground_y;
        const struck = in_set(i, &.{ 2, 3, 5, 7, 8 });
        const nudge: f64 = if (in_set(i, &.{ 2, 5 })) 1 else 0;
        try c.dummy(env.arena, 62 + push[i] + nudge, dummy_top, .{ .flash = struck });
        c.shadow(cx, gy + 1);
        try rig.put(env.arena, c.*, i, cx, gy, .{});
        const fist = rig.mark("fist", i, cx, gy);
        if (i >= 1 and i <= 8) {
            const length: f64 = if (i == 7 or i == 8) 19 else 14;
            const sweep: ?[2]f64 = switch (i) {
                2 => .{ -78, 4 },
                3 => .{ 4, 18 },
                5 => .{ 196, 332 },
                else => null,
            };
            if (sweep) |range| {
                const n = 14;
                for (0..n + 1) |k| {
                    const sweep_angle = range[0] + (range[1] - range[0]) * form_fx.float(k) / n;
                    const bands = [2]struct { f64, palette.Color }{
                        .{ length - 1, .pink },
                        .{ length - 3, .purple },
                    };
                    for (bands) |band| {
                        const end = Canvas.tip(fist.x, fist.y, sweep_angle, band[0]);
                        if (k % 2 == 0 or band[0] == length - 1) c.put(end[0], end[1], band[1]);
                    }
                }
            }
            if (i == 7 or i == 8) for (0..4) |k| c.put(
                fist.x - 6 - form_fx.float(k) * 3,
                fist.y,
                .pink,
            );
            c.beam(fist.x, fist.y, angle[i], length, struck);
        }
        if (i == 2 or i == 5) c.spark(60, Canvas.ground_y - 8, 1);
        if (i == 7) c.spark(61, Canvas.ground_y - 8, 3);
    }
    return out;
}

pub fn cannon(env: Env) ![]Canvas {
    const rig = try env.rig("cannon", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, 8);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(5);
        const cx: f64 = 24;
        const gy: f64 = Canvas.ground_y;
        try c.dummy(env.arena, 66, dummy_top, .{ .flash = i == 5 or i == 6 });
        try c.dummy(env.arena, 92, dummy_top, .{ .flash = i == 6 });
        c.shadow(cx, gy + 1);
        try rig.put(env.arena, c.*, i, cx, gy, .{});
        const fist = rig.mark("fist", i, cx, gy);
        const muzzle = Canvas.tip(fist.x, fist.y, fist.angle, 4);
        const mx = muzzle[0];
        const my = muzzle[1];
        if (i == 2) c.disc(mx, my, 1.0, .sand, 1.0);
        if (i == 3) {
            c.disc(mx + 1, my, 2.4, .sand, 1.0);
            c.disc(mx + 1, my, 1.2, .snow, 1.0);
            c.spark(mx + 5, my, 2);
            for (0..3) |k| {
                const rise = form_fx.float(k) * 2;
                c.disc(
                    fist.x - 2 + rise,
                    fist.y - 6 - rise,
                    1.3 + form_fx.float(k) * 0.3,
                    .snow,
                    0.8,
                );
            }
        }
        const bolt: ?f64 = switch (i) {
            4 => 46,
            5 => 74,
            6 => 104,
            else => null,
        };
        if (bolt) |hx| {
            c.line(hx - 18, my, hx, my, &.{ .orange, .snow, .orange });
            for (0..6) |k| if (k % 2 == 0) c.put(hx - 18 - form_fx.float(k) * 2, my, .sand);
            c.disc(hx + 1, my, 1.6, .snow, 1.0);
            c.put(hx + 3, my, .sand);
        }
        if (i == 4 or i == 5) {
            for (0..3) |k| {
                const rise = form_fx.float(k) * 3 + form_fx.float(i - 4) * 2;
                const kf = form_fx.float(k);
                c.disc(fist.x + 1 + kf, fist.y - 8 - rise, 1.4 + 0.3 * kf, .snow, 0.7);
            }
        }
        if (i == 7) for (0..3) |k| {
            const kf = form_fx.float(k);
            c.disc(fist.x - kf, fist.y - 8 - kf * 2, 1.2, .sky, 0.6);
        };
    }
    return out;
}

pub fn punch(env: Env) ![]Canvas {
    const rig = try env.rig("punch", Env.cyborg_spec);
    const dx = [_]f64{ 0, 0, 1, 0, 14, 20, 21, 21, 21, 20 };
    const dxs = [_]f64{ 0, 0, 0, 0, 0, 4, 12, 20, 24, 26 };
    const shakes = [_]f64{ 0, 0, 1, -1 };
    const out = try env.arena.alloc(Canvas, 10);
    for (out, 0..) |*c, i| {
        c.* = try env.canvas(6);
        const shake: f64 = if (i < 4) shakes[i] else 0;
        const cx = 34 + dx[i] + shake;
        const gy: f64 = Canvas.ground_y;
        try c.dummy(env.arena, 64 + dxs[i], dummy_top, .{ .flash = i == 5 or i == 6 });
        c.shadow(cx, gy + 1);
        try rig.put(env.arena, c.*, i, cx, gy, .{});
        const fist = rig.mark("fist", i, cx, gy);
        const x = fist.x;
        const y = fist.y;
        if (i >= 1 and i <= 3) {
            const radii = [_]f64{ 2, 4, 6 };
            const r = radii[i - 1];
            c.ring(x, y + 1, r, .orange, 1.0);
            if (i >= 2) c.ring(x, y + 1, r - 2, .sand, 0.7);
            for (0..i * 3) |k| {
                const angle = form_fx.float(k) * 2.3 + form_fx.float(i);
                const px = x + @cos(angle) * (r + 2);
                const py = y + 1 + @sin(angle) * (r + 2) * 0.7;
                c.put(px, py, if (k % 2 == 1) .snow else .red);
            }
            c.disc(x, y + 1, 1.2 + 0.6 * form_fx.float(i), if (i < 3) .sand else .snow, 1.0);
        }
        if (i == 4) {
            c.line(x - 10, y, x + 1, y, &.{ .red, .sand, .red });
            c.disc(x + 1, y, 2.2, .snow, 1.0);
        }
        if (i >= 5 and i <= 7) {
            const rx = 62 + @floor(dxs[i] / 2);
            const radii = [_]f64{ 5, 11, 16 };
            const r = radii[i - 5];
            c.ring(rx, Canvas.ground_y - 6, r, .snow, 1.0);
            c.ring(rx, Canvas.ground_y - 6, r - 2, .pink, 0.8);
            c.ring(rx, Canvas.ground_y - 6, r - 4, .orange, 0.6);
            if (i == 5) c.spark(rx, Canvas.ground_y - 6, 4);
        }
        if (i == 8 or i == 9) {
            for (0..3) |k| {
                const rise = form_fx.float(k) * 2 + form_fx.float(i - 8) * 2;
                c.disc(x - 2 + form_fx.float(k) * 2, y - 7 - rise, 1.4, .snow, 0.7);
            }
        }
    }
    return out;
}

pub const strips = [_]FormStrip{
    .{ .name = "ram", .frames = 10, .make = ram },
    .{ .name = "hover", .frames = 10, .make = hover, .cycle = true },
    .{ .name = "rail", .frames = 10, .make = rail },
    .{ .name = "saber", .frames = 10, .make = saber },
    .{ .name = "cannon", .frames = 10, .make = cannon },
    .{ .name = "punch", .frames = 10, .make = punch },
};
