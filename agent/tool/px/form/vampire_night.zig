//! the vampire night strip with its blend frames

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const form_fx = @import("fx.zig");
const Rig = @import("Rig.zig");
const art = @import("art");

pub const width = 112;
pub const blend_width = 48;
pub const height = 56;
pub const frames = 12;
pub const blend_frames = 8;

const ground: f64 = 50;
const dummy_top = ground - 11;

pub const Look = enum { cold, dusk };

const pulse = [_]f64{ 0.3, 0.5, 0.7, 0.5 };

fn lerp(a: f64, b: f64, t: f64) f64 {
    return a + (b - a) * t;
}

pub fn dusk_keep(night: f64) f64 {
    if (!(night > 0)) return 0;
    return @min(night, 1);
}

pub fn dusk_shows(x: f64, y: f64, night: f64) bool {
    return Canvas.keep_at(x, y, dusk_keep(night));
}

fn eye_at(rig: Rig, frame: usize, cx: f64) [2]f64 {
    const ox: f64 = @floatFromInt(art.Grid.half_even(cx - rig.spec.center));
    const oy: f64 = @floatFromInt(art.Grid.half_even(ground - rig.spec.ground));
    for (rig.frames[frame], 0..) |row, y| for (row, 0..) |index, x| {
        if (index == @backingInt(
            palette.Color.orange,
        )) return .{ ox + form_fx.float(x), oy + form_fx.float(y) };
    };
    return .{ cx, ground - 36 };
}

fn red_eye(c: Canvas, at: [2]f64, p: f64) void {
    c.disc(at[0] - 0.5, at[1], 2.4, .red, 0.2 + p * 0.25);
}

fn red_eye_top(c: Canvas, at: [2]f64) void {
    c.put(at[0], at[1], .pink);
    c.put(at[0] - 1, at[1], .red);
    c.put(at[0] + 1, at[1] - 1, .red);
}

fn rig_of(env: Env, look: Look, part: []const u8) !Rig {
    const name = try std.fmt.allocPrint(env.arena, "vampire_{t}_{s}", .{ look, part });
    return env.rig(name, Env.vampire_spec);
}

fn cloud_colors(look: Look) [3]palette.Color {
    return switch (look) {
        .cold => .{ .navy, .ink, .ink },
        .dusk => .{ .purple, .ink, .navy },
    };
}

fn dark_cloud(
    c: Canvas,
    cx: f64,
    cy: f64,
    w: f64,
    h: f64,
    keep: f64,
    i: usize,
    g: [3]palette.Color,
) void {
    const y0: i64 = @intFromFloat(@trunc(cy - h));
    const x0: i64 = @intFromFloat(@trunc(cx - w));
    var y = y0;
    while (y < y0 + @as(i64, @intFromFloat(h * 2)) + 2) : (y += 1) {
        var x = x0;
        while (x < x0 + @as(i64, @intFromFloat(w * 2)) + 2) : (x += 1) {
            const xf: f64 = @floatFromInt(x);
            const yf: f64 = @floatFromInt(y);
            const ex = (xf - cx) / w;
            const ey = (yf - cy) / h;
            var e = ex * ex + ey * ey;
            e += 0.18 * @sin(xf * 0.9 + form_fx.float(i)) * @cos(yf * 1.3 + form_fx.float(i) * 2);
            if (e > 1) continue;
            const color = color: {
                if (e < 0.3) break :color g[0];
                if (e < 0.7) break :color g[1];
                break :color g[2];
            };
            if (e > 0.6 and !Canvas.keep_at(xf, yf, 0.8 - 0.3 * e)) continue;
            if (keep < 1.0 and !Canvas.keep_at(xf + 1, yf + 2, keep)) continue;
            c.put(xf, yf, color);
        }
    }
}

fn ribbon(c: Canvas, x0: f64, x1: f64, y: f64, phase: f64, thick: f64) void {
    const n: usize = 28;
    for (0..n) |k| {
        const t = form_fx.float(k) / form_fx.float(n - 1);
        const yy = y + @sin(t * 9 + phase) * 2.2;
        c.disc(lerp(x0, x1, t), yy, 0.8 + (1 - @abs(t - 0.5) * 2) * thick, .red, 1.0);
    }
}

fn eyes_pair(c: Canvas, x: f64, y: f64) void {
    c.disc(x, y, 1.3, .red, 1.0);
    c.disc(x + 4, y, 1.3, .red, 1.0);
    c.put(x, y, .snow);
    c.put(x + 4, y, .snow);
}

const Step = struct { body_x: ?f64, keep: f64, cloud: ?[4]f64 };
const mist_plan = [_]Step{
    .{ .body_x = 20, .keep = 1.0, .cloud = null },
    .{ .body_x = 20, .keep = 0.65, .cloud = .{ 20, 7, 3, 0.7 } },
    .{ .body_x = 21, .keep = 0.25, .cloud = .{ 22, 10, 6, 0.9 } },
    .{ .body_x = null, .keep = 0, .cloud = .{ 38, 13, 8, 1.0 } },
    .{ .body_x = null, .keep = 0, .cloud = .{ 58, 13, 8, 1.0 } },
    .{ .body_x = 80, .keep = 0.35, .cloud = .{ 78, 11, 7, 0.9 } },
    .{ .body_x = 82, .keep = 0.8, .cloud = .{ 82, 8, 3, 0.7 } },
    .{ .body_x = 82, .keep = 1.0, .cloud = null },
};

pub fn look_strip(env: Env, look: Look) ![]Canvas {
    const idle = try rig_of(env, look, "idle");
    const mist = try rig_of(env, look, "mist");
    const colors = cloud_colors(look);
    const out = try env.arena.alloc(Canvas, frames);
    for (out[0..4], 0..) |*c, i| {
        c.* = try env.canvas(7);
        try c.dummy(env.arena, 50, dummy_top, .{});
        const frame: usize = if (i >= 2) 1 else 0;
        const at = eye_at(idle, frame, 20);
        red_eye(c.*, at, pulse[i]);
        c.shadow(20, ground + 1);
        try idle.put(env.arena, c.*, frame, 20, ground, .{});
        red_eye_top(c.*, at);
    }
    for (out[4..], mist_plan, 0..) |*c, step, i| {
        c.* = try env.canvas(7);
        try c.dummy(env.arena, 50, dummy_top, .{});
        if (step.body_x) |bx| {
            const at = eye_at(mist, i, bx);
            if (step.keep > 0.7) {
                c.shadow(bx, ground + 1);
                red_eye(c.*, at, 0.5);
            }
            try mist.put(env.arena, c.*, i, bx, ground, .{ .keep = step.keep });
            if (step.keep > 0.3) red_eye_top(c.*, at);
        }
        const cloud = step.cloud orelse continue;
        const cx = cloud[0];
        const len = cloud[1] * 2.0;
        const rx = cloud[1] * 1.5;
        const ry = @max(2.5, cloud[2] * 0.55);
        dark_cloud(c.*, cx, ground - 4, rx, ry, cloud[3], i + 5, colors);
        if (cloud[1] > 9) {
            ribbon(c.*, cx - len * 1.2, cx + len * 0.9, ground - 8, form_fx.float(i) * 1.3, 0.5);
            eyes_pair(c.*, cx + cloud[1] * 0.7, ground - 6);
            c.line(
                cx - len * 1.2 - 8,
                ground - 8,
                cx - len * 1.2 + 2,
                ground - 8,
                &.{ .red, .pink },
            );
        }
        if (i >= 3 and i <= 5) try c.dummy(env.arena, 50, dummy_top, .{});
    }
    return out;
}

pub fn blend_frame(env: Env, night: f64, i: usize) !Canvas {
    const cold = try rig_of(env, .cold, "idle");
    const dusk = try rig_of(env, .dusk, "idle");
    const c = try env.canvas(7);
    const frame: usize = (i / 3) % 2;
    const at = eye_at(cold, frame, 24);
    red_eye(c, at, pulse[(i / 2) % 4]);
    c.shadow(24, ground + 1);
    try cold.put(env.arena, c, frame, 24, ground, .{});
    const keep = dusk_keep(night);
    if (keep > 0) try dusk.put(env.arena, c, frame, 24, ground, .{ .keep = keep });
    red_eye_top(c, at);
    return c;
}

pub fn blend(env: Env, night: f64, from: usize) ![]Canvas {
    const out = try env.arena.alloc(Canvas, blend_frames);
    for (out, 0..) |*c, k| c.* = try blend_frame(env, night, from + k);
    return out;
}

test "the dither shows exactly as many cells of a 4x4 block as the level says" {
    for (0..17) |level| {
        const night = form_fx.float(level) / 16.0;
        var shown: usize = 0;
        for (0..4) |y| for (0..4) |x| {
            if (dusk_shows(form_fx.float(x), form_fx.float(y), night)) shown += 1;
        };
        try std.testing.expectEqual(level, shown);
    }
}

test "every level keeps the cells of the level below: the blend only adds dusk" {
    for (0..16) |level| {
        const low = form_fx.float(level) / 16.0;
        const high = form_fx.float(level + 1) / 16.0;
        for (0..4) |y| for (0..4) |x| {
            const at = .{ form_fx.float(x), form_fx.float(y) };
            if (!dusk_shows(at[0], at[1], low)) continue;
            try std.testing.expect(dusk_shows(at[0], at[1], high));
        };
    }
}

test "the factor is clamped: nothing below 0 or past 1, never a bad value" {
    const bad = [_]f64{ -1, -0.0, std.math.nan(f64), -std.math.inf(f64) };
    for (bad) |night| try std.testing.expectEqual(@as(f64, 0), dusk_keep(night));
    for ([_]f64{ 1, 1.5, std.math.inf(f64) }) |night| {
        try std.testing.expectEqual(@as(f64, 1), dusk_keep(night));
    }
    for (0..4) |y| for (0..4) |x| {
        try std.testing.expect(!dusk_shows(form_fx.float(x), form_fx.float(y), std.math.nan(f64)));
        try std.testing.expect(dusk_shows(form_fx.float(x), form_fx.float(y), 2));
    };
}

test "the dither runs the same across the whole canvas, 4 px blocks" {
    const night = 0.5;
    for (0..8) |y| for (0..8) |x| {
        try std.testing.expectEqual(
            dusk_shows(form_fx.float(x), form_fx.float(y), night),
            dusk_shows(form_fx.float(x % 4), form_fx.float(y % 4), night),
        );
    };
}

fn look_of(comptime look: Look) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return look_strip(env, look);
        }
    }.make;
    const name = "vampire_" ++ @tagName(look);
    return .{ .name = name, .frames = frames, .make = make, .w = width, .h = height };
}

fn blend_of(comptime percent: usize, comptime from: usize) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return blend(env, @as(f64, percent) / 100.0, from);
        }
    }.make;
    return .{
        .name = std.fmt.comptimePrint("vampire_blend_{d}", .{percent}),
        .frames = blend_frames,
        .make = make,
        .w = blend_width,
        .h = height,
    };
}

pub const strips = [_]FormStrip{
    look_of(.cold),    look_of(.dusk),
    blend_of(0, 0),    blend_of(50, 14),
    blend_of(100, 24),
};
