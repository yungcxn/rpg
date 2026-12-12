//! the pixel canvas of a form's review strip frame

const std = @import("std");
const art = @import("art");

const Canvas = @This();

pub const width = 112;
pub const height = 64;
pub const ground_y = 56;

// FIXME: a second 4x4 bayer table (src/engine/Renderer/shaders/dither.zig bayer4); a canvas of
// glyph letters with a grass background, its own disc, line and ring: art.Grid and its drawing
// ops, letters only at print time
const bayer = [4][4]u8{ .{ 0, 8, 2, 10 }, .{ 12, 4, 14, 6 }, .{ 3, 11, 1, 9 }, .{ 15, 7, 13, 5 } };
const fleck_period = 29;

w: usize,
h: usize,
cells: []u8,
remap: ?*const [128]u8 = null,

pub fn init(arena: std.mem.Allocator, seed: usize, w: usize) !Canvas {
    return init_size(arena, seed, w, height);
}

pub fn init_size(arena: std.mem.Allocator, seed: usize, w: usize, h: usize) !Canvas {
    const cells = try arena.alloc(u8, w * h);
    @memset(cells, 'g');
    for (0..h) |y| for (0..w) |x| {
        if ((x * 7 + y * 13 + seed * 5) % fleck_period == 0 and (x + 2 * y) % 3 == 0) {
            cells[y * w + x] = 'l';
        }
    };
    return .{ .w = w, .h = h, .cells = cells };
}

pub fn keep_at(x: f64, y: f64, fraction: f64) bool {
    const column: usize = @intCast(@mod(@as(i64, @intFromFloat(@trunc(x))), 4));
    const row: usize = @intCast(@mod(@as(i64, @intFromFloat(@trunc(y))), 4));
    return @as(f64, @floatFromInt(bayer[row][column])) < fraction * 16;
}

pub fn put(canvas: Canvas, x: f64, y: f64, glyph: u8) void {
    const map = canvas.remap orelse return canvas.put_raw(x, y, glyph);
    canvas.put_raw(x, y, if (glyph < map.len) map[glyph] else glyph);
}

pub fn put_raw(canvas: Canvas, x: f64, y: f64, glyph: u8) void {
    const cell_x = art.Grid.half_even(x);
    const cell_y = art.Grid.half_even(y);
    if (cell_x < 0 or cell_y < 0 or cell_x >= canvas.w or cell_y >= canvas.h or glyph == '.') {
        return;
    }
    canvas.cells[@as(usize, @intCast(cell_y)) * canvas.w + @as(usize, @intCast(cell_x))] = glyph;
}

pub fn sprite(
    canvas: Canvas,
    rows: []const []const u8,
    origin_x: f64,
    origin_y: f64,
    keep: f64,
    recolor: ?u8,
) void {
    for (rows, 0..) |row, j| for (row, 0..) |glyph, i| {
        if (glyph == '.') continue;
        const x = @as(f64, @floatFromInt(i)) + origin_x;
        const y = @as(f64, @floatFromInt(j)) + origin_y;
        if (keep < 1.0 and !keep_at(x, y, keep)) continue;
        const shown = if (recolor != null and glyph != 'k') recolor.? else glyph;
        canvas.put(x, y, shown);
    };
}

pub fn row_text(canvas: Canvas, y: usize) []const u8 {
    return canvas.cells[y * canvas.w ..][0..canvas.w];
}

pub fn disc(canvas: Canvas, cx: f64, cy: f64, radius: f64, glyph: u8, keep: f64) void {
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
            if (inside and (keep >= 1.0 or keep_at(xf, yf, keep))) canvas.put(xf, yf, glyph);
        }
    }
}

pub fn line(canvas: Canvas, x0: f64, y0: f64, x1: f64, y1: f64, glyphs: []const u8) void {
    const longest = @max(@abs(x1 - x0), @abs(y1 - y0));
    const steps: usize = @max(1, @as(usize, @intFromFloat(@trunc(longest * 2))));
    const angle = std.math.atan2(y1 - y0, x1 - x0);
    const normal_x = -@sin(angle);
    const normal_y = @cos(angle);
    const count: f64 = @floatFromInt(glyphs.len);
    for (0..steps + 1) |step| {
        const t = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
        const x = x0 + (x1 - x0) * t;
        const y = y0 + (y1 - y0) * t;
        for (glyphs, 0..) |glyph, j| {
            const offset = @as(f64, @floatFromInt(j)) - (count - 1) / 2;
            canvas.put(x + normal_x * offset, y + normal_y * offset, glyph);
        }
    }
}

pub fn jet(canvas: Canvas, x: f64, y: f64, dx: f64, dy: f64, length: f64, thick: f64) void {
    const colors = "Wsor";
    const dist = std.math.hypot(dx, dy);
    const ux = dx / dist;
    const uy = dy / dist;
    const steps: usize = @intFromFloat(@trunc(length * 2));
    for (0..steps) |step| {
        const t = @as(f64, @floatFromInt(step)) / (length * 2);
        const radius = thick * (1 - t * 0.85);
        const pick: usize = @intFromFloat(@trunc(t * colors.len));
        const glyph = colors[@min(colors.len - 1, pick)];
        canvas.disc(x + ux * t * length, y + uy * t * length, radius, glyph, 1.0);
    }
}

pub fn ring(canvas: Canvas, cx: f64, cy: f64, radius: f64, glyph: u8, keep: f64) void {
    var degrees: usize = 0;
    while (degrees < 360) : (degrees += 4) {
        const angle = std.math.degreesToRadians(@as(f64, @floatFromInt(degrees)));
        const x = cx + @cos(angle) * radius;
        const y = cy + @sin(angle) * radius * 0.62;
        if (keep >= 1.0 or keep_at(@trunc(x), @trunc(y), keep)) canvas.put(x, y, glyph);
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
            const glyph: u8 = if (e < 0.25)
                'W'
            else if (e < 0.62)
                'y'
            else if (e < 0.88)
                'b'
            else
                'n';
            if (e > 0.62 and !keep_at(xf, yf, 0.8 - 0.3 * e)) continue;
            if (keep < 1.0 and !keep_at(xf + 1, yf + 2, keep)) continue;
            canvas.put(xf, yf, glyph);
        }
    }
}

const dummy_rows = [_][]const u8{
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
};

pub const Dummy = struct { flash: bool = false, pale: f64 = 0 };

pub fn dummy(canvas: Canvas, arena: std.mem.Allocator, x: f64, y: f64, how: Dummy) !void {
    var rows: [dummy_rows.len][]const u8 = undefined;
    for (dummy_rows, 0..) |row, j| {
        const copy = try arena.dupe(u8, row);
        if (how.flash) for (copy) |*glyph| {
            if (glyph.* != '.' and glyph.* != 'k') glyph.* = 'W';
        };
        rows[j] = copy;
    }
    canvas.sprite(&rows, x, y, 1.0, null);
    if (how.pale == 0) return;
    for (rows, 0..) |row, j| for (row, 0..) |glyph, i| {
        const px = @as(f64, @floatFromInt(i)) + x;
        const py = @as(f64, @floatFromInt(j)) + y;
        if ((glyph == 'b' or glyph == 'y') and !keep_at(px, py, 1 - how.pale)) {
            canvas.put(px, py, 'n');
        }
    };
}

pub fn spark(canvas: Canvas, x: f64, y: f64, big: usize) void {
    canvas.put(x, y, 'W');
    for (1..big + 1) |step| {
        const d: f64 = @floatFromInt(step);
        const glyph: u8 = if (step == 1) 'W' else 's';
        for ([4][2]f64{ .{ d, 0 }, .{ -d, 0 }, .{ 0, d }, .{ 0, -d } }) |offset| {
            canvas.put(x + offset[0], y + offset[1], glyph);
        }
    }
}

pub fn shadow(canvas: Canvas, cx: f64, ground: f64) void {
    const half = 7;
    var x: i32 = -half;
    while (x <= half) : (x += 1) {
        const xf: f64 = @floatFromInt(x);
        if (!keep_at(cx + xf, ground, 0.5)) continue;
        canvas.put(cx + xf, ground, 'n');
        if (@abs(x) < half - 2 and keep_at(cx + xf, ground + 1, 0.3)) {
            canvas.put(cx + xf, ground + 1, 'n');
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
    canvas.line(from[0], from[1], to[0], to[1], if (hot) "iWi" else "pip");
    canvas.disc(to[0], to[1], 0.8, if (hot) 'W' else 'i', 1.0);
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
            canvas.disc(at[0], at[1], 2.3, 'r', 1.0);
            canvas.disc(at[0], at[1], 1.2, 'i', 1.0);
            canvas.put(at[0], at[1], 'W');
        } else {
            canvas.disc(at[0], at[1], if (k < 3) 1.9 else 1.2, if (k < 4) 'r' else 'i', 1.0);
        }
    }
}
