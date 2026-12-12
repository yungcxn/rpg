//! the card binder menu: folio, worn slots, pockets, the lift and turn of a card, the cursor

const std = @import("std");
const card_text = @import("card_text.zig");
const cards = @import("../../cards.zig");
const CardsMenu = @import("../../ui/CardsMenu.zig");
const Game = @import("../../Game.zig");
const Binder = @import("../../cards/Binder.zig");
const text = @import("../../ui/text.zig");
const measure = @import("../../art/base/measure.zig");
const lettering = @import("lettering.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_menu_cards = @import("../../art/menu/cards.zig");
const card_rows = @import("../../art/menu/card_rows.zig");
const engine = @import("engine");

const lift_px = 4;
const arc_px = 8;
const pull_px = 4;
const band_at = [2]f32{ 11, 10 };
const band_px = 104;
const page_y = 158;
const cursor_pad = 2;

pub fn origin(view: [2]f32) [2]f32 {
    return .{
        @floor((view[0] - card_rows.folio_w) / 2),
        @floor((view[1] - card_rows.folio_h) / 2),
    };
}

pub fn pocket_pos(at: [2]f32, j: usize) [2]f32 {
    const column: f32 = @floatFromInt(j % CardsMenu.cols);
    const row: f32 = @floatFromInt(j / CardsMenu.cols);
    return .{
        at[0] + card_rows.pocket_at[0] + card_rows.pocket_pitch[0] * column,
        at[1] + card_rows.pocket_at[1] + card_rows.pocket_pitch[1] * row,
    };
}

pub fn slot_pos(at: [2]f32, k: usize) [2]f32 {
    return .{
        at[0] + card_rows.belt_at[0] + card_rows.belt_pitch * @as(f32, @floatFromInt(k)),
        at[1] + card_rows.belt_at[1],
    };
}

pub fn note_line(note: CardsMenu.Note) []const u8 {
    return switch (note) {
        .not_here => text.lang.binder.not_here,
        .gold_taken => text.lang.binder.gold_taken,
        .pick_slot => text.lang.binder.pick_slot,
    };
}

fn centered(
    out: []engine.layout.Sprite,
    line: []const u8,
    cx: f32,
    y: f32,
    setting: lettering.Ink,
) usize {
    const w: f32 = @floatFromInt(text.layout.line_px(line));
    return lettering.text_at(out, line, cx - @floor(w / 2), y, setting);
}

const about_at = [2]f32{ card_text.about_at[0], card_text.about_at[1] };

fn card_name(out: []engine.layout.Sprite, card: cards.Id, x: f32, y: f32) usize {
    const lines = card_text.name_lines.get(card);
    const plate = card_text.plates.get(card);
    const space: text.layout.Space = .{ .w = plate.w, .h = plate.h };
    const look = card_text.name_look(cards.info(card).gold);
    const dy: f32 = @floatFromInt(plate.y + space.y_of(lines, look));
    const top = y + dy;
    const pitch: f32 = @floatFromInt(look.line);
    const left = x + @as(f32, @floatFromInt(plate.x));
    var n: usize = 0;
    var it = std.mem.splitScalar(u8, lines, '\n');
    var row: f32 = 0;
    while (it.next()) |line| : (row += 1) {
        const dx: f32 = @floatFromInt(space.x_of(line, look, .center));
        const row_y = top + row * pitch;
        n += lettering.text_at(out[n..], line, left + dx, row_y, .{ .plain = look.plain });
    }
    return n;
}

fn face_with_name(out: []engine.layout.Sprite, card: cards.Id, x: f32, y: f32) usize {
    out[0] = art_menu_cards.face(@backingInt(card), x, y);
    return 1 + card_name(out[1..], card, x, y);
}

fn corners(out: []engine.layout.Sprite, x: f32, y: f32, w: f32, h: f32, breathe: f32) usize {
    const size: f32 = art_hud.cursor_px;
    const left = x - cursor_pad - breathe;
    const right = x + w + cursor_pad + breathe - size;
    const top = y - cursor_pad - breathe;
    const bottom = y + h + cursor_pad + breathe - size;
    const at = [4][2]f32{ .{ left, top }, .{ right, top }, .{ left, bottom }, .{ right, bottom } };
    for (art_hud.cursor, at, 0..) |cell, c, i| out[i] = engine.cell.hud(
        @round(c[0]),
        @round(c[1]),
        cell,
    );
    return 4;
}

pub fn draw(out: []engine.layout.Sprite, game: *const Game, view: [2]f32) usize {
    const menu = &game.windows.cards;
    const at = origin(view);
    var n: usize = 0;
    out[n] = art_menu_cards.folio(at[0], at[1]);
    n += 1;
    n += band(out[n..], game, at);
    n += belt(out[n..], game, at);
    n += pockets(out[n..], game, at);
    n += words(out[n..], game, at);
    const page_line = pages_line(menu.page());
    n += centered(out[n..], page_line, at[0] + 178, at[1] + page_y, .{});
    if (menu.anim) |a| n += flying(out[n..], a, at);
    n += cursor(out[n..], game, at);
    return n;
}

fn pages_line(page: u8) []const u8 {
    const lines = comptime blk: {
        var t: [CardsMenu.pages][]const u8 = undefined;
        for (&t, 0..) |*line, i| {
            line.* = std.fmt.comptimePrint(text.lang.binder.page, .{ i + 1, CardsMenu.pages });
        }
        break :blk t;
    };
    return lines[page];
}

fn band(out: []engine.layout.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.windows.cards;
    var buf: [32]u8 = undefined;
    const line = if (menu.note) |note|
        note_line(note)
    else
        std.fmt.bufPrint(&buf, text.lang.binder.worn, .{
            game.cards.worn_count(),
            Binder.slots,
        }) catch unreachable;
    const x = at[0] + band_at[0];
    return lettering.text_at(out, line, x, at[1] + band_at[1], .{ .plain = .gild });
}

fn belt(out: []engine.layout.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.windows.cards;
    var n: usize = 0;
    for (0..Binder.slots) |k| {
        const p = slot_pos(at, k);
        const card = game.cards.worn[k] orelse continue;
        out[n] = art_menu_cards.thumb(@backingInt(card), p[0] + 1, p[1] + 1);
        n += 1;
    }
    if (menu.anim) |a| {
        if (a.way == .wear and a.phase() == .snap and a.t < CardsMenu.anim_ticks - 2) {
            const p = slot_pos(at, a.slot);
            const frame = @backingInt(cards.info(a.card).frame());
            out[n] = art_menu_cards.edge(frame, p[0] + 10, p[1] + 1);
            n += 1;
        }
    }
    return n;
}

fn pockets(out: []engine.layout.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.windows.cards;
    const first = @as(usize, menu.page()) * CardsMenu.per_page;
    var n: usize = 0;
    for (0..CardsMenu.per_page) |j| {
        const index = first + j;
        const card = CardsMenu.card_at(@intCast(index)) orelse break;
        const p = pocket_pos(at, j);
        var buf: [4]u8 = undefined;
        const num = std.fmt.bufPrint(&buf, "{d}", .{index + 1}) catch unreachable;
        n += lettering.text_at(out[n..], num, p[0] + 2, p[1] - 10, .{ .plain = .gild });
        if (!game.cards.owned.contains(card)) continue;
        if (menu.anim) |a| if (a.card == card) continue;
        const lifted: f32 = if (index == menu.pocket and menu.picking == null) -2 else 0;
        n += face_with_name(out[n..], card, p[0] + 1, p[1] + 1 + lifted);
    }
    return n;
}

fn words(out: []engine.layout.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.windows.cards;
    const x = at[0] + about_at[0];
    var y = at[1] + about_at[1];
    const card = CardsMenu.card_at(menu.pocket) orelse return 0;
    var n: usize = 0;
    if (!game.cards.owned.contains(card)) {
        var buf: [16]u8 = undefined;
        const line = std.fmt.bufPrint(&buf, text.lang.binder.pocket, .{menu.pocket + 1}) catch
            unreachable;
        n += lettering.text_at(out[n..], line, x, y, .{ .plain = .gild });
        n += lettering.text_at(out[n..], text.lang.binder.empty, x, y + art_font.line, .{});
        return n;
    }
    n += lettering.text_at(out[n..], text.lang.cards.get(card).name, x, y, .{ .plain = .gild });
    y += art_font.line;
    n += lettering.text_at(out[n..], card_text.kind_lines.get(card), x, y, .{});
    y += art_font.line;
    n += lettering.text_at(out[n..], card_text.about_lines.get(card), x, y, .{});
    return n;
}

fn flying(out: []engine.layout.Sprite, a: CardsMenu.Anim, at: [2]f32) usize {
    const index: usize = @backingInt(a.card);
    const j = index % CardsMenu.per_page;
    const from = pocket_pos(at, j);
    const sx = from[0] + 1;
    const sy = from[1] + 1;
    const slot = slot_pos(at, a.slot);
    const code = @backingInt(a.card);
    switch (a.phase()) {
        .lift => {
            const up = lift_px * eased(@as(f32, @floatFromInt(a.t)) / CardsMenu.lift_ticks);
            return face_with_name(out, a.card, sx, sy - 2 - up);
        },
        .turn => {
            const u = a.t - CardsMenu.lift_ticks;
            const y = sy - 2 - lift_px;
            switch (u) {
                0, 1 => return face_with_name(out, a.card, sx, y),
                2, 3 => out[0] = art_menu_cards.half(code, sx + 11, y),
                4 => {
                    const frame = @backingInt(cards.info(a.card).frame());
                    out[0] = art_menu_cards.edge(frame, sx + 20, y);
                },
                5, 6 => out[0] = art_menu_cards.back_half(sx + 11, y),
                else => out[0] = art_menu_cards.back_thumb(sx + 11, y + 15),
            }
            return 1;
        },
        .slide => {
            const s = @as(f32, @floatFromInt(a.t - CardsMenu.lift_ticks - CardsMenu.turn_ticks)) /
                CardsMenu.slide_ticks;
            const e = eased(s);
            const x0 = sx + 11;
            const y0 = sy - 2 - lift_px + 15;
            const x = x0 + (slot[0] + 1 - x0) * e;
            const y = y0 + (slot[1] + 1 - y0) * e - arc_px * @sin(std.math.pi * s);
            out[0] = art_menu_cards.back_thumb(@round(x), @round(y));
            return 1;
        },
        .snap => return 0,
        .pull, .beat => {
            const t: f32 = @floatFromInt(@min(a.t + 1, CardsMenu.pull_ticks));
            const s = t / CardsMenu.pull_ticks;
            out[0] = art_menu_cards.thumb(code, slot[0] + 1, slot[1] + 1 - pull_px * eased(s));
            return 1;
        },
        .fly => {
            const u = a.t - CardsMenu.pull_ticks - CardsMenu.beat_ticks;
            const s = @as(f32, @floatFromInt(u + 1)) / CardsMenu.fly_ticks;
            const e = eased(s);
            const y0 = slot[1] + 1 - pull_px;
            const x = slot[0] + 1 + (sx + 11 - slot[0] - 1) * e;
            const y = y0 + (sy - 2 + 15 - y0) * e - arc_px * @sin(std.math.pi * s);
            out[0] = art_menu_cards.thumb(code, @round(x), @round(y));
            return 1;
        },
        .flip => {
            const u = a.t - CardsMenu.pull_ticks - CardsMenu.beat_ticks - CardsMenu.fly_ticks;
            out[0] = if (u == 0)
                art_menu_cards.edge(@backingInt(cards.info(a.card).frame()), sx + 20, sy - 2)
            else
                art_menu_cards.half(code, sx + 11, sy - 2);
            return 1;
        },
    }
}

fn eased(t: f32) f32 {
    return t * t * (3 - 2 * t);
}

fn cursor(out: []engine.layout.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.windows.cards;
    const breathe: f32 = @floatFromInt(menu.ticks / 20 % 2);
    if (menu.picking != null) {
        const p = slot_pos(at, menu.slot);
        return corners(out, p[0], p[1], card_rows.slot_w, card_rows.slot_h, breathe);
    }
    const j = menu.pocket % CardsMenu.per_page;
    const p = pocket_pos(at, j);
    return corners(out, p[0], p[1], card_rows.pocket_w, card_rows.pocket_h, breathe);
}

// every language's notes, band lines and card lines fit their page
comptime {
    @setEvalBranchQuota(10_000_000);
    for (text.languages) |l| {
        const b = l.binder;
        const worn = std.fmt.comptimePrint(b.worn, .{ Binder.slots, Binder.slots });
        for ([_][]const u8{ b.not_here, b.gold_taken, b.pick_slot, worn }) |line| {
            if (text.layout.line_px(line) > band_px) @compileError("band line too wide: " ++ line);
        }
        const kinds = card_text.kind_lines_of(l);
        for (std.enums.values(cards.Id)) |card| {
            const kind = kinds.get(card);
            if (text.layout.line_px(kind) > card_text.about_space.w) {
                @compileError("kind line too wide: " ++ kind);
            }
            const name = l.cards.get(card).name;
            if (text.layout.line_px_from(name, .bold) > band_px) {
                @compileError("card name too wide for the band: " ++ name);
            }
        }
    }
}

const narrowest = [2]f32{ @import("engine").frame.base_view[0], 180 };

test "the folio fits the narrowest view and the pockets sit inside it" {
    const t = std.testing;
    const at = origin(narrowest);
    try t.expect(at[0] >= 0 and at[1] >= 0);
    for (0..CardsMenu.per_page) |j| {
        const p = pocket_pos(at, j);
        try t.expect(p[0] + card_rows.pocket_w <= at[0] + card_rows.folio_w);
        try t.expect(p[1] + card_rows.pocket_h <= at[1] + card_rows.folio_h);
    }
    for (0..Binder.slots) |k| {
        const p = slot_pos(at, k);
        try t.expect(p[0] + card_rows.slot_w <= at[0] + 116);
    }
}

test "the binder draws every state inside the narrowest view" {
    const t = std.testing;
    var g = Game.init();
    g.cards.owned = Binder.full();
    g.windows.top = .cards;
    var buf: [1024]engine.layout.Sprite = undefined;
    for (0..cards.count) |i| {
        g.windows.cards.pocket = @intCast(i);
        const n = draw(&buf, &g, narrowest);
        try t.expect(n > 10 and n < 700);
        for (buf[0..n]) |s| {
            try t.expect(s.x < narrowest[0] + 8 and s.y < narrowest[1] + 8);
        }
    }
    for (0..CardsMenu.anim_ticks) |tick| {
        g.windows.cards.anim = .{ .card = .haki, .slot = 1, .t = @intCast(tick) };
        const n = draw(&buf, &g, narrowest);
        try t.expect(n > 10);
    }
    for (0..CardsMenu.off_ticks) |tick| {
        g.windows.cards.anim = .{ .card = .haki, .slot = 1, .t = @intCast(tick), .way = .off };
        const n = draw(&buf, &g, narrowest);
        try t.expect(n > 10);
        for (buf[0..n]) |s| try t.expect(s.x < narrowest[0] + 8 and s.y < narrowest[1] + 8);
    }
}

fn glyph_bounds(list: []const engine.layout.Sprite) [4]f32 {
    var all = [4]f32{ 1e9, 1e9, -1e9, -1e9 };
    for (list) |s| {
        if (!art_font.is_glyph(s.cell)) continue;
        const b = measure.px_bounds(s);
        all = .{ @min(all[0], b[0]), @min(all[1], b[1]), @max(all[2], b[2]), @max(all[3], b[3]) };
    }
    return all;
}

test "card names keep a px to their plate, every card" {
    const t = std.testing;
    var buf: [64]engine.layout.Sprite = undefined;
    for (std.enums.values(cards.Id)) |card| {
        const n = card_name(&buf, card, 100, 50);
        const b = glyph_bounds(buf[0..n]);
        const plate = card_text.plates.get(card);
        const left = 100 + @as(f32, @floatFromInt(plate.x));
        const top = 50 + @as(f32, @floatFromInt(plate.y));
        const right = left + @as(f32, @floatFromInt(plate.w));
        const bottom = top + @as(f32, @floatFromInt(plate.h));
        try t.expect(b[0] - left >= engine.text.margin and right - b[2] >= engine.text.margin);
        try t.expect(b[1] - top >= engine.text.margin and bottom - b[3] >= engine.text.margin);
    }
}

test "the card words keep a px to the left page, every card" {
    const t = std.testing;
    var g = Game.init();
    g.cards.owned = Binder.full();
    var buf: [512]engine.layout.Sprite = undefined;
    const box = card_text.about_box;
    var worst: f32 = 1e9;
    for (std.enums.values(cards.Id)) |card| {
        g.windows.cards.pocket = @intCast(@backingInt(card));
        const n = words(&buf, &g, .{ 0, 0 });
        const b = glyph_bounds(buf[0..n]);
        const bottom: f32 = @floatFromInt(box.y + box.h);
        const right: f32 = @floatFromInt(box.x + box.w);
        worst = @min(worst, bottom - b[3]);
        try t.expect(b[0] - @as(f32, @floatFromInt(box.x)) >= engine.text.margin);
        try t.expect(right - b[2] >= engine.text.margin and bottom - b[3] >= engine.text.margin);
    }
    try t.expect(worst >= engine.text.margin);
}
