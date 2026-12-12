//! glyph sprites of text: markup, word wrap, typing, static, glint and wave

const std = @import("std");
const dialogue = @import("../../ui/dialogue.zig");
const text = @import("../../ui/text.zig");
const art_font = @import("../../art/font.zig");
const font_faces = @import("../../art/base/font_faces.zig");
const art_hud = @import("../../art/hud.zig");
const engine = @import("engine");
const speakers = @import("../../audio/speakers.zig");

const drop_ticks = 2;

const static_ahead = 3;
const static_ticks = 2;

const glint_step = 2;
const glint_len = 3;
const glint_every = 90;

pub const wave_step = 4;
const wave_len = 2;
pub const wave_every = 16;

pub const Ink = struct {
    plain: font_faces.Face = .plain,
    bold: font_faces.Face = .bold,
    tick: u32 = 0,
    typing: ?Typing = null,
    scroll: u8 = 0,
};

pub const Typing = struct { ticks: u32, voice: dialogue.Voice, pace: speakers.Pace = .{} };

pub fn text_at(out: []engine.layout.Sprite, words: []const u8, x: f32, y: f32, setting: Ink) usize {
    var n: usize = 0;
    var style: text.Style = .plain;
    var row: u8 = 0;
    var word_x = x;
    var pen: text.Pen = .{};
    var shows: u32 = 0;
    var ahead: u8 = 0;
    var glyph_count: i64 = 0;
    for (words) |ch| {
        var age: ?u32 = null;
        if (setting.typing) |typing| {
            shows += dialogue.cost(ch, typing.pace);
            if (shows <= typing.ticks) age = typing.ticks - shows;
            shows += dialogue.pause(ch, typing.pace);
        }
        if (ch == '\n' or ch == ' ') {
            word_x += @floatFromInt(pen.right + text.space);
            if (ch == '\n') {
                row += 1;
                word_x = x;
            }
            pen = .{};
            continue;
        }
        if (text.marker(ch)) |marker| {
            style = text.toggle(style, marker);
            continue;
        }
        const glyph_id = art_font.glyph_index(ch) orelse continue;
        const plain_gild = style == .plain and setting.plain == .gild;
        const width_style: text.Style = if (plain_gild) .bold else style;
        const put = pen.put(text.width(glyph_id, width_style), style);
        const glyph_x = word_x + @as(f32, @floatFromInt(put));
        const row_px = @as(u32, row) * art_font.line;
        const row_y = y + @as(f32, @floatFromInt(row_px)) - @as(f32, @floatFromInt(setting.scroll));
        glyph_count += 1;
        if (setting.scroll > 4 * @as(u32, row) + 2) continue;
        if (setting.typing != null and age == null) {
            if (setting.typing.?.voice != .machine or ahead == static_ahead) break;
            ahead += 1;
            const static_at = setting.tick / static_ticks + @as(u32, @intCast(glyph_count));
            const static_frame = static_at % art_hud.static.len;
            out[n] = engine.cell.hud(glyph_x, row_y, art_hud.static[static_frame]);
            n += 1;
            continue;
        }
        var draw_y = row_y;
        var face = setting.plain;
        var draw_x = glyph_x;
        switch (style) {
            .plain => {},
            .bold => {
                face = setting.bold;
                const sweep = @mod(@as(i64, setting.tick / glint_step) - glyph_count, glint_every);
                if (face == .bold and sweep < glint_len) face = .gild;
            },
            .cursive => {
                face = .cursive;
                draw_x -= art_font.cursive_lead;
                const wave = @mod(@as(i64, setting.tick / wave_step) - glyph_count, wave_every);
                if (wave < wave_len) draw_y -= text.wave_rise;
            },
        }
        const person = setting.typing != null and setting.typing.?.voice == .person;
        if (person and age.? < drop_ticks) draw_y += text.drop_px;
        out[n] = engine.cell.hud(draw_x, draw_y, art_font.glyph(glyph_id, face));
        n += 1;
    }

    return n;
}

test "text: words where the pen puts them, cursive leaning left, markers drawn as nothing" {
    const t = std.testing;
    var buf: [16]engine.layout.Sprite = undefined;
    const n = text_at(&buf, "Ab _cd_ e", 10, 20, .{});
    try t.expectEqual(@as(usize, 5), n);
    const a = art_font.glyph_index('A').?;
    const b = art_font.glyph_index('b').?;
    const c = art_font.glyph_index('c').?;
    try t.expectEqual(@as(f32, 10), buf[0].x);
    try t.expectEqual(10 + @as(f32, @floatFromInt(art_font.upright[a] + text.gap)), buf[1].x);
    const word2 = 10 + @as(f32, @floatFromInt(text.line_px("Ab") + text.space));
    try t.expectEqual(word2 - art_font.cursive_lead, buf[2].x);
    try t.expectEqual(art_font.glyph(c, .cursive), buf[2].cell);
    try t.expectEqual(art_font.glyph(b, .plain), buf[1].cell);
    const word3 = word2 + @as(f32, @floatFromInt(text.line_px("_cd_") + text.space));
    try t.expectEqual(word3, buf[4].x);
}

test "text: a person's letters drop in, a mob's static runs ahead, a turn scrolls out" {
    const t = std.testing;
    var buf: [32]engine.layout.Sprite = undefined;
    const person: Ink = .{ .typing = .{ .ticks = 2 * dialogue.letter_ticks, .voice = .person } };
    const shown = text_at(&buf, "Hello", 0, 0, person);
    try t.expectEqual(@as(usize, 2), shown);
    try t.expectEqual(@as(f32, 0), buf[0].y);
    try t.expectEqual(@as(f32, 1), buf[1].y);
    const mob: Ink = .{ .typing = .{ .ticks = dialogue.letter_ticks, .voice = .machine } };
    const n = text_at(&buf, "Clunk sold", 0, 0, mob);
    try t.expectEqual(@as(usize, 1 + static_ahead), n);
    for (buf[1..n]) |s| try t.expect(std.mem.indexOfScalar(u32, &art_hud.static, s.cell) != null);
    const page = "One\nTwo\nSix";
    try t.expectEqual(@as(usize, 9), text_at(&buf, page, 0, 0, .{ .scroll = 2 }));
    try t.expectEqual(@as(usize, 6), text_at(&buf, page, 0, 0, .{ .scroll = 4 }));
    try t.expectEqual(@as(f32, art_font.line - 4), buf[0].y);
}

test "fit's extent of every look matches the px these sprites draw" {
    const fit = @import("../../ui/text/fit.zig");
    const samples = [_][]const u8{
        "Ag", "Hello, _world_ and *bold*", "Grain\nAgainst", "x _y_z", "*Feather*weight _j_",
    };
    const looks = [_]fit.Look{ .{}, .{ .plain = .gild }, .{ .plain = .dark }, .{ .drop = true } };
    var buf: [64]engine.layout.Sprite = undefined;
    for (looks) |look| for (samples) |sample| {
        const setting: Ink = .{ .plain = look.plain, .bold = look.bold };
        const n = text_at(&buf, sample, 0, 0, setting);
        var want = [4]f32{ 1e9, 1e9, -1e9, -1e9 };
        for (buf[0..n]) |s| {
            const b = fit.px_bounds(s);
            want[0] = @min(want[0], b[0]);
            want[1] = @min(want[1], b[1]);
            want[2] = @max(want[2], b[2]);
            want[3] = @max(want[3], b[3]);
        }
        const e = fit.extent(sample, look);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[0])), e.left);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[2])), e.right);
        try std.testing.expect(e.top <= @as(i32, @intFromFloat(want[1])));
        try std.testing.expect(e.bottom >= @as(i32, @intFromFloat(want[3])));
    };
}
