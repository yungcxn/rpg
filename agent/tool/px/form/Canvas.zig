//! the pixel canvas of a form's review strip frame

const std = @import("std");
const art = @import("art");
const palette = @import("palette");
const dither = @import("engine:shader/dither.zig");

const Canvas = @This();

pub const width = 112;
pub const height = 64;
pub const ground_y = 56;

const fleck_period = 29;

// palette indices on a grass ground; rows (sprites, rig frames) are indices too and may hold
// art.Grid.hole; its ops draw on f64 points rounded half even, not on px middles as art.Grid's
// do: the strips the user judged were drawn this way (page outputs stay byte equal)
w: usize,
h: usize,
px: []u8,
remap: ?*const [16]palette.Color = null,

/// a color swap per palette color (a cannon level's look)
const clear = @backingInt(palette.Color.clear);
const ink = @backingInt(palette.Color.ink);

/// sprite rows written as grid letters, as palette indices (comptime)
pub fn rows(comptime text: []const []const u8) []const []const u8 {
    comptime {
        @setEvalBranchQuota(100_000);
        var out: [text.len][]const u8 = undefined;
        for (&out, text) |*row, letters| {
            var indices: [letters.len]u8 = undefined;
            for (&indices, letters) |*index, letter| index.* = art.Grid.glyph_index(letter).?;
            const final = indices;
            row.* = &final;
        }
        const all = out;
        return &all;
    }
}

/// a px set straight, past the remap
pub fn set(canvas: Canvas, x: usize, y: usize, color: palette.Color) void {
    canvas.px[y * canvas.w + x] = @backingInt(color);
}

pub fn grid(canvas: Canvas) art.Grid {
    return .{ .w = canvas.w, .h = canvas.h, .px = canvas.px };
}

pub fn init(arena: std.mem.Allocator, seed: usize, w: usize) !Canvas {
    return init_size(arena, seed, w, height);
}

pub fn init_size(arena: std.mem.Allocator, seed: usize, w: usize, h: usize) !Canvas {
    const px = try arena.alloc(u8, w * h);
    @memset(px, @backingInt(palette.Color.green));
    for (0..h) |y| for (0..w) |x| {
        if ((x * 7 + y * 13 + seed * 5) % fleck_period == 0 and (x + 2 * y) % 3 == 0) {
            px[y * w + x] = @backingInt(palette.Color.lime);
        }
    };
    return .{ .w = w, .h = h, .px = px };
}

pub fn keep_at(x: f64, y: f64, fraction: f64) bool {
    const column: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
    const row: u32 = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
    return @as(f64, @floatFromInt(dither.bayer4(column, row))) < fraction * 16;
}

/// keep_at as the pen of the vampire's shared fx (src/game/art/form/vampire/ink.zig)
pub fn kept(_: Canvas, x: f64, y: f64, fraction: f64) bool {
    return keep_at(x, y, fraction);
}

/// a color through the remap; clear draws nothing
pub fn put(canvas: Canvas, x: f64, y: f64, color: palette.Color) void {
    canvas.put_index(x, y, @backingInt(color));
}

/// a row px through the remap (the hole passes as it is); clear draws nothing
pub fn put_index(canvas: Canvas, x: f64, y: f64, index: u8) void {
    const map = canvas.remap orelse return canvas.put_raw(x, y, index);
    canvas.put_raw(x, y, if (index < map.len) @backingInt(map[index]) else index);
}

/// a row px past the remap; clear draws nothing
pub fn put_raw(canvas: Canvas, x: f64, y: f64, index: u8) void {
    const cell_x = art.Grid.half_even(x);
    const cell_y = art.Grid.half_even(y);
    if (cell_x < 0 or cell_y < 0 or cell_x >= canvas.w or cell_y >= canvas.h or index == clear) {
        return;
    }
    canvas.px[@as(usize, @intCast(cell_y)) * canvas.w + @as(usize, @intCast(cell_x))] = index;
}

/// the index at a point, null off the canvas
pub fn index_at(canvas: Canvas, x: f64, y: f64) ?u8 {
    const cell_x = art.Grid.half_even(x);
    const cell_y = art.Grid.half_even(y);
    if (cell_x < 0 or cell_y < 0 or cell_x >= canvas.w or cell_y >= canvas.h) return null;
    return canvas.px[@as(usize, @intCast(cell_y)) * canvas.w + @as(usize, @intCast(cell_x))];
}

pub fn sprite(
    canvas: Canvas,
    sprite_rows: []const []const u8,
    origin_x: f64,
    origin_y: f64,
    keep: f64,
    recolor: ?palette.Color,
) void {
    for (sprite_rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == clear) continue;
        const x = @as(f64, @floatFromInt(i)) + origin_x;
        const y = @as(f64, @floatFromInt(j)) + origin_y;
        if (keep < 1.0 and !keep_at(x, y, keep)) continue;
        const shown = if (recolor != null and index != ink) @backingInt(recolor.?) else index;
        canvas.put_index(x, y, shown);
    };
}

pub fn disc(canvas: Canvas, cx: f64, cy: f64, radius: f64, color: palette.Color, keep: f64) void {
    const y0: i64 = @intFromFloat(@trunc(cy - radius - 1));
    const y1: i64 = @intFromFloat(@trunc(cy + radius + 2));
    const x0: i64 = @intFromFloat(@trunc(cx - radius - 1));
    const x1: i64 = @intFromFloat(@trunc(cx + radius + 2));
    var y = y0;
    while (y < y1) : (y += 1) {
        var x = x0;
        while (x < x1) : (x += 1) {
            const xf: f64 = @floatFromInt(x);
            const yf: f64 = @floatFromInt(y);
            const inside = (xf - cx) * (xf - cx) + (yf - cy) * (yf - cy) <= radius * radius;
            if (inside and (keep >= 1.0 or keep_at(xf, yf, keep))) canvas.put(xf, yf, color);
        }
    }
}

/// a line as wide as `colors`, one color per lane across it
pub fn line(
    canvas: Canvas,
    x0: f64,
    y0: f64,
    x1: f64,
    y1: f64,
    colors: []const palette.Color,
) void {
    const longest = @max(@abs(x1 - x0), @abs(y1 - y0));
    const steps: usize = @max(1, @as(usize, @intFromFloat(@trunc(longest * 2))));
    const angle = std.math.atan2(y1 - y0, x1 - x0);
    const normal_x = -@sin(angle);
    const normal_y = @cos(angle);
    const count: f64 = @floatFromInt(colors.len);
    for (0..steps + 1) |step| {
        const t = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const x = x0 + (x1 - x0) * t;
        const y = y0 + (y1 - y0) * t;
        for (colors, 0..) |color, j| {
            const offset = @as(f64, @floatFromInt(j)) - (count - 1) / 2;
            canvas.put(x + normal_x * offset, y + normal_y * offset, color);
        }
    }
}

pub fn jet(canvas: Canvas, x: f64, y: f64, dx: f64, dy: f64, length: f64, thick: f64) void {
    const colors = [_]palette.Color{ .snow, .sand, .orange, .red };
    const dist = std.math.hypot(dx, dy);
    const ux = dx / dist;
    const uy = dy / dist;
    const steps: usize = @intFromFloat(@trunc(length * 2));
    for (0..steps) |step| {
        const t = @as(f64, @floatFromInt(step)) / (length * 2);
        const radius = thick * (1 - t * 0.85);
        const pick: usize = @intFromFloat(@trunc(t * colors.len));
        const color = colors[@min(colors.len - 1, pick)];
        canvas.disc(x + ux * t * length, y + uy * t * length, radius, color, 1.0);
    }
}

pub fn ring(canvas: Canvas, cx: f64, cy: f64, radius: f64, color: palette.Color, keep: f64) void {
    var degrees: usize = 0;
    while (degrees < 360) : (degrees += 4) {
        const angle = std.math.degreesToRadians(@as(f64, @floatFromInt(degrees)));
        const x = cx + @cos(angle) * radius;
        const y = cy + @sin(angle) * radius * 0.62;
        if (keep >= 1.0 or keep_at(@trunc(x), @trunc(y), keep)) canvas.put(x, y, color);
    }
}

pub fn mist(canvas: Canvas, cx: f64, cy: f64, w: f64, h: f64, keep: f64, seed: f64) void {
    const y0: i64 = @intFromFloat(@trunc(cy - h));
    const y1: i64 = @as(i64, @intFromFloat(@trunc(cy + h))) + 1;
    const x0: i64 = @intFromFloat(@trunc(cx - w));
    const x1: i64 = @as(i64, @intFromFloat(@trunc(cx + w))) + 1;
    var y = y0;
    while (y < y1) : (y += 1) {
        var x = x0;
        while (x < x1) : (x += 1) {
            const xf: f64 = @floatFromInt(x);
            const yf: f64 = @floatFromInt(y);
            const ex = (xf - cx) / w;
            const ey = (yf - cy) / h;
            var e = ex * ex + ey * ey;
            e += 0.18 * @sin(xf * 0.9 + seed) * @cos(yf * 1.3 + seed * 2);
            if (e > 1) continue;
            const color: palette.Color = color: {
                if (e < 0.25) break :color .snow;
                if (e < 0.62) break :color .sky;
                if (e < 0.88) break :color .blue;
                break :color .navy;
            };
            if (e > 0.62 and !keep_at(xf, yf, 0.8 - 0.3 * e)) continue;
            if (keep < 1.0 and !keep_at(xf + 1, yf + 2, keep)) continue;
            canvas.put(xf, yf, color);
        }
    }
}

const dummy_rows = rows(&.{
    "..kkkkkkkk..",
    ".kbbbbbbbbk.",
    "kbyybbbbbbbk",
    "kbWybbbbbbnk",
    "kbyybbbbbbnk",
    "kbbbbbbbbbnk",
    "kbbbbbbbbnnk",
    ".kbbbbbbnnk.",
    ".kkkkkkkkkk.",
    ".kn.kkkk.nk.",
    ".kn......nk.",
    ".kk......kk.",
});

pub const Dummy = struct { flash: bool = false, pale: f64 = 0 };

pub fn dummy(canvas: Canvas, arena: std.mem.Allocator, x: f64, y: f64, how: Dummy) !void {
    var shown: [dummy_rows.len][]const u8 = undefined;
    for (dummy_rows, &shown) |row, *copy| {
        const flashed = try arena.dupe(u8, row);
        if (how.flash) for (flashed) |*index| {
            if (index.* != clear and index.* != ink) index.* = @backingInt(palette.Color.snow);
        };
        copy.* = flashed;
    }
    canvas.sprite(&shown, x, y, 1.0, null);
    if (how.pale == 0) return;
    const blue = @backingInt(palette.Color.blue);
    const sky = @backingInt(palette.Color.sky);
    for (shown, 0..) |row, j| for (row, 0..) |index, i| {
        const px = @as(f64, @floatFromInt(i)) + x;
        const py = @as(f64, @floatFromInt(j)) + y;
        if ((index == blue or index == sky) and !keep_at(px, py, 1 - how.pale)) {
            canvas.put(px, py, .navy);
        }
    };
}

pub fn spark(canvas: Canvas, x: f64, y: f64, big: usize) void {
    canvas.put(x, y, .snow);
    for (1..big + 1) |step| {
        const d: f64 = @floatFromInt(step);
        const color: palette.Color = if (step == 1) .snow else .sand;
        for ([4][2]f64{ .{ d, 0 }, .{ -d, 0 }, .{ 0, d }, .{ 0, -d } }) |offset| {
            canvas.put(x + offset[0], y + offset[1], color);
        }
    }
}

pub fn shadow(canvas: Canvas, cx: f64, ground: f64) void {
    const half = 7;
    var x: i32 = -half;
    while (x <= half) : (x += 1) {
        const xf: f64 = @floatFromInt(x);
        if (!keep_at(cx + xf, ground, 0.5)) continue;
        canvas.put(cx + xf, ground, .navy);
        if (@abs(x) < half - 2 and keep_at(cx + xf, ground + 1, 0.3)) {
            canvas.put(cx + xf, ground + 1, .navy);
        }
    }
}

pub fn tip(x: f64, y: f64, degrees: f64, length: f64) [2]f64 {
    const angle = std.math.degreesToRadians(degrees);
    return .{ x + @cos(angle) * length, y + @sin(angle) * length };
}

pub fn beam(canvas: Canvas, x: f64, y: f64, degrees: f64, length: f64, hot: bool) void {
    const from = tip(x, y, degrees, 2);
    const to = tip(x, y, degrees, length);
    const lanes: []const palette.Color = if (hot) &.{ .pink, .snow, .pink } else &.{
        .purple, .pink, .purple,
    };
    canvas.line(from[0], from[1], to[0], to[1], lanes);
    canvas.disc(to[0], to[1], 0.8, if (hot) .snow else .pink, 1.0);
}

fn bezier(a: [2]f64, b: [2]f64, c: [2]f64, t: f64) [2]f64 {
    const u = 1 - t;
    return .{
        u * u * a[0] + 2 * u * t * b[0] + t * t * c[0],
        u * u * a[1] + 2 * u * t * b[1] + t * t * c[1],
    };
}

pub const Wisp = struct { trail: usize = 4, lift: f64 = 11, spread: f64 = 0.07 };

pub fn wisp(canvas: Canvas, from: [2]f64, to: [2]f64, t: f64, how: Wisp) void {
    const control = [2]f64{ (from[0] + to[0]) / 2, @min(from[1], to[1]) - how.lift };
    for (0..how.trail + 1) |k| {
        const tt = t - @as(f64, @floatFromInt(k)) * how.spread;
        if (tt < 0) continue;
        const at = bezier(from, control, to, tt);
        if (k == 0) {
            canvas.disc(at[0], at[1], 2.3, .red, 1.0);
            canvas.disc(at[0], at[1], 1.2, .pink, 1.0);
            canvas.put(at[0], at[1], .snow);
        } else {
            canvas.disc(at[0], at[1], if (k < 3) 1.9 else 1.2, if (k < 4) .red else .pink, 1.0);
        }
    }
}
