//! words in the one font: markup picks a style, the pen places glyphs

// the pen and the row breaks over its widths are proven in proofs/Proofs/Wrap.lean
// (tests/vectors.zig ties the model to this code).
const std = @import("std");
const art_font = @import("../art/font.zig");

pub const Style = enum { plain, bold, cursive };
pub const gap = 1;
pub const slant = 2;
pub const kern = 1;
pub const wave_rise = 1;
pub const drop_px = 1;
pub const space = gap + art_font.space;

comptime {
    for (art_font.cursive, art_font.upright) |cursive, upright| {
        if (cursive > upright + slant + art_font.cursive_lead) {
            @compileError("a cursive glyph past slant");
        }
    }
}

pub const Pen = struct {
    x: u16 = 0,
    right: u16 = 0,
    prev: ?Style = null,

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

pub fn toggle(current: Style, marked: Style) Style {
    return if (current == marked) .plain else marked;
}

pub fn width(glyph: u8, style: Style) u8 {
    return if (style == .bold) art_font.bold[glyph] else art_font.upright[glyph];
}

pub fn word_px(word: []const u8, style: *Style) u16 {
    var pen: Pen = .{};
    for (word) |ch| {
        if (marker(ch)) |marked| {
            style.* = toggle(style.*, marked);
            continue;
        }

        const glyph = art_font.glyph_index(ch) orelse continue;
        _ = pen.put(width(glyph, style.*), style.*);
    }
    return pen.right;
}

pub fn line_px(line: []const u8) u16 {
    return line_px_from(line, .plain);
}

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

pub fn check(comptime text: []const u8) void {
    comptime var style: Style = .plain;
    inline for (text) |ch| {
        if (comptime marker(ch)) |marked| {
            if (style != .plain and style != marked) {
                @compileError("a style run inside another in: " ++ text);
            }
            style = toggle(style, marked);
        } else if (ch != ' ' and ch != '\n' and art_font.glyph_index(ch) == null) {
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
    const a = art_font.glyph_index('a').?;
    try std.testing.expectEqual(@as(u16, art_font.upright[a]), word_px("a", &s));
    try std.testing.expectEqual(@as(u16, art_font.bold[a]), word_px("*a", &s));
    try std.testing.expectEqual(Style.bold, s);
    try std.testing.expectEqual(@as(u16, art_font.bold[a]), word_px("a*", &s));
    try std.testing.expectEqual(Style.plain, s);
    const two = 2 * @as(u16, art_font.upright[a]) + space;
    try std.testing.expectEqual(two, line_px("a a"));
}
