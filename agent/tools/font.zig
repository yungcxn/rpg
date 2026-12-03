// bakes a letter grid font (agent/art/ui/font_b.txt: `glyph <c>` then rows of `.` and `W`)
// into sheet cells, one 16 px cell per glyph in file order, in one of the game's styles:
//   plain    snow, an ink drop shadow 1 px down right
//   bold     the shape and its copy 1 px right (an overrides file may redraw glyphs), shadow
//   gild     bold in sand (headings, item names, the bold glint)
//   cursive  sheared 1 px per 2 rows from the baseline (descenders lean back), shadow;
//            joining strokes at the baseline were tried and read as underlines at 1x
//   dark     navy, no shadow (on sand labels and sky keycaps)
const std = @import("std");

pub const Style = enum { plain, bold, gild, cursive, dark };
pub const cell = 16;
pub const rows = 8;
pub const baseline = 5;
// a cursive cell draws 1 px left of the pen so descenders can lean back
pub const cursive_lead = 1;

pub const Glyph = struct {
    ch: u8,
    w: usize,
    // bit x of row y: pixel set
    bits: [rows]u16,

    pub fn on(g: Glyph, x: isize, y: isize) bool {
        if (x < 0 or y < 0 or y >= rows or x >= 16) return false;
        return g.bits[@intCast(y)] >> @intCast(x) & 1 == 1;
    }
};

pub const Font = struct {
    glyphs: []Glyph,

    pub fn find(f: Font, ch: u8) ?*Glyph {
        for (f.glyphs) |*g| if (g.ch == ch) return g;
        return null;
    }
};

pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Font {
    var list: std.ArrayList(Glyph) = .empty;
    var lines = std.mem.splitScalar(u8, text, '\n');
    var cur: ?Glyph = null;
    var y: usize = 0;
    while (lines.next()) |raw| {
        const line = std.mem.trimEnd(u8, raw, "\r ");
        if (line.len == 0 or line[0] == '#') continue;
        if (std.mem.startsWith(u8, line, "glyph ")) {
            if (cur) |g| try list.append(gpa, g);
            if (line.len != 7) return error.BadGlyphLine;
            cur = .{ .ch = line[6], .w = 0, .bits = @splat(0) };
            y = 0;
            continue;
        }
        const g = &(cur orelse continue);
        if (y == rows) return error.TooManyRows;
        if (g.w == 0) g.w = line.len;
        if (line.len != g.w) return error.RaggedGlyph;
        for (line, 0..) |c, x| switch (c) {
            'W' => g.bits[y] |= @as(u16, 1) << @intCast(x),
            '.' => {},
            else => return error.BadPixel,
        };
        y += 1;
    }
    if (cur) |g| try list.append(gpa, g);
    return .{ .glyphs = try list.toOwnedSlice(gpa) };
}

fn shear(y: usize) usize {
    return (rows - 1 - y) / 2;
}

// the style's shape of a glyph in cell px (before the shadow)
pub fn shape(g: Glyph, style: Style) Glyph {
    var out: Glyph = .{ .ch = g.ch, .w = g.w, .bits = @splat(0) };
    switch (style) {
        .plain, .dark => out.bits = g.bits,
        .bold, .gild => {
            for (g.bits, &out.bits) |b, *o| o.* = b | b << 1;
            out.w = g.w + 1;
        },
        .cursive => {
            for (g.bits, &out.bits, 0..) |b, *o, y| o.* = b << @intCast(shear(y));
            out.w = g.w + shear(0);
        },
    }
    return out;
}

const ink = 1;
const navy = 3;
const sand = 9;
const snow = 15;

// palette indices of one cell, row major
pub fn bake(s: Glyph, style: Style) [cell * cell]u8 {
    var px: [cell * cell]u8 = @splat(0);
    const body: u8 = switch (style) {
        .dark => navy,
        .gild => sand,
        else => snow,
    };
    for (0..rows) |y| for (0..cell) |x| {
        const xi: isize = @intCast(x);
        const yi: isize = @intCast(y);
        if (s.on(xi, yi)) {
            px[y * cell + x] = body;
        } else if (style != .dark and s.on(xi - 1, yi - 1)) {
            px[y * cell + x] = ink;
        }
    };
    if (style != .dark) for (0..cell) |x| {
        if (s.on(@as(isize, @intCast(x)) - 1, rows - 1)) px[rows * cell + x] = ink;
    };
    return px;
}

test "parse, bold, cursive and the shadow" {
    const gpa = std.testing.allocator;
    const text =
        \\# a
        \\glyph l
        \\W
        \\W
        \\W
        \\W
        \\W
        \\W
        \\.
        \\.
    ;
    const f = try parse(gpa, text);
    defer gpa.free(f.glyphs);
    try std.testing.expectEqual(@as(usize, 1), f.glyphs.len);
    const l = f.glyphs[0];
    try std.testing.expectEqual(@as(usize, 1), l.w);
    const b = shape(l, .bold);
    try std.testing.expectEqual(@as(u16, 0b11), b.bits[0]);
    const c = shape(l, .cursive);
    try std.testing.expectEqual(@as(u16, 1) << 3, c.bits[0]);
    try std.testing.expectEqual(@as(u16, 1) << cursive_lead, c.bits[baseline]);
    const px = bake(l, .plain);
    try std.testing.expectEqual(@as(u8, snow), px[0]);
    try std.testing.expectEqual(@as(u8, ink), px[cell + 1]);
    try std.testing.expectEqual(@as(u8, 0), px[1]);
    try std.testing.expectEqual(@as(u8, ink), px[6 * cell + 1]);
    try std.testing.expectEqual(@as(u8, 0), bake(l, .dark)[cell + 1]);
}
