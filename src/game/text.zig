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
    for (art.font.cursive, art.font.upright) |c, u| {
        if (c > u + slant + art.font.cursive_lead) @compileError("a cursive glyph past slant");
    }
}

pub const Pen = struct {
    // where the next glyph goes, the drawn right edge so far
    x: u16 = 0,
    right: u16 = 0,
    prev: ?Style = null,

    // the x of a glyph `w` px wide set in `s` after the ones before it
    pub fn put(p: *Pen, w: u8, s: Style) u16 {
        if (p.prev == .cursive and s != .cursive) p.x += kern;
        const x = p.x;
        p.x += w + gap;
        p.right = x + w + @as(u16, if (s == .cursive) slant else 0);
        p.prev = s;
        return x;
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
pub fn toggle(cur: Style, m: Style) Style {
    return if (cur == m) .plain else m;
}

pub fn width(i: u8, s: Style) u8 {
    return if (s == .bold) art.font.bold[i] else art.font.upright[i];
}

// px of a word (no spaces) set from style `s`, which markers in it switch
pub fn word_px(word: []const u8, s: *Style) u16 {
    var pen: Pen = .{};
    for (word) |ch| {
        if (marker(ch)) |m| {
            s.* = toggle(s.*, m);
            continue;
        }
        const i = art.glyph_index(ch) orelse continue;
        _ = pen.put(width(i, s.*), s.*);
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
    var s = from;
    var px: u16 = 0;
    var words = std.mem.tokenizeScalar(u8, line, ' ');
    var first = true;
    while (words.next()) |w| {
        if (!first) px += space;
        px += word_px(w, &s);
        first = false;
    }
    return px;
}

// every char has a glyph or is a space, a row break or a marker; runs close by the end
pub fn check(comptime t: []const u8) void {
    comptime var s: Style = .plain;
    inline for (t) |ch| {
        if (comptime marker(ch)) |m| {
            if (s != .plain and s != m) @compileError("a style run inside another in: " ++ t);
            s = toggle(s, m);
        } else if (ch != ' ' and ch != '\n' and art.glyph_index(ch) == null) {
            @compileError("no glyph for '" ++ [_]u8{ch} ++ "' in: " ++ t);
        }
    }
    if (s != .plain) @compileError("a style run left open in: " ++ t);
}

test "pen: gaps between glyphs, the cursive lean at a run's end" {
    var p: Pen = .{};
    try std.testing.expectEqual(@as(u16, 0), p.put(4, .plain));
    try std.testing.expectEqual(@as(u16, 5), p.put(3, .cursive));
    try std.testing.expectEqual(@as(u16, 10), p.right);
    try std.testing.expectEqual(@as(u16, 9), p.put(2, .cursive));
    try std.testing.expectEqual(@as(u16, 13), p.put(1, .bold));
    try std.testing.expectEqual(@as(u16, 14), p.right);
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
