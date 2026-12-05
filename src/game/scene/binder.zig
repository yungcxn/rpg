// the card binder menu: the tan folio, the belt strip of 3 worn slots on the left page with the
// selected card's words under it, 4 numbered pockets on the right page, the lift, turn and slide
// of a card into its slot, the cursor. screen sprites in this order, the world is not drawn
const std = @import("std");
const art = @import("../art.zig");
const Game = @import("../Game.zig");
const Cards = @import("../cards.zig");
const text = @import("../text.zig");
const ink = @import("ink.zig");

const Menu = Cards.Menu;
const Card = Cards.Card;
const parts = art.card_parts;

const lift_px = 4;
const arc_px = 8;
const text_at = [2]f32{ 10, 62 };
const band_at = [2]f32{ 11, 10 };
const band_px = 104;
const page_y = 156;
const cursor_pad = 2;

pub fn origin(view: [2]f32) [2]f32 {
    return .{
        @floor((view[0] - parts.folio_w) / 2),
        @floor((view[1] - parts.folio_h) / 2),
    };
}

pub fn pocket_pos(at: [2]f32, j: usize) [2]f32 {
    return .{
        at[0] + parts.pocket_at[0] + parts.pocket_pitch[0] * @as(f32, @floatFromInt(j % Menu.cols)),
        at[1] + parts.pocket_at[1] + parts.pocket_pitch[1] * @as(f32, @floatFromInt(j / Menu.cols)),
    };
}

pub fn slot_pos(at: [2]f32, k: usize) [2]f32 {
    return .{
        at[0] + parts.belt_at[0] + parts.belt_pitch * @as(f32, @floatFromInt(k)),
        at[1] + parts.belt_at[1],
    };
}

pub fn note_line(note: Menu.Note) []const u8 {
    return switch (note) {
        .not_here => "Swap at a well or rest",
        .gold_taken => "One gold card at a time",
        .pick_slot => "Pick a slot",
    };
}

fn centered(out: []art.Sprite, line: []const u8, cx: f32, y: f32, setting: ink.Ink) usize {
    const w: f32 = @floatFromInt(text.line_px(line));
    return ink.text_at(out, line, cx - @floor(w / 2), y, setting);
}

fn card_name(out: []art.Sprite, card: Card, x: f32, y: f32) usize {
    const gold = Cards.info_mod.name_gild.get(card);
    const lines = Cards.name_lines.get(card);
    const plate_gold = Cards.info(card).gold;
    const setting: ink.Ink = .{
        .plain = if (gold) .gild else if (plate_gold) .plain else .dark,
    };
    const rows: f32 = @floatFromInt(std.mem.count(u8, lines, "\n") + 1);
    const top = y + parts.plate_at[1] + (if (rows == 1) @as(f32, 7) else 2);
    const cx = x + parts.plate_at[0] + parts.plate_size[0] / 2;
    var n: usize = 0;
    var it = std.mem.splitScalar(u8, lines, '\n');
    var row: f32 = 0;
    while (it.next()) |line| : (row += 1) {
        const px: f32 = @floatFromInt(if (gold) text.bold_px(line) else text.line_px(line));
        n += ink.text_at(out[n..], line, cx - @floor(px / 2), top + row * art.font.line, setting);
    }
    return n;
}

fn face_with_name(out: []art.Sprite, card: Card, x: f32, y: f32) usize {
    out[0] = parts.face(@backingInt(card), x, y);
    return 1 + card_name(out[1..], card, x, y);
}

fn corners(out: []art.Sprite, x: f32, y: f32, w: f32, h: f32, breathe: f32) usize {
    const size: f32 = art.cursor_px;
    const left = x - cursor_pad - breathe;
    const right = x + w + cursor_pad + breathe - size;
    const top = y - cursor_pad - breathe;
    const bottom = y + h + cursor_pad + breathe - size;
    const at = [4][2]f32{ .{ left, top }, .{ right, top }, .{ left, bottom }, .{ right, bottom } };
    for (art.cursor, at, 0..) |cell, c, i| out[i] = art.hud(@round(c[0]), @round(c[1]), cell);
    return 4;
}

pub fn draw(out: []art.Sprite, game: *const Game, view: [2]f32) usize {
    const menu = &game.cards_menu;
    const at = origin(view);
    var n: usize = 0;
    out[n] = parts.folio(at[0], at[1]);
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
        var t: [Menu.pages][]const u8 = undefined;
        for (&t, 0..) |*line, i| {
            line.* = std.fmt.comptimePrint("Page {d} of {d}", .{ i + 1, Menu.pages });
        }
        break :blk t;
    };
    return lines[page];
}

fn band(out: []art.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.cards_menu;
    var buf: [32]u8 = undefined;
    const line = if (menu.note) |note|
        note_line(note)
    else
        std.fmt.bufPrint(&buf, "Worn {d} of {d}", .{ game.cards.worn_count(), Cards.slots }) catch
            unreachable;
    return ink.text_at(out, line, at[0] + band_at[0], at[1] + band_at[1], .{ .plain = .gild });
}

fn belt(out: []art.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.cards_menu;
    var n: usize = 0;
    for (0..Cards.slots) |k| {
        const p = slot_pos(at, k);
        const card = game.cards.worn[k] orelse continue;
        out[n] = parts.thumb(@backingInt(card), p[0] + 1, p[1] + 1);
        n += 1;
    }
    if (menu.anim) |a| {
        if (a.phase() == .snap and a.t < Menu.anim_ticks - 2) {
            const p = slot_pos(at, a.slot);
            out[n] = parts.edge(@backingInt(Cards.info(a.card).frame()), p[0] + 10, p[1] + 1);
            n += 1;
        }
    }
    return n;
}

fn pockets(out: []art.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.cards_menu;
    const first = @as(usize, menu.page()) * Menu.per_page;
    var n: usize = 0;
    for (0..Menu.per_page) |j| {
        const index = first + j;
        const card = Menu.card_at(@intCast(index)) orelse break;
        const p = pocket_pos(at, j);
        var buf: [4]u8 = undefined;
        const num = std.fmt.bufPrint(&buf, "{d}", .{index + 1}) catch unreachable;
        n += ink.text_at(out[n..], num, p[0] + 2, p[1] - 12, .{ .plain = .gild });
        if (!game.cards.owned.contains(card)) continue;
        if (menu.anim) |a| if (a.card == card) continue;
        const lifted: f32 = if (index == menu.pocket and menu.picking == null) -2 else 0;
        n += face_with_name(out[n..], card, p[0] + 1, p[1] + 1 + lifted);
    }
    return n;
}

fn words(out: []art.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.cards_menu;
    const x = at[0] + text_at[0];
    var y = at[1] + text_at[1];
    const card = Menu.card_at(menu.pocket) orelse return 0;
    var n: usize = 0;
    if (!game.cards.owned.contains(card)) {
        var buf: [16]u8 = undefined;
        const line = std.fmt.bufPrint(&buf, "Pocket {d}", .{menu.pocket + 1}) catch unreachable;
        n += ink.text_at(out[n..], line, x, y, .{ .plain = .gild });
        n += ink.text_at(out[n..], "Empty", x, y + art.font.line, .{});
        return n;
    }
    n += ink.text_at(out[n..], Cards.info(card).name, x, y, .{ .plain = .gild });
    y += art.font.line;
    n += ink.text_at(out[n..], Cards.info_mod.kind_lines.get(card), x, y, .{});
    y += art.font.line;
    n += ink.text_at(out[n..], Cards.about_lines.get(card), x, y, .{});
    return n;
}

fn flying(out: []art.Sprite, a: Menu.Anim, at: [2]f32) usize {
    const index: usize = @backingInt(a.card);
    const j = index % Menu.per_page;
    const from = pocket_pos(at, j);
    const sx = from[0] + 1;
    const sy = from[1] + 1;
    const slot = slot_pos(at, a.slot);
    const code = @backingInt(a.card);
    switch (a.phase()) {
        .lift => {
            const up = lift_px * eased(@as(f32, @floatFromInt(a.t)) / Menu.lift_ticks);
            return face_with_name(out, a.card, sx, sy - 2 - up);
        },
        .turn => {
            const u = a.t - Menu.lift_ticks;
            const y = sy - 2 - lift_px;
            switch (u) {
                0, 1 => return face_with_name(out, a.card, sx, y),
                2, 3 => out[0] = parts.half(code, sx + 11, y),
                4 => out[0] = parts.edge(@backingInt(Cards.info(a.card).frame()), sx + 20, y),
                5, 6 => out[0] = parts.back_half(sx + 11, y),
                else => out[0] = parts.back_thumb(sx + 11, y + 15),
            }
            return 1;
        },
        .slide => {
            const s = @as(f32, @floatFromInt(a.t - Menu.lift_ticks - Menu.turn_ticks)) /
                Menu.slide_ticks;
            const e = eased(s);
            const x0 = sx + 11;
            const y0 = sy - 2 - lift_px + 15;
            const x = x0 + (slot[0] + 1 - x0) * e;
            const y = y0 + (slot[1] + 1 - y0) * e - arc_px * @sin(std.math.pi * s);
            out[0] = parts.back_thumb(@round(x), @round(y));
            return 1;
        },
        .snap => return 0,
    }
}

fn eased(t: f32) f32 {
    return t * t * (3 - 2 * t);
}

fn cursor(out: []art.Sprite, game: *const Game, at: [2]f32) usize {
    const menu = &game.cards_menu;
    const breathe: f32 = @floatFromInt(menu.ticks / 20 % 2);
    if (menu.picking != null) {
        const p = slot_pos(at, menu.slot);
        return corners(out, p[0], p[1], parts.slot_w, parts.slot_h, breathe);
    }
    const j = menu.pocket % Menu.per_page;
    const p = pocket_pos(at, j);
    return corners(out, p[0], p[1], parts.pocket_w, parts.pocket_h, breathe);
}

test "every note, band line and card line fits its page" {
    const t = std.testing;
    inline for (std.enums.values(Menu.Note)) |note| {
        try t.expect(text.line_px(note_line(note)) <= band_px);
    }
    try t.expect(text.line_px("Worn 3 of 3") <= band_px);
    for (std.enums.values(Card)) |card| {
        try t.expect(text.line_px(Cards.info_mod.kind_lines.get(card)) <= Cards.info_mod.text_px);
        try t.expect(text.bold_px(Cards.info(card).name) <= band_px);
    }
}

test "the folio fits the narrowest view and the pockets sit inside it" {
    const t = std.testing;
    const at = origin(.{ 240, 180 });
    try t.expectEqual(@as(f32, 0), at[0]);
    for (0..Menu.per_page) |j| {
        const p = pocket_pos(at, j);
        try t.expect(p[0] + parts.pocket_w <= parts.folio_w);
        try t.expect(p[1] + parts.pocket_h <= parts.folio_h);
    }
    for (0..Cards.slots) |k| {
        const p = slot_pos(at, k);
        try t.expect(p[0] + parts.slot_w <= 116);
    }
}

test "the binder draws every state inside the narrowest view" {
    const t = std.testing;
    var g = Game.init(&@import("../world.zig").overworld);
    g.cards.owned = Cards.full();
    g.cards_open = true;
    var buf: [1024]art.Sprite = undefined;
    for (0..Cards.count) |i| {
        g.cards_menu.pocket = @intCast(i);
        const n = draw(&buf, &g, .{ 240, 180 });
        try t.expect(n > 10 and n < 700);
        for (buf[0..n]) |s| {
            try t.expect(s.x < 240 + 8 and s.y < 180 + 8);
        }
    }
    for (0..Menu.anim_ticks) |tick| {
        g.cards_menu.anim = .{ .card = .haki, .slot = 1, .t = @intCast(tick) };
        const n = draw(&buf, &g, .{ 240, 180 });
        try t.expect(n > 10);
    }
}
