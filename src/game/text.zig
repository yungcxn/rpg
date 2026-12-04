// words in the one font: markup picks a style (*bold*, _cursive_), the pen places glyphs.
// the pen and the row breaks over its widths are proven in proofs/Proofs/Wrap.lean
// (tests/vectors.zig ties the model to this code).
const std = @import("std");
const art = @import("art.zig");

pub const Style = enum { plain, bold, cursive };
// px between two glyphs of a word, px a cursive glyph leans past its width, the extra px
// after a cursive run inside a word (its x-height letters lean 1; slant would read as a
// space), px between two words of a row
pub const gap = 1;
pub const slant = 2;
pub const kern = 1;
pub const space = gap + art.font.space;

// the baked cursive leans at most `slant` past a glyph's box (the wrap model's overhang)
comptime {
    for (art.font.cursive, art.font.upright) |cursive, upright| {
        if (cursive > upright + slant + art.font.cursive_lead) {
            @compileError("a cursive glyph past slant");
        }
    }
}

pub const Pen = struct {
    // where the next glyph goes, the drawn right edge so far
    x: u16 = 0,
    right: u16 = 0,
    prev: ?Style = null,

    // the x of a glyph `glyph_width` px wide set in `style` after the ones before it
    pub fn put(self: *Pen, glyph_width: u8, style: Style) u16 {
        if (self.prev == .cursive and style != .cursive) self.x += kern;

        const glyph_x = self.x;
        self.x += glyph_width + gap;
        self.right = glyph_x + glyph_width + @as(u16, if (style == .cursive) slant else 0);
        self.prev = style;
        return glyph_x;
    }
};

pub fn marker(ch: u8) ?Style {
    return switch (ch) {
        '*' => .bold,
        '_' => .cursive,
        else => null,
    };
}

// the style after a marker: it opens its run or closes it
pub fn toggle(current: Style, marked: Style) Style {
    return if (current == marked) .plain else marked;
}

pub fn width(glyph: u8, style: Style) u8 {
    return if (style == .bold) art.font.bold[glyph] else art.font.upright[glyph];
}

// px of a word (no spaces) set from `style`, which markers in it switch
pub fn word_px(word: []const u8, style: *Style) u16 {
    var pen: Pen = .{};
    for (word) |ch| {
        if (marker(ch)) |marked| {
            style.* = toggle(style.*, marked);
            continue;
        }

        const glyph = art.glyph_index(ch) orelse continue;
        _ = pen.put(width(glyph, style.*), style.*);
    }
    return pen.right;
}

// px of a line of words (markup allowed), as the rows lay them
pub fn line_px(line: []const u8) u16 {
    return line_px_from(line, .plain);
}

// px of a line set in a bold face throughout (gild headings and names)
pub fn bold_px(line: []const u8) u16 {
    return line_px_from(line, .bold);
}

fn line_px_from(line: []const u8, from: Style) u16 {
    var style = from;
    var px: u16 = 0;
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    var first = true;
    while (words.next()) |word| {
        if (!first) px += space;
        px += word_px(word, &style);
        first = false;
    }
    return px;
}

// every char has a glyph or is a space, a row break or a marker; runs close by the end
pub fn check(comptime text: []const u8) void {
    comptime var style: Style = .plain;
    inline for (text) |ch| {
        if (comptime marker(ch)) |marked| {
            if (style != .plain and style != marked) {
                @compileError("a style run inside another in: " ++ text);
            }
            style = toggle(style, marked);
        } else if (ch != ' ' and ch != '\n' and art.glyph_index(ch) == null) {
            @compileError("no glyph for '" ++ [_]u8{ch} ++ "' in: " ++ text);
        }
    }
    if (style != .plain) @compileError("a style run left open in: " ++ text);
}

test "pen: gaps between glyphs, the cursive lean at a run's end" {
    var pen: Pen = .{};
    try std.testing.expectEqual(@as(u16, 0), pen.put(4, .plain));
    try std.testing.expectEqual(@as(u16, 5), pen.put(3, .cursive));
    try std.testing.expectEqual(@as(u16, 10), pen.right);
    try std.testing.expectEqual(@as(u16, 9), pen.put(2, .cursive));
    try std.testing.expectEqual(@as(u16, 13), pen.put(1, .bold));
    try std.testing.expectEqual(@as(u16, 14), pen.right);
}

test "words: markers take no px, styles carry over to the next word" {
    var s: Style = .plain;
    const a = art.glyph_index('a').?;
    try std.testing.expectEqual(@as(u16, art.font.upright[a]), word_px("a", &s));
    try std.testing.expectEqual(@as(u16, art.font.bold[a]), word_px("*a", &s));
    try std.testing.expectEqual(Style.bold, s);
    try std.testing.expectEqual(@as(u16, art.font.bold[a]), word_px("a*", &s));
    try std.testing.expectEqual(Style.plain, s);
    const two = 2 * @as(u16, art.font.upright[a]) + space;
    try std.testing.expectEqual(two, line_px("a a"));
}
