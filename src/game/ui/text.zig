//! the game's font for engine_text: markup styles, looks, glyph widths and inked boxes

const std = @import("std");
const engine_text = @import("engine:text.zig");
const art_font = @import("../art/font.zig");
const art_base_font_face = @import("../art/base/font_face.zig");
const art_base_ink = @import("../art/base/ink.zig");
const TextStrings = @import("text/Strings.zig");
const build_options = @import("build_options");

pub const layout = engine_text.Layout(@This());

// every language file (kb/design/code.txt strings): its code and its strings
const files = .{@import("text/en.zig")};

/// the fit checks hold over all of them
pub const languages = blk: {
    var out: [files.len]*const TextStrings = undefined;
    for (files, &out) |file, *l| l.* = &file.strings;
    break :blk out;
};

/// the language the game shows: the build option -Dlang=<code>, English by default
pub const lang = blk: {
    var known: []const u8 = "";
    for (files) |file| {
        if (std.mem.eql(u8, file.code, build_options.lang)) break :blk &file.strings;
        known = known ++ " " ++ file.code;
    }
    @compileError("-Dlang=" ++ build_options.lang ++ " is no language; there are:" ++ known);
};

pub const Style = enum { plain, bold, cursive };
pub const gap = 1;
pub const slant = 2;
pub const kern = 1;
pub const wave_rise = 1;
pub const drop_px = 1;
pub const space = gap + art_font.space;
pub const glyph_count = art_font.chars.len;

// the faces a box draws its plain and bold runs in; drop: letters may sink a px as they type
pub const Look = struct {
    plain: art_base_font_face.Face = .plain,
    bold: art_base_font_face.Face = .bold,
    drop: bool = false,
    line: u8 = art_font.line,
};

comptime {
    for (art_font.cursive, art_font.upright) |cursive, upright| {
        if (cursive > upright + slant + art_font.cursive_lead) {
            @compileError("a cursive glyph past slant");
        }
    }
}

pub fn marker(letter: u8) ?Style {
    return switch (letter) {
        '*' => .bold,
        '_' => .cursive,
        else => null,
    };
}

pub fn glyph_index(letter: u8) ?u8 {
    return art_font.glyph_index(letter);
}

pub fn width(glyph: u8, style: Style) u8 {
    return if (style == .bold) art_font.bold[glyph] else art_font.upright[glyph];
}

// a gild plain face is drawn on bold widths
pub fn pen_style(style: Style, look: Look) Style {
    return if (style == .plain and look.plain == .gild) .bold else style;
}

pub fn lean(style: Style) u8 {
    return if (style == .cursive) slant else 0;
}

pub fn lead(style: Style) i32 {
    return if (style == .cursive) art_font.cursive_lead else 0;
}

// a cursive run waves a px up
pub fn rise(style: Style) i32 {
    return if (style == .cursive) wave_rise else 0;
}

pub fn drop(look: Look) i32 {
    return if (look.drop) drop_px else 0;
}

// bold in the bold face glints gild along the run
pub fn faces(style: Style, look: Look) [2]?art_base_font_face.Face {
    return switch (style) {
        .plain => .{ look.plain, null },
        .bold => .{ look.bold, if (look.bold == .bold) .gild else null },
        .cursive => .{ .cursive, null },
    };
}

const Inked = struct { x0: u8, x1: u8, y0: u8, y1: u8 };

const inked = blk: {
    @setEvalBranchQuota(100_000);
    var table: std.EnumArray(art_base_font_face.Face, [glyph_count]Inked) = .initUndefined();
    for (std.enums.values(art_base_font_face.Face)) |face| {
        var row: [glyph_count]Inked = undefined;
        for (&row, 0..) |*box_of, i| {
            const ink = art_base_ink.tile(i, art_font.rows.get(face));
            box_of.* = .{ .x0 = ink.x0, .x1 = ink.x1, .y0 = ink.y0, .y1 = ink.y1 };
        }
        table.set(face, row);
    }
    break :blk table;
};

pub fn box(face: art_base_font_face.Face, glyph: usize) Inked {
    // FIXME perf: release copies the face's 280 B row per glyph (extent: mov edx,0x118; call
    //   memcpy); callers keycap indents, binder card names, skilltree tag and board; debug ~4.5 KB
    //   per box call
    //   fix: `inked.getPtrConst(face)[glyph]`
    //   gain: 5.5-6.1 -> 3.0 ns a char release, 86 -> 56 debug (probe/micro-view/ui): ~0.3 us
    //   release, 3-4 us debug a menu frame
    return inked.get(face)[glyph];
}

test "words: markers take no px, styles carry over to the next word" {
    var style: Style = .plain;
    const letter_a = art_font.glyph_index('a').?;
    try std.testing.expectEqual(@as(u16, art_font.upright[letter_a]), layout.word_px("a", &style));
    try std.testing.expectEqual(@as(u16, art_font.bold[letter_a]), layout.word_px("*a", &style));
    try std.testing.expectEqual(Style.bold, style);
    try std.testing.expectEqual(@as(u16, art_font.bold[letter_a]), layout.word_px("a*", &style));
    try std.testing.expectEqual(Style.plain, style);
    const two = 2 * @as(u16, art_font.upright[letter_a]) + space;
    try std.testing.expectEqual(two, layout.line_px("a a"));
}

test "extent: a shadow face reaches one px past the pen, a dark one does not" {
    const letter_a = art_font.glyph_index('A').?;
    const pen: i32 = width(letter_a, .plain);
    try std.testing.expectEqual(pen + 1, layout.extent("A", .{}).right);
    try std.testing.expectEqual(pen, layout.extent("A", .{ .plain = .dark }).right);
}
