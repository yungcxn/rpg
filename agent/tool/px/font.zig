//! px font: bakes a letter grid font into sheet cells in the game's styles

// the font file (agent/workfiles/art/ui/font_b.txt): `glyph <c>` then rows of `.` and `W`, the
// same rows for every glyph, the last two below the baseline; one 16 px cell per glyph in file
// order; the styles:
//   plain    snow, an ink drop shadow 1 px down right
//   bold     the shape and its copy 1 px right (an overrides file may redraw glyphs), shadow
//   gild     bold in sand (headings, item names, the bold glint)
//   cursive  sheared by the font's shear line (else 1 px per 2 rows up from the bottom;
//            descenders lean back), shadow; joining strokes at the baseline were tried and
//            read as underlines at 1x
//   dark     navy, no shadow (on sand labels and sky keycaps)
const std = @import("std");
const font_face = @import("font_face");
const palette = @import("palette");
const Ctx = @import("Ctx.zig");
const PxCommand = @import("Command.zig");
const px_sheet = @import("sheet.zig");
const art = @import("art");
const px_args = @import("args.zig");

pub const cell = art.Grid.tile_px;
// a glyph row, one bit a cell px
const Row = @Int(.unsigned, cell);
// grid rows a glyph may have (the cell's last row takes the shadow), its descender rows
pub const max_rows = cell - 1;
pub const descender = 2;
// a cursive cell draws 1 px left of the pen so descenders can lean back
pub const cursive_lead = 1;

pub const Glyph = struct {
    ch: u8,
    w: usize,
    // grid rows: caps, then `descender` rows below the baseline
    h: usize = 0,
    // bit x of row y: pixel set
    bits: [max_rows]Row,

    pub fn on(self: Glyph, x: isize, y: isize) bool {
        if (x < 0 or y < 0 or y >= self.h or x >= cell) return false;
        return self.bits[@intCast(y)] >> @intCast(x) & 1 == 1;
    }
};

// px each grid row of a cursive glyph moves right, top row first
pub const Shear = [max_rows]u8;

pub const Font = struct {
    glyphs: []Glyph,
    // a `shear <px per row>` line, else 1 px per 2 rows up from the bottom
    shear: Shear,

    pub fn find(self: Font, char: u8) ?*Glyph {
        for (self.glyphs) |*glyph| if (glyph.ch == char) return glyph;
        return null;
    }
};

pub fn parse(gpa: std.mem.Allocator, text: []const u8) !Font {
    var list: std.ArrayList(Glyph) = .empty;
    errdefer list.deinit(gpa);
    var lines = std.mem.splitScalar(u8, text, '\n');
    var cur: ?Glyph = null;
    var y: usize = 0;
    var shear: ?Shear = null;
    var shear_rows: usize = 0;
    while (lines.next()) |raw| {
        const line = std.mem.trimEnd(u8, raw, "\r ");
        if (line.len == 0 or line[0] == '#') continue;
        if (std.mem.startsWith(u8, line, "shear ")) {
            var s: Shear = @splat(0);
            var words = std.mem.tokenizeScalar(u8, line[6..], ' ');
            shear_rows = 0;
            while (words.next()) |n| : (shear_rows += 1) {
                if (shear_rows == max_rows) return error.TooManyRows;
                s[shear_rows] = try std.fmt.parseInt(u8, n, 10);
            }
            shear = s;
            continue;
        }
        if (std.mem.startsWith(u8, line, "glyph ")) {
            if (cur) |g| try list.append(gpa, try whole(g, list.items));
            if (line.len != 7) return error.BadGlyphLine;
            cur = .{ .ch = line[6], .w = 0, .bits = @splat(0) };
            y = 0;
            continue;
        }
        const g = &(cur orelse continue);
        if (y == max_rows) return error.TooManyRows;
        if (g.w == 0) g.w = line.len;
        if (line.len != g.w) return error.RaggedGlyph;
        for (line, 0..) |c, x| switch (c) {
            'W' => g.bits[y] |= @as(Row, 1) << @intCast(x),
            '.' => {},
            else => return error.BadPixel,
        };
        y += 1;
        g.h = y;
    }
    if (cur) |g| try list.append(gpa, try whole(g, list.items));
    const h = if (list.items.len > 0) list.items[0].h else 0;
    if (shear != null and shear_rows != h) return error.ShearRows;
    return .{ .glyphs = try list.toOwnedSlice(gpa), .shear = shear orelse halves(h) };
}

fn halves(h: usize) Shear {
    var s: Shear = @splat(0);
    for (s[0..h], 0..) |*px, y| px.* = @intCast((h - 1 - y) / 2);
    return s;
}

// every glyph of a font has the same rows: a cap row at least, then the descenders
fn whole(glyph: Glyph, before: []const Glyph) !Glyph {
    if (glyph.h <= descender) return error.ShortGlyph;
    if (before.len > 0 and before[0].h != glyph.h) return error.UnevenRows;
    return glyph;
}

// the style's shape of a glyph in cell px (before the shadow); cursive rows move by `shear`
pub fn shape(glyph: Glyph, style: font_face.Face, shear: Shear) Glyph {
    var out: Glyph = .{ .ch = glyph.ch, .w = glyph.w, .h = glyph.h, .bits = @splat(0) };
    switch (style) {
        .plain, .dark => out.bits = glyph.bits,
        .bold, .gild => {
            for (glyph.bits, &out.bits) |b, *o| o.* = b | b << 1;
            out.w = glyph.w + 1;
        },
        .cursive => {
            const rows = glyph.h;
            for (glyph.bits[0..rows], out.bits[0..rows], shear[0..rows]) |b, *o, s| {
                o.* = b << @intCast(s);
            }
            out.w = glyph.w + shear[0];
        },
    }
    return out;
}

const ink = @backingInt(palette.Color.ink);
const navy = @backingInt(palette.Color.navy);
const sand = @backingInt(palette.Color.sand);
const snow = @backingInt(palette.Color.snow);

// palette indices of one cell, row major
pub fn bake(glyph: Glyph, style: font_face.Face) [cell * cell]u8 {
    var px: [cell * cell]u8 = @splat(0);
    const body: u8 = switch (style) {
        .dark => navy,
        .gild => sand,
        .plain, .bold, .cursive => snow,
    };
    for (0..glyph.h) |y| for (0..cell) |x| {
        const xi: isize = @intCast(x);
        const yi: isize = @intCast(y);
        if (glyph.on(xi, yi)) {
            px[y * cell + x] = body;
        } else if (style != .dark and glyph.on(xi - 1, yi - 1)) {
            px[y * cell + x] = ink;
        }
    };
    if (style != .dark) for (0..cell) |x| {
        const left: isize = @as(isize, @intCast(x)) - 1;
        if (glyph.on(left, @intCast(glyph.h - 1))) px[glyph.h * cell + x] = ink;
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
    const b = shape(l, .bold, f.shear);
    try std.testing.expectEqual(@as(Row, 0b11), b.bits[0]);
    const c = shape(l, .cursive, f.shear);
    try std.testing.expectEqual(@as(Row, 1) << 3, c.bits[0]);
    try std.testing.expectEqual(@as(Row, 1) << cursive_lead, c.bits[l.h - 1 - descender]);
    const px = bake(l, .plain);
    try std.testing.expectEqual(@as(u8, snow), px[0]);
    try std.testing.expectEqual(@as(u8, ink), px[cell + 1]);
    try std.testing.expectEqual(@as(u8, 0), px[1]);
    try std.testing.expectEqual(@as(u8, ink), px[6 * cell + 1]);
    try std.testing.expectEqual(@as(u8, 0), bake(l, .dark)[cell + 1]);
}

test "a taller font: its rows set the lean and the shadow row; rows stay even" {
    const gpa = std.testing.allocator;
    const tall = "glyph i\nW\nW\nW\nW\nW\nW\nW\n.\n.\n";
    const f = try parse(gpa, tall);
    defer gpa.free(f.glyphs);
    const c = shape(f.glyphs[0], .cursive, f.shear);
    try std.testing.expectEqual(@as(Row, 1) << 4, c.bits[0]);
    try std.testing.expectEqual(@as(Row, 1) << cursive_lead, c.bits[6]);
    try std.testing.expectEqual(@as(u8, ink), bake(f.glyphs[0], .plain)[7 * cell + 1]);
    try std.testing.expectError(error.UnevenRows, parse(gpa, tall ++ "glyph j\nW\n.\n.\n"));
    const own = try parse(gpa, "shear 3 3 2 2 2 1 1 0 0\n" ++ tall);
    defer gpa.free(own.glyphs);
    const o = shape(own.glyphs[0], .cursive, own.shear);
    try std.testing.expectEqual(@as(Row, 1) << 3, o.bits[0]);
    try std.testing.expectEqual(@as(Row, 1) << 2, o.bits[4]);
    try std.testing.expectError(error.ShearRows, parse(gpa, "shear 1 0\n" ++ tall));
}

pub fn command(ctx: *Ctx, out: *std.Io.Writer, words: []const []const u8) !void {
    if (words.len < 2) return error.Usage;
    const font = try ctx.font_file(words[0]);
    const style = try art.cli.choice(font_face.Face, words[1]);
    const redrawn: ?Font = if (words.len > 2) try ctx.font_file(words[2]) else null;
    const grid: art.Grid = .{
        .w = font.glyphs.len * art.Grid.tile_px,
        .h = art.Grid.tile_px,
        .px = try ctx.arena.alloc(u8, font.glyphs.len * art.Grid.tile_px * art.Grid.tile_px),
    };
    for (font.glyphs, 0..) |glyph, i| {
        const own = if (redrawn) |r| r.find(glyph.ch) else null;
        const glyph_shape = if (own) |o| o.* else shape(glyph, style, font.shear);
        const baked = bake(glyph_shape, style);
        for (0..art.Grid.tile_px) |y| {
            const dest = grid.px[y * grid.w + i * art.Grid.tile_px ..][0..art.Grid.tile_px];
            @memcpy(dest, baked[y * art.Grid.tile_px ..][0..art.Grid.tile_px]);
        }
    }
    try px_sheet.print_legend(out);
    try art.Grid.print(out, grid);
}

pub const commands = [_]PxCommand{
    .{
        .name = "font",
        .args = "<font.txt> <style> [redrawn.txt]",
        .help =
        \\print a letter grid font as cells, one per glyph in file order (agent/tool/px/font.zig:
        \\plain bold gild cursive dark); redrawn: glyphs that replace the style's computed shape
        \\(hand fixed bold)
        ,
        .run = command,
    },
};
