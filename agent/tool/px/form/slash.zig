//! a slash sweep drawn as a band with speed lines and a ghost line

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("Canvas.zig");
const form_fx = @import("fx.zig");

const rad = std.math.pi / 180.0;

pub const Sweep = struct {
    cx: f64,
    cy: f64,
    r0: f64,
    r1: f64,
    a0: f64,
    a1: f64,
    thick: f64,
    bands: []const palette.Color,
    eat: f64 = 0,
    breaks: usize = 0,
    feather: usize = 0,
    floor: f64,
};

pub fn width_at(t: f64, thick: f64) f64 {
    const grow = std.math.pow(f64, @min(1.0, t / 0.78), 1.1);
    const head = if (t > 0.78) 1 - (t - 0.78) / 0.22 * 0.6 else 1;
    return @max(0.6, thick * grow * head);
}

pub fn sweep(canvas: Canvas, s: Sweep) void {
    const span = s.a1 - s.a0;
    const steps: usize = @intFromFloat(@ceil(@abs(span) * rad * @max(s.r0, s.r1) * 2.5));
    const n: f64 = @floatFromInt(@max(steps, 2));
    for (0..steps + 1) |i| {
        const t = form_fx.float(i) / n;
        if (t < s.eat) continue;
        if (s.breaks > 0 and t < 0.4) {
            const cell = @trunc(t / 0.4 * form_fx.float(s.breaks * 2 + 1));
            if (@mod(cell, 2) == 1) continue;
        }
        const a = (s.a0 + span * t) * rad;
        const r = s.r0 + (s.r1 - s.r0) * t;
        const w = width_at((t - s.eat) / (1 - s.eat), s.thick);
        const ux = @cos(a);
        const uy = @sin(a);
        var d: f64 = 0;
        while (d < w) : (d += 0.5) {
            put_above(
                canvas,
                s.cx + ux * (r - d),
                s.cy + uy * (r - d),
                band_at(s.bands, d, w),
                s.floor,
            );
        }
        if (s.feather > 0 and i % s.feather == 0 and t > 0.25) {
            const out = 1 + form_fx.float(i / s.feather % 3);
            const back = (s.a0 + span * (t - 0.04)) * rad;
            const ex = s.cx + @cos(back) * (r + out);
            const ey = s.cy + @sin(back) * (r + out);
            put_above(canvas, ex, ey, s.bands[@min(1, s.bands.len - 1)], s.floor);
            put_above(canvas, s.cx + ux * (r + 1), s.cy + uy * (r + 1), s.bands[0], s.floor);
        }
    }
}

pub fn band_at(bands: []const palette.Color, d: f64, w: f64) palette.Color {
    if (bands.len < 3 or d < 1) return bands[if (d < 1 or bands.len == 1) 0 else bands.len - 1];
    if (d >= w - 1) return bands[bands.len - 1];
    const middle = (d - 1) / @max(1.0, w - 2) * form_fx.float(bands.len - 2);
    return bands[1 + @min(bands.len - 3, @as(usize, @intFromFloat(@trunc(middle))))];
}

pub fn put_above(canvas: Canvas, x: f64, y: f64, g: palette.Color, floor: f64) void {
    if (y > floor) return;
    canvas.put(x, y, g);
}

pub fn speed_lines(canvas: Canvas, s: Sweep, n: usize, color: palette.Color) void {
    for (0..n) |q| {
        const t = 0.15 + form_fx.float(q) * 0.22;
        if (t < s.eat) continue;
        const a = (s.a0 + (s.a1 - s.a0) * t) * rad;
        const r = s.r0 + (s.r1 - s.r0) * t + 3 + form_fx.float(q % 2) * 2;
        const dir: f64 = if (s.a1 > s.a0) -1 else 1;
        const tx = -@sin(a) * dir;
        const ty = @cos(a) * dir;
        const x = s.cx + @cos(a) * r;
        const y = s.cy + @sin(a) * r;
        const len = 5 + form_fx.float(q % 3) * 2;
        var d: f64 = 0;
        while (d < len) : (d += 0.5) put_above(canvas, x + tx * d, y + ty * d, color, s.floor);
    }
}

pub fn ghost_line(
    canvas: Canvas,
    x: f64,
    y: f64,
    deg: f64,
    from: f64,
    to: f64,
    g: palette.Color,
    floor: f64,
) void {
    const ux = @cos(deg * rad);
    const uy = @sin(deg * rad);
    var d = from;
    while (d <= to) : (d += 0.5) put_above(canvas, x + ux * d, y + uy * d, g, floor);
}

pub const Lance = struct {
    x0: f64,
    x1: f64,
    y: f64,
    thick: f64,
    bands: []const palette.Color,
    eat: f64 = 0,
    breaks: usize = 0,
    round: usize = 0,
    floor: f64,
};

pub fn lance(canvas: Canvas, l: Lance) void {
    const len = l.x1 - l.x0;
    if (len <= 0) return;
    var x = l.x0;
    while (x <= l.x1) : (x += 1) {
        const t = (x - l.x0) / len;
        if (t < l.eat) continue;
        if (l.breaks > 0 and t < 0.6) {
            const cell = @trunc(t / 0.6 * form_fx.float(l.breaks * 2 + 1));
            if (@mod(cell, 2) == 1) continue;
        }
        const from_tip = l.x1 - x;
        const half = if (from_tip < form_fx.float(l.round))
            @max(0.5, l.thick * std.math.pow(f64, (len - form_fx.float(l.round)) / len, 1.4) / 2 -
                (form_fx.float(l.round) - @trunc(from_tip)))
        else
            @max(0.5, l.thick * std.math.pow(f64, t, 1.4) / 2);
        var d: f64 = 0;
        while (d <= half) : (d += 0.5) {
            const depth = (1 - d / (half + 0.5)) * form_fx.float(l.bands.len);
            const g = l.bands[@min(l.bands.len - 1, @as(usize, @intFromFloat(@trunc(depth))))];
            put_above(canvas, x, l.y - d, g, l.floor);
            put_above(canvas, x, l.y + d, g, l.floor);
        }
    }
}

test "the sweep tapers: thin at the tail, widest past the middle, narrower at the head" {
    const thick = 10.0;
    try std.testing.expect(width_at(0.05, thick) < 1.5);
    try std.testing.expect(width_at(0.78, thick) > 9.9);
    try std.testing.expect(width_at(1.0, thick) < 5);
    try std.testing.expect(width_at(0.4, thick) < width_at(0.7, thick));
}

test "the bands: a one px rim, a one px inner edge, the body between" {
    try std.testing.expectEqual(
        palette.Color.snow,
        band_at(&.{ .snow, .lime, .lime, .navy }, 0.5, 8),
    );
    try std.testing.expectEqual(
        palette.Color.lime,
        band_at(&.{ .snow, .lime, .lime, .navy }, 4, 8),
    );
    try std.testing.expectEqual(
        palette.Color.navy,
        band_at(&.{ .snow, .lime, .lime, .navy }, 7.5, 8),
    );
    try std.testing.expectEqual(palette.Color.sky, band_at(&.{ .snow, .sky }, 2, 3));
}

test "the lance is thin at its start, wide at the tip, and its breaks cut the tail" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const canvas = try Canvas.init(arena_state.allocator(), 0, 64);
    @memset(canvas.px, 0);
    lance(
        canvas,
        .{
            .x0 = 10,
            .x1 = 40,
            .y = 30,
            .thick = 8,
            .bands = &.{ .navy, .sky, .snow },
            .breaks = 2,
            .floor = 60,
        },
    );
    var column_tip: usize = 0;
    var column_start: usize = 0;
    for (0..Canvas.height) |y| {
        column_tip += @intFromBool(canvas.px[y * canvas.w + 40] != 0);
        column_start += @intFromBool(canvas.px[y * canvas.w + 10] != 0);
    }
    try std.testing.expect(column_tip >= 7);
    try std.testing.expect(column_start <= 1);
    try std.testing.expectEqual(@backingInt(palette.Color.snow), canvas.px[30 * canvas.w + 40]);
    try std.testing.expectEqual(0, canvas.px[30 * canvas.w + 14]);
}

test "the lance tip rounds off: each of its last round columns is shorter than the one behind" {
    var arena_state = std.heap.ArenaAllocator.init(std.testing.allocator);
    defer arena_state.deinit();
    const canvas = try Canvas.init(arena_state.allocator(), 0, 64);
    for ([_]usize{ 0, 1, 2 }) |round| {
        @memset(canvas.px, 0);
        lance(canvas, .{
            .x0 = 10,
            .x1 = 40,
            .y = 30,
            .thick = 12,
            .bands = &.{.snow},
            .round = round,
            .floor = 60,
        });
        var heights: [3]usize = .{ 0, 0, 0 };
        for (0..3) |k| for (0..Canvas.height) |y| {
            heights[k] += @intFromBool(canvas.px[y * canvas.w + 40 - k] != 0);
        };
        for (0..round) |k| try std.testing.expect(heights[k] < heights[k + 1]);
    }
}
