//! a grid of sheet pixels: parse, print, the drawing ops, the inked box and orphan checks

const std = @import("std");
const image = @import("image");
const palette = @import("palette");

const Grid = @This();

pub const tile_px = 16;
pub const glyphs = ".kwnrugolspbiyeW?";
pub const hole = glyphs.len - 1;

w: usize,
h: usize,
px: []u8,

pub fn at(self: Grid, x: usize, y: usize) u8 {
    return self.px[y * self.w + x];
}

pub fn wrap(self: Grid, x: isize, y: isize) u8 {
    const wx: usize = @intCast(@mod(x, @as(isize, @intCast(self.w))));
    const wy: usize = @intCast(@mod(y, @as(isize, @intCast(self.h))));
    return self.px[wy * self.w + wx];
}

fn holds(self: Grid, x: i32, y: i32) bool {
    return x >= 0 and y >= 0 and x < self.w and y < self.h;
}

/// a clear grid
pub fn init(gpa: std.mem.Allocator, w: usize, h: usize) !Grid {
    const px = try gpa.alloc(u8, w * h);
    @memset(px, 0);
    return .{ .w = w, .h = h, .px = px };
}

/// a png region (px x, y, w, h) as palette indices
pub fn of_image(gpa: std.mem.Allocator, img: image.Rgba, region: [4]usize) !Grid {
    const x0, const y0, const w, const h = region;
    if (x0 + w > img.w or y0 + h > img.h) return error.OutsideSheet;
    const px = try gpa.alloc(u8, w * h);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = try image.palette.index_of(img.at(x0 + x, y0 + y));
    };
    return .{ .w = w, .h = h, .px = px };
}

/// a px; a point off the grid reads clear
pub fn get(self: Grid, x: i32, y: i32) u8 {
    if (!self.holds(x, y)) return 0;
    return self.px[@as(usize, @intCast(y)) * self.w + @as(usize, @intCast(x))];
}

/// sets a px; a point off the grid is dropped
pub fn put(self: Grid, x: i32, y: i32, color: palette.Color) void {
    if (!self.holds(x, y)) return;
    self.px[@as(usize, @intCast(y)) * self.w + @as(usize, @intCast(x))] = @backingInt(color);
}

pub fn rect(self: Grid, x: i32, y: i32, w: i32, h: i32, color: palette.Color) void {
    var j: i32 = 0;
    while (j < h) : (j += 1) {
        var i: i32 = 0;
        while (i < w) : (i += 1) self.put(x + i, y + j, color);
    }
}

pub fn frame(self: Grid, x: i32, y: i32, w: i32, h: i32, color: palette.Color) void {
    self.rect(x, y, w, 1, color);
    self.rect(x, y + h - 1, w, 1, color);
    self.rect(x, y, 1, h, color);
    self.rect(x + w - 1, y, 1, h, color);
}

/// every other px of a rect, `phase` 0 or 1 picks which
pub fn checker(self: Grid, x: i32, y: i32, w: i32, h: i32, color: palette.Color, phase: i32) void {
    var j: i32 = 0;
    while (j < h) : (j += 1) {
        var i: i32 = 0;
        while (i < w) : (i += 1) {
            if (@mod(i + j + phase, 2) == 0) self.put(x + i, y + j, color);
        }
    }
}

/// the px whose middles lie within r of the point
pub fn disc(self: Grid, cx: f32, cy: f32, r: f32, color: palette.Color) void {
    self.capsule(.{ cx, cy }, .{ cx, cy }, r, color);
}

/// the px whose middles lie within r of the segment a b
pub fn capsule(self: Grid, a: [2]f32, b: [2]f32, r: f32, color: palette.Color) void {
    const x0: i32 = @intFromFloat(@floor(@min(a[0], b[0]) - r - 1));
    const x1: i32 = @intFromFloat(@ceil(@max(a[0], b[0]) + r + 1));
    const y0: i32 = @intFromFloat(@floor(@min(a[1], b[1]) - r - 1));
    const y1: i32 = @intFromFloat(@ceil(@max(a[1], b[1]) + r + 1));
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) {
            const p = [2]f32{ @as(f32, @floatFromInt(x)) + 0.5, @as(f32, @floatFromInt(y)) + 0.5 };
            if (segment_distance(p, a, b) <= r) self.put(x, y, color);
        }
    }
}

fn segment_distance(p: [2]f32, a: [2]f32, b: [2]f32) f32 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const len2 = dx * dx + dy * dy;
    var t: f32 = 0;
    if (len2 > 0) t = std.math.clamp(((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / len2, 0, 1);
    const qx = a[0] + dx * t - p[0];
    const qy = a[1] + dy * t - p[1];
    return @sqrt(qx * qx + qy * qy);
}

/// a px per step along the longer axis from a to b, every `every`th of them (1: solid)
pub fn line(self: Grid, a: [2]f32, b: [2]f32, color: palette.Color, every: usize) void {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const n: usize = @intFromFloat(@ceil(@max(@abs(dx), @abs(dy))));
    for (0..n + 1) |i| {
        if (i % every != 0) continue;
        const t: f32 = if (n == 0) 0 else @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(n));
        self.put(@intFromFloat(@floor(a[0] + dx * t)), @intFromFloat(@floor(a[1] + dy * t)), color);
    }
}

/// a bresenham segment between two px, both ends drawn
// engine Bresenham.zig again: the game imports art and engine, zig refuses a file in two modules
pub fn seg(self: Grid, from: [2]i32, to: [2]i32, color: palette.Color) void {
    var point = from;
    const dx: i32 = @intCast(@abs(to[0] - from[0]));
    const dy: i32 = -@as(i32, @intCast(@abs(to[1] - from[1])));
    const sx: i32 = if (from[0] < to[0]) 1 else -1;
    const sy: i32 = if (from[1] < to[1]) 1 else -1;
    var err = dx + dy;
    while (true) {
        self.put(point[0], point[1], color);
        if (point[0] == to[0] and point[1] == to[1]) break;
        const e2 = 2 * err;
        if (e2 >= dy) {
            err += dy;
            point[0] += sx;
        }
        if (e2 <= dx) {
            err += dx;
            point[1] += sy;
        }
    }
}

/// the px whose middles lie within half a px of the circle
pub fn ring(self: Grid, cx: f32, cy: f32, r: f32, color: palette.Color) void {
    var y: i32 = @intFromFloat(@floor(cy - r - 1));
    while (y <= @as(i32, @intFromFloat(@ceil(cy + r + 1)))) : (y += 1) {
        var x: i32 = @intFromFloat(@floor(cx - r - 1));
        while (x <= @as(i32, @intFromFloat(@ceil(cx + r + 1)))) : (x += 1) {
            const dx = @as(f32, @floatFromInt(x)) + 0.5 - cx;
            const dy = @as(f32, @floatFromInt(y)) + 0.5 - cy;
            if (@abs(@sqrt(dx * dx + dy * dy) - r) <= 0.5) self.put(x, y, color);
        }
    }
}

/// the circle from angle `from` to `to` (radians), a px per half px of its length
pub fn arc(self: Grid, cx: f32, cy: f32, r: f32, from: f32, to: f32, color: palette.Color) void {
    const steps: usize = @intFromFloat(@ceil(@abs(to - from) * r * 2));
    for (0..steps + 1) |i| {
        const share = @as(f32, @floatFromInt(i)) / @as(f32, @floatFromInt(@max(steps, 1)));
        const t = from + (to - from) * share;
        const x: i32 = @intFromFloat(@floor(cx + @cos(t) * r));
        self.put(x, @intFromFloat(@floor(cy + @sin(t) * r)), color);
    }
}

/// another grid's inked px laid over this one at x, y
pub fn blit(self: Grid, from: Grid, x: i32, y: i32) void {
    for (0..from.h) |j| for (0..from.w) |i| {
        const pixel = from.px[j * from.w + i];
        if (pixel == 0) continue;
        const at_x = x + @as(i32, @intCast(i));
        const at_y = y + @as(i32, @intCast(j));
        if (!self.holds(at_x, at_y)) continue;
        self.px[@as(usize, @intCast(at_y)) * self.w + @as(usize, @intCast(at_x))] = pixel;
    };
}

/// a chebyshev distance transform in place: each px becomes the least of itself and each of its
/// 8 neighbours plus one (a 0 where clear, 255 where solid map becomes the distance to clear)
pub fn chebyshev(self: Grid) void {
    for (0..self.h) |y| for (0..self.w) |x| {
        var m = self.at(x, y);
        if (x > 0) m = @min(m, self.at(x - 1, y) +| 1);
        if (y > 0) {
            m = @min(m, self.at(x, y - 1) +| 1);
            if (x > 0) m = @min(m, self.at(x - 1, y - 1) +| 1);
            if (x + 1 < self.w) m = @min(m, self.at(x + 1, y - 1) +| 1);
        }
        self.px[y * self.w + x] = m;
    };
    var y: usize = self.h;
    while (y > 0) {
        y -= 1;
        var x: usize = self.w;
        while (x > 0) {
            x -= 1;
            var m = self.at(x, y);
            if (x + 1 < self.w) m = @min(m, self.at(x + 1, y) +| 1);
            if (y + 1 < self.h) {
                m = @min(m, self.at(x, y + 1) +| 1);
                if (x + 1 < self.w) m = @min(m, self.at(x + 1, y + 1) +| 1);
                if (x > 0) m = @min(m, self.at(x - 1, y + 1) +| 1);
            }
            self.px[y * self.w + x] = m;
        }
    }
}

/// the bounds of the inked px of a region (x, y, w, h), max exclusive; null when none is
pub const Box = struct { x0: usize, y0: usize, x1: usize, y1: usize };

pub fn inked(self: Grid, region: [4]usize) ?Box {
    const rx, const ry, const rw, const rh = region;
    var box: Box = .{ .x0 = rx + rw, .y0 = ry + rh, .x1 = 0, .y1 = 0 };
    for (ry..ry + rh) |y| for (rx..rx + rw) |x| {
        const pixel = self.at(x, y);
        if (pixel == 0 or pixel == hole) continue;
        box = .{
            .x0 = @min(box.x0, x),
            .y0 = @min(box.y0, y),
            .x1 = @max(box.x1, x + 1),
            .y1 = @max(box.y1, y + 1),
        };
    };
    return if (box.x1 == 0) null else box;
}

/// a coordinate to its px: halves to the even neighbour, so a mirrored shape stays mirrored
pub fn half_even(value: f64) i32 {
    const rounded = @round(value);
    const even = if (@abs(value - @trunc(value)) == 0.5) 2 * @round(value / 2) else rounded;
    return @intFromFloat(even);
}

pub fn glyph_index(char: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, glyphs, char) orelse return null;
    return @intCast(i);
}

pub fn parse(gpa: std.mem.Allocator, text: []const u8, bad_line: *usize) !Grid {
    var px: std.ArrayList(u8) = .empty;
    errdefer px.deinit(gpa);
    var w: usize = 0;
    var h: usize = 0;
    var lines = std.mem.splitScalar(u8, text, '\n');
    bad_line.* = 0;
    while (lines.next()) |raw| {
        bad_line.* += 1;
        const row = std.mem.trimEnd(u8, raw, "\r");
        if (row.len > 0 and row[0] == '#') continue;
        var n: usize = 0;
        for (row) |char| {
            if (char == ' ') continue;
            const i = glyph_index(char) orelse return error.BadGlyph;
            try px.append(gpa, i);
            n += 1;
        }
        if (n == 0) continue;
        if (w == 0) w = n;
        if (n != w) return error.RaggedGrid;
        h += 1;
    }
    if (w == 0) return error.EmptyGrid;
    return .{ .w = w, .h = h, .px = try px.toOwnedSlice(gpa) };
}

pub fn print(out: *std.Io.Writer, grid: Grid) !void {
    for (0..grid.h) |y| {
        if (y > 0 and y % tile_px == 0) try out.writeByte('\n');
        for (0..grid.w) |x| {
            if (x > 0 and x % tile_px == 0) try out.writeByte(' ');
            try out.writeByte(glyphs[grid.at(x, y)]);
        }
        try out.writeByte('\n');
    }
}

pub fn orphans(self: Grid, out: []usize) usize {
    var n: usize = 0;
    for (0..self.h) |y| for (0..self.w) |x| {
        const pixel = self.at(x, y);
        if (pixel == 0 or pixel == hole) continue;
        var alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            const nx = x + dx;
            const ny = y + dy;
            if (nx < 1 or ny < 1 or nx > self.w or ny > self.h) continue;
            if (self.at(nx - 1, ny - 1) == pixel) alone = false;
        };
        if (alone) {
            if (n < out.len) out[n] = y * self.w + x;
            n += 1;
        }
    };
    return n;
}

test "glyphs cover the palette once each, then the hole" {
    try std.testing.expectEqual(palette.rgb.len + 1, glyphs.len);
    for (glyphs, 0..) |glyph, i| {
        try std.testing.expectEqual(@as(?u8, @intCast(i)), glyph_index(glyph));
    }
    try std.testing.expectEqual(@as(?u8, hole), glyph_index('?'));
}

test "parse ignores spaces and comments, rejects ragged rows" {
    const gpa = std.testing.allocator;
    var bad: usize = 0;
    const grid = try parse(gpa, "# c\nkk ..\n\nlW s.\n", &bad);
    defer gpa.free(grid.px);
    try std.testing.expectEqual(@as(usize, 4), grid.w);
    try std.testing.expectEqual(@as(usize, 2), grid.h);
    try std.testing.expectEqual(@as(u8, 15), grid.at(1, 1));
    try std.testing.expectError(error.RaggedGrid, parse(gpa, "kk\nk\n", &bad));
    try std.testing.expectEqual(@as(usize, 2), bad);
    try std.testing.expectError(error.BadGlyph, parse(gpa, "kZ\n", &bad));
}

test "orphans: a lone pixel counts, a diagonal pair does not" {
    var px = [_]u8{
        1, 0, 0, 0,
        0, 0, 0, 0,
        0, 0, 2, 0,
        0, 0, 0, 2,
    };
    var buf: [4]usize = undefined;
    try std.testing.expectEqual(@as(usize, 1), orphans(.{ .w = 4, .h = 4, .px = &px }, &buf));
    try std.testing.expectEqual(@as(usize, 0), buf[0]);
}

pub const Turn = enum { r90, r180, r270, flip };

pub fn turned(gpa: std.mem.Allocator, grid: Grid, turn: Turn) !Grid {
    const quarter = turn == .r90 or turn == .r270;
    const w = if (quarter) grid.h else grid.w;
    const h = if (quarter) grid.w else grid.h;
    const px = try gpa.alloc(u8, grid.px.len);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = switch (turn) {
            .r90 => grid.at(y, grid.h - 1 - x),
            .r180 => grid.at(grid.w - 1 - x, grid.h - 1 - y),
            .r270 => grid.at(grid.w - 1 - y, x),
            .flip => grid.at(grid.w - 1 - x, y),
        };
    };
    return .{ .w = w, .h = h, .px = px };
}

/// where a point of a w x h grid lands once the grid is turned (px corners, not middles)
pub fn turned_point(w: usize, h: usize, point: [2]f32, turn: Turn) [2]f32 {
    const fw: f32 = @floatFromInt(w);
    const fh: f32 = @floatFromInt(h);
    return switch (turn) {
        .r90 => .{ fh - point[1], point[0] },
        .r180 => .{ fw - point[0], fh - point[1] },
        .r270 => .{ point[1], fw - point[0] },
        .flip => .{ fw - point[0], point[1] },
    };
}

test "turned point: the chin under a head turned a quarter sits at its left edge" {
    try std.testing.expectEqual([2]f32{ 0, 8 }, turned_point(16, 11, .{ 8, 11 }, .r90));
    try std.testing.expectEqual([2]f32{ 8, 0 }, turned_point(16, 11, .{ 8, 11 }, .r180));
    try std.testing.expectEqual([2]f32{ 11, 8 }, turned_point(16, 11, .{ 8, 11 }, .r270));
}

test "turn: quarter turns compose, flip mirrors" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 1, 0, 0, 0, 0, 15 };
    const grid: Grid = .{ .w = 3, .h = 2, .px = &px };
    const quarter = try turned(gpa, grid, .r90);
    defer gpa.free(quarter.px);
    try std.testing.expectEqual(@as(usize, 2), quarter.w);
    try std.testing.expectEqual(@as(u8, 1), quarter.at(1, 0));
    try std.testing.expectEqual(@as(u8, 15), quarter.at(0, 2));
    const back = try turned(gpa, quarter, .r270);
    defer gpa.free(back.px);
    try std.testing.expectEqualSlices(u8, grid.px, back.px);
    const flipped = try turned(gpa, grid, .flip);
    defer gpa.free(flipped.px);
    try std.testing.expectEqual(@as(u8, 1), flipped.at(2, 0));
}

test "half_even: halves go to the even neighbour, the rest to the nearest" {
    const want = [_][2]f64{ .{ 2.5, 2 }, .{ 3.5, 4 }, .{ -1.5, -2 }, .{ -2.5, -2 }, .{ 2.4, 2 } };
    for (want) |case| {
        try std.testing.expectEqual(@as(i32, @intFromFloat(case[1])), half_even(case[0]));
    }
}

test "drawing ops: off grid reads clear and drops, line steps and dots, seg ends, inked box" {
    const gpa = std.testing.allocator;
    const grid = try init(gpa, 8, 8);
    defer gpa.free(grid.px);
    grid.put(-1, 3, .red);
    try std.testing.expectEqual(@as(u8, 0), grid.get(-1, 3));
    try std.testing.expectEqual(null, grid.inked(.{ 0, 0, 8, 8 }));
    grid.line(.{ 0, 0 }, .{ 6, 0 }, .red, 2);
    for (0..7) |x| try std.testing.expectEqual(x % 2 == 0, grid.at(x, 0) != 0);
    grid.seg(.{ 1, 2 }, .{ 4, 5 }, .ink);
    try std.testing.expect(grid.at(1, 2) != 0 and grid.at(4, 5) != 0 and grid.at(2, 3) != 0);
    const box: Box = .{ .x0 = 1, .y0 = 2, .x1 = 5, .y1 = 6 };
    try std.testing.expectEqual(box, grid.inked(.{ 0, 1, 8, 7 }).?);
}

test "chebyshev: each px its distance to the nearest zero" {
    var px = [_]u8{
        255, 255, 255, 255,
        255, 255, 255, 255,
        255, 255, 255, 0,
    };
    chebyshev(.{ .w = 4, .h = 3, .px = &px });
    try std.testing.expectEqualSlices(u8, &.{ 3, 2, 2, 2, 3, 2, 1, 1, 3, 2, 1, 0 }, &px);
}
