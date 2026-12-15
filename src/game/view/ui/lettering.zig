//! glyph sprites of text: markup, word wrap, typing, static, glint and wave

const std = @import("std");
const ui_dialogue = @import("../../ui/dialogue.zig");
const ui_text = @import("../../ui/text.zig");
const art_font = @import("../../art/font.zig");
const art_base_font_faces = @import("../../art/base/font_faces.zig");
const art_hud = @import("../../art/hud.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const ui_speakers = @import("../../ui/speakers.zig");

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
    plain: art_base_font_faces.Face = .plain,
    bold: art_base_font_faces.Face = .bold,
    tick: u32 = 0,
    typing: ?Typing = null,
    scroll: u8 = 0,
};

pub const Typing = struct { ticks: u32, voice: ui_dialogue.Voice, pace: ui_speakers.Pace = .{} };

pub fn text_at(
    out: []engine_shaders_layout.Sprite,
    words: []const u8,
    x: f32,
    y: f32,
    setting: Ink,
) usize {
    var n: usize = 0;
    const look: ui_text.Look = .{ .plain = setting.plain, .bold = setting.bold };
    var walk: ui_text.layout.Walk = .{ .chars = words, .look = look };
    var shows: u32 = 0;
    var ahead: u8 = 0;
    var glyph_count: i64 = 0;
    while (walk.next()) |at| {
        var age: ?u32 = null;
        if (setting.typing) |typing| {
            shows += ui_dialogue.cost(at.ch, typing.pace);
            if (shows <= typing.ticks) age = typing.ticks - shows;
            shows += ui_dialogue.pause(at.ch, typing.pace);
        }
        const glyph_id = at.glyph orelse continue;
        const glyph_x = x + @as(f32, @floatFromInt(at.x));
        const row_px = @as(u32, at.row) * art_font.line;
        const row_y = y + @as(f32, @floatFromInt(row_px)) - @as(f32, @floatFromInt(setting.scroll));
        glyph_count += 1;
        if (setting.scroll > 4 * @as(u32, at.row) + 2) continue;
        if (setting.typing != null and age == null) {
            if (setting.typing.?.voice != .machine or ahead == static_ahead) break;
            ahead += 1;
            const static_at = setting.tick / static_ticks + @as(u32, @intCast(glyph_count));
            const static_frame = static_at % art_hud.static.len;
            out[n] = engine_sheet_cell.hud(glyph_x, row_y, art_hud.static[static_frame]);
            n += 1;
            continue;
        }
        var draw_y = row_y;
        var face = setting.plain;
        var draw_x = glyph_x;
        switch (at.style) {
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
                if (wave < wave_len) draw_y -= ui_text.wave_rise;
            },
        }
        const person = setting.typing != null and setting.typing.?.voice == .person;
        if (person and age.? < drop_ticks) draw_y += ui_text.drop_px;
        out[n] = engine_sheet_cell.hud(draw_x, draw_y, art_font.glyph(glyph_id, face));
        n += 1;
    }

    return n;
}

test "text: words where the pen puts them, cursive leaning left, markers drawn as nothing" {
    const t = std.testing;
    var buf: [16]engine_shaders_layout.Sprite = undefined;
    const n = text_at(&buf, "Ab _cd_ e", 10, 20, .{});
    try t.expectEqual(@as(usize, 5), n);
    const upper_a = art_font.glyph_index('A').?;
    const lower_b = art_font.glyph_index('b').?;
    const lower_c = art_font.glyph_index('c').?;
    try t.expectEqual(@as(f32, 10), buf[0].x);
    try t.expectEqual(
        10 + @as(f32, @floatFromInt(art_font.upright[upper_a] + ui_text.gap)),
        buf[1].x,
    );
    const word2 = 10 + @as(f32, @floatFromInt(ui_text.layout.line_px("Ab") + ui_text.space));
    try t.expectEqual(word2 - art_font.cursive_lead, buf[2].x);
    try t.expectEqual(art_font.glyph(lower_c, .cursive), buf[2].cell);
    try t.expectEqual(art_font.glyph(lower_b, .plain), buf[1].cell);
    const word3 = word2 + @as(f32, @floatFromInt(ui_text.layout.line_px("_cd_") + ui_text.space));
    try t.expectEqual(word3, buf[4].x);
}

test "text: a person's letters drop in, a mob's static runs ahead, a turn scrolls out" {
    const t = std.testing;
    var buf: [32]engine_shaders_layout.Sprite = undefined;
    const person: Ink = .{ .typing = .{ .ticks = 2 * ui_dialogue.letter_ticks, .voice = .person } };
    const shown = text_at(&buf, "Hello", 0, 0, person);
    try t.expectEqual(@as(usize, 2), shown);
    try t.expectEqual(@as(f32, 0), buf[0].y);
    try t.expectEqual(@as(f32, 1), buf[1].y);
    const mob: Ink = .{ .typing = .{ .ticks = ui_dialogue.letter_ticks, .voice = .machine } };
    const n = text_at(&buf, "Clunk sold", 0, 0, mob);
    try t.expectEqual(@as(usize, 1 + static_ahead), n);
    for (buf[1..n]) |sprite| {
        try t.expect(std.mem.indexOfScalar(u32, &art_hud.static, sprite.cell) != null);
    }
    const page = "One\nTwo\nSix";
    try t.expectEqual(@as(usize, 9), text_at(&buf, page, 0, 0, .{ .scroll = 2 }));
    try t.expectEqual(@as(usize, 6), text_at(&buf, page, 0, 0, .{ .scroll = 4 }));
    try t.expectEqual(@as(f32, art_font.line - 4), buf[0].y);
}

test "fit's extent of every look matches the px these sprites draw" {
    const samples = [_][]const u8{
        "Ag", "Hello, _world_ and *bold*", "Grain\nAgainst", "x _y_z", "*Feather*weight _j_",
    };
    const looks = [_]ui_text.Look{
        .{},
        .{ .plain = .gild },
        .{ .plain = .dark },
        .{ .drop = true },
    };
    var buf: [64]engine_shaders_layout.Sprite = undefined;
    for (looks) |look| for (samples) |sample| {
        const setting: Ink = .{ .plain = look.plain, .bold = look.bold };
        const n = text_at(&buf, sample, 0, 0, setting);
        var want = [4]f32{ 1e9, 1e9, -1e9, -1e9 };
        for (buf[0..n]) |sprite| {
            const bounds = @import("../../art/base/measure.zig").px_bounds(sprite);
            want[0] = @min(want[0], bounds[0]);
            want[1] = @min(want[1], bounds[1]);
            want[2] = @max(want[2], bounds[2]);
            want[3] = @max(want[3], bounds[3]);
        }
        const extent = ui_text.layout.extent(sample, look);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[0])), extent.left);
        try std.testing.expectEqual(@as(i32, @intFromFloat(want[2])), extent.right);
        try std.testing.expect(extent.top <= @as(i32, @intFromFloat(want[1])));
        try std.testing.expect(extent.bottom >= @as(i32, @intFromFloat(want[3])));
    };
}
