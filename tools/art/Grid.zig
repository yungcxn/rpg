//! a glyph grid of sheet pixels: parse, print, wrap and orphan checks

const std = @import("std");
const image = @import("image");

const Grid = @This();

pub const tile_px = 16;
pub const glyphs = ".kwnrugolspbiyeW?";
pub const hole = glyphs.len - 1;

w: usize,
h: usize,
px: []u8,

pub fn at(g: Grid, x: usize, y: usize) u8 {
    return g.px[y * g.w + x];
}

pub fn wrap(g: Grid, x: isize, y: isize) u8 {
    const wx: usize = @intCast(@mod(x, @as(isize, @intCast(g.w))));
    const wy: usize = @intCast(@mod(y, @as(isize, @intCast(g.h))));
    return g.px[wy * g.w + wx];
}

fn holds(g: Grid, point: [2]i32) bool {
    return point[0] >= 0 and point[1] >= 0 and point[0] < g.w and point[1] < g.h;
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

/// sets a px; a point off the grid is dropped
pub fn put(g: Grid, point: [2]i32, value: u8) void {
    if (!g.holds(point)) return;
    const row: usize = @intCast(point[1]);
    const column: usize = @intCast(point[0]);
    g.px[row * g.w + column] = value;
}

/// a px; a point off the grid reads as 255
pub fn pixel(g: Grid, point: [2]i32) u8 {
    if (!g.holds(point)) return std.math.maxInt(u8);
    return g.px[@as(usize, @intCast(point[1])) * g.w + @as(usize, @intCast(point[0]))];
}

/// a coordinate to its px: halves to the even neighbour, so a mirrored shape stays mirrored
pub fn half_even(value: f64) i32 {
    const rounded = @round(value);
    const even = if (@abs(value - @trunc(value)) == 0.5) 2 * @round(value / 2) else rounded;
    return @intFromFloat(even);
}

pub fn glyph_index(c: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, glyphs, c) orelse return null;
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
        const line = std.mem.trimEnd(u8, raw, "\r");
        if (line.len > 0 and line[0] == '#') continue;
        var n: usize = 0;
        for (line) |c| {
            if (c == ' ') continue;
            const i = glyph_index(c) orelse return error.BadGlyph;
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

pub fn print(out: *std.Io.Writer, g: Grid) !void {
    for (0..g.h) |y| {
        if (y > 0 and y % tile_px == 0) try out.writeByte('\n');
        for (0..g.w) |x| {
            if (x > 0 and x % tile_px == 0) try out.writeByte(' ');
            try out.writeByte(glyphs[g.at(x, y)]);
        }
        try out.writeByte('\n');
    }
}

pub fn orphans(g: Grid, out: []usize) usize {
    var n: usize = 0;
    for (0..g.h) |y| for (0..g.w) |x| {
        const c = g.at(x, y);
        if (c == 0 or c == hole) continue;
        var alone = true;
        for (0..3) |dy| for (0..3) |dx| {
            if (dx == 1 and dy == 1) continue;
            const nx = x + dx;
            const ny = y + dy;
            if (nx < 1 or ny < 1 or nx > g.w or ny > g.h) continue;
            if (g.at(nx - 1, ny - 1) == c) alone = false;
        };
        if (alone) {
            if (n < out.len) out[n] = y * g.w + x;
            n += 1;
        }
    };
    return n;
}

test "parse ignores spaces and comments, rejects ragged rows" {
    const gpa = std.testing.allocator;
    var line: usize = 0;
    const g = try parse(gpa, "# c\nkk ..\n\nlW s.\n", &line);
    defer gpa.free(g.px);
    try std.testing.expectEqual(@as(usize, 4), g.w);
    try std.testing.expectEqual(@as(usize, 2), g.h);
    try std.testing.expectEqual(@as(u8, 15), g.at(1, 1));
    try std.testing.expectError(error.RaggedGrid, parse(gpa, "kk\nk\n", &line));
    try std.testing.expectEqual(@as(usize, 2), line);
    try std.testing.expectError(error.BadGlyph, parse(gpa, "kZ\n", &line));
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

pub fn turned(gpa: std.mem.Allocator, g: Grid, t: Turn) !Grid {
    const quarter = t == .r90 or t == .r270;
    const w = if (quarter) g.h else g.w;
    const h = if (quarter) g.w else g.h;
    const px = try gpa.alloc(u8, g.px.len);
    for (0..h) |y| for (0..w) |x| {
        px[y * w + x] = switch (t) {
            .r90 => g.at(y, g.h - 1 - x),
            .r180 => g.at(g.w - 1 - x, g.h - 1 - y),
            .r270 => g.at(g.w - 1 - y, x),
            .flip => g.at(g.w - 1 - x, y),
        };
    };
    return .{ .w = w, .h = h, .px = px };
}

test "turn: quarter turns compose, flip mirrors" {
    const gpa = std.testing.allocator;
    var px = [_]u8{ 1, 0, 0, 0, 0, 15 };
    const g: Grid = .{ .w = 3, .h = 2, .px = &px };
    const r = try turned(gpa, g, .r90);
    defer gpa.free(r.px);
    try std.testing.expectEqual(@as(usize, 2), r.w);
    try std.testing.expectEqual(@as(u8, 1), r.at(1, 0));
    try std.testing.expectEqual(@as(u8, 15), r.at(0, 2));
    const back = try turned(gpa, r, .r270);
    defer gpa.free(back.px);
    try std.testing.expectEqualSlices(u8, g.px, back.px);
    const f = try turned(gpa, g, .flip);
    defer gpa.free(f.px);
    try std.testing.expectEqual(@as(u8, 1), f.at(2, 0));
}

test "half_even: halves go to the even neighbour, the rest to the nearest" {
    const want = [_][2]f64{ .{ 2.5, 2 }, .{ 3.5, 4 }, .{ -1.5, -2 }, .{ -2.5, -2 }, .{ 2.4, 2 } };
    for (want) |case| {
        try std.testing.expectEqual(@as(i32, @intFromFloat(case[1])), half_even(case[0]));
    }
}
