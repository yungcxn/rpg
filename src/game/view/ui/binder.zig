//! the card binder menu: folio, worn slots, pockets, the lift and turn of a card, the cursor

const std = @import("std");
const engine_ease = @import("engine:ease.zig");
const card_text = @import("card_text.zig");
const cards = @import("../../cards.zig");
const UiCardsMenu = @import("../../ui/CardsMenu.zig");
const Game = @import("../../Game.zig");
const CardsBinder = @import("../../cards/Binder.zig");
const ui_text = @import("../../ui/text.zig");
const art_base_measure = @import("../../art/base/measure.zig");
const lettering = @import("lettering.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_menu_cards = @import("../../art/menu/cards.zig");
const art_menu_card_rows = @import("../../art/menu/card_rows.zig");
const engine_frame = @import("engine:frame.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_text = @import("engine:text.zig");

const lift_px = 4;
const arc_px = 8;
const pull_px = 4;
const band_at = [2]f32{ 11, 10 };
const band_px = 104;
const page_y = 158;
const cursor_pad = 2;

pub fn origin(view: [2]f32) [2]f32 {
    return .{
        @floor((view[0] - art_menu_card_rows.folio_w) / 2),
        @floor((view[1] - art_menu_card_rows.folio_h) / 2),
    };
}

pub fn pocket_pos(at: [2]f32, pocket: usize) [2]f32 {
    const column: f32 = @floatFromInt(pocket % UiCardsMenu.cols);
    const row: f32 = @floatFromInt(pocket / UiCardsMenu.cols);
    return .{
        at[0] + art_menu_card_rows.pocket_at[0] + art_menu_card_rows.pocket_pitch[0] * column,
        at[1] + art_menu_card_rows.pocket_at[1] + art_menu_card_rows.pocket_pitch[1] * row,
    };
}

pub fn slot_pos(at: [2]f32, slot: usize) [2]f32 {
    return .{
        at[0] + art_menu_card_rows.belt_at[0] + art_menu_card_rows.belt_pitch * @as(
            f32,
            @floatFromInt(slot),
        ),
        at[1] + art_menu_card_rows.belt_at[1],
    };
}

pub fn note_line(note: UiCardsMenu.Note) []const u8 {
    return switch (note) {
        .not_here => ui_text.lang.binder.not_here,
        .gold_taken => ui_text.lang.binder.gold_taken,
        .pick_slot => ui_text.lang.binder.pick_slot,
    };
}

fn centered(
    out: []engine_shaders_layout.Sprite,
    line: []const u8,
    center_x: f32,
    y: f32,
    setting: lettering.Ink,
) usize {
    const width: f32 = @floatFromInt(ui_text.layout.line_px(line));
    return lettering.text_at(out, line, center_x - @floor(width / 2), y, setting);
}

const about_at = [2]f32{ card_text.about_at[0], card_text.about_at[1] };

fn card_name(out: []engine_shaders_layout.Sprite, card: cards.Id, x: f32, y: f32) usize {
    const lines = card_text.name_lines.get(card);
    const plate = card_text.plates.get(card);
    const space: ui_text.layout.Space = .{ .w = plate.w, .h = plate.h };
    const look = card_text.name_look(cards.info(card).gold);
    const dy: f32 = @floatFromInt(plate.y + space.y_of(lines, look));
    const top = y + dy;
    const pitch: f32 = @floatFromInt(look.line);
    const left = x + @as(f32, @floatFromInt(plate.x));
    var n: usize = 0;
    var rows = std.mem.splitScalar(u8, lines, '\n');
    var row: f32 = 0;
    while (rows.next()) |line| : (row += 1) {
        const dx: f32 = @floatFromInt(space.x_of(line, look, .center));
        const row_y = top + row * pitch;
        n += lettering.text_at(out[n..], line, left + dx, row_y, .{ .plain = look.plain });
    }
    return n;
}

fn face_with_name(out: []engine_shaders_layout.Sprite, card: cards.Id, x: f32, y: f32) usize {
    out[0] = art_menu_cards.face(@backingInt(card), x, y);
    return 1 + card_name(out[1..], card, x, y);
}

fn corners(
    out: []engine_shaders_layout.Sprite,
    x: f32,
    y: f32,
    width: f32,
    height: f32,
    breathe: f32,
) usize {
    const size: f32 = art_hud.cursor_px;
    const left = x - cursor_pad - breathe;
    const right = x + width + cursor_pad + breathe - size;
    const top = y - cursor_pad - breathe;
    const bottom = y + height + cursor_pad + breathe - size;
    const spots = [4][2]f32{
        .{ left, top },
        .{ right, top },
        .{ left, bottom },
        .{ right, bottom },
    };
    for (art_hud.cursor, spots, 0..) |cell, spot, i| {
        out[i] = engine_sheet_cell.hud(@round(spot[0]), @round(spot[1]), cell);
    }
    return 4;
}

pub fn draw(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiCardsMenu,
    binder: *const CardsBinder,
    view: [2]f32,
) usize {
    const at = origin(view);
    var n: usize = 0;
    out[n] = art_menu_cards.folio(at[0], at[1]);
    n += 1;
    n += band(out[n..], menu, binder, at);
    n += belt(out[n..], menu, binder, at);
    n += pockets(out[n..], menu, binder, at);
    n += words(out[n..], menu, binder, at);
    const page_line = pages_line(menu.page());
    n += centered(out[n..], page_line, at[0] + 178, at[1] + page_y, .{});
    if (menu.anim) |anim| n += flying(out[n..], anim, at);
    n += cursor(out[n..], menu, at);
    return n;
}

fn pages_line(page: u8) []const u8 {
    const lines = comptime blk: {
        var table: [UiCardsMenu.pages][]const u8 = undefined;
        for (&table, 0..) |*line, i| {
            line.* = std.fmt.comptimePrint(ui_text.lang.binder.page, .{ i + 1, UiCardsMenu.pages });
        }
        break :blk table;
    };
    return lines[page];
}

fn band(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiCardsMenu,
    binder: *const CardsBinder,
    at: [2]f32,
) usize {
    var buf: [32]u8 = undefined;
    const line = if (menu.note) |note|
        note_line(note)
    else
        std.fmt.bufPrint(&buf, ui_text.lang.binder.worn, .{
            binder.worn_count(),
            CardsBinder.slots,
        }) catch unreachable;
    const x = at[0] + band_at[0];
    return lettering.text_at(out, line, x, at[1] + band_at[1], .{ .plain = .gild });
}

fn belt(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiCardsMenu,
    binder: *const CardsBinder,
    at: [2]f32,
) usize {
    var n: usize = 0;
    for (0..CardsBinder.slots) |slot| {
        const spot = slot_pos(at, slot);
        const card = binder.worn[slot] orelse continue;
        out[n] = art_menu_cards.thumb(@backingInt(card), spot[0] + 1, spot[1] + 1);
        n += 1;
    }
    if (menu.anim) |anim| {
        const snapping_on = anim.way == .wear and anim.phase() == .snap;
        if (snapping_on and anim.t < UiCardsMenu.anim_ticks - 2) {
            const spot = slot_pos(at, anim.slot);
            const frame = @backingInt(cards.info(anim.card).frame());
            out[n] = art_menu_cards.edge(frame, spot[0] + 10, spot[1] + 1);
            n += 1;
        }
    }
    return n;
}

fn pockets(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiCardsMenu,
    binder: *const CardsBinder,
    at: [2]f32,
) usize {
    const first = @as(usize, menu.page()) * UiCardsMenu.per_page;
    var n: usize = 0;
    for (0..UiCardsMenu.per_page) |nth| {
        const index = first + nth;
        const card = UiCardsMenu.card_at(@intCast(index)) orelse break;
        const spot = pocket_pos(at, nth);
        var buf: [4]u8 = undefined;
        const num = std.fmt.bufPrint(&buf, "{d}", .{index + 1}) catch unreachable;
        n += lettering.text_at(out[n..], num, spot[0] + 2, spot[1] - 10, .{ .plain = .gild });
        if (!binder.owned.contains(card)) continue;
        if (menu.anim) |anim| if (anim.card == card) continue;
        const lifted: f32 = if (index == menu.pocket and menu.picking == null) -2 else 0;
        n += face_with_name(out[n..], card, spot[0] + 1, spot[1] + 1 + lifted);
    }
    return n;
}

fn words(
    out: []engine_shaders_layout.Sprite,
    menu: *const UiCardsMenu,
    binder: *const CardsBinder,
    at: [2]f32,
) usize {
    const x = at[0] + about_at[0];
    var y = at[1] + about_at[1];
    const card = UiCardsMenu.card_at(menu.pocket) orelse return 0;
    var n: usize = 0;
    if (!binder.owned.contains(card)) {
        var buf: [16]u8 = undefined;
        const line = std.fmt.bufPrint(&buf, ui_text.lang.binder.pocket, .{menu.pocket + 1}) catch
            unreachable;
        n += lettering.text_at(out[n..], line, x, y, .{ .plain = .gild });
        n += lettering.text_at(out[n..], ui_text.lang.binder.empty, x, y + art_font.line, .{});
        return n;
    }
    n += lettering.text_at(
        out[n..],
        ui_text.lang.card_texts.get(card).name,
        x,
        y,
        .{ .plain = .gild },
    );
    y += art_font.line;
    n += lettering.text_at(out[n..], card_text.kind_lines.get(card), x, y, .{});
    y += art_font.line;
    n += lettering.text_at(out[n..], card_text.about_lines.get(card), x, y, .{});
    return n;
}

fn flying(out: []engine_shaders_layout.Sprite, anim: UiCardsMenu.Anim, at: [2]f32) usize {
    const index: usize = @backingInt(anim.card);
    const nth = index % UiCardsMenu.per_page;
    const from = pocket_pos(at, nth);
    const start_x = from[0] + 1;
    const start_y = from[1] + 1;
    const slot = slot_pos(at, anim.slot);
    const code = @backingInt(anim.card);
    switch (anim.phase()) {
        .lift => {
            const lifted = @as(f32, @floatFromInt(anim.t)) / UiCardsMenu.lift_ticks;
            const up = lift_px * engine_ease.smoothstep(lifted);
            return face_with_name(out, anim.card, start_x, start_y - 2 - up);
        },
        .turn => {
            const tick = anim.t - UiCardsMenu.lift_ticks;
            const y = start_y - 2 - lift_px;
            switch (tick) {
                0, 1 => return face_with_name(out, anim.card, start_x, y),
                2, 3 => out[0] = art_menu_cards.half(code, start_x + 11, y),
                4 => {
                    const frame = @backingInt(cards.info(anim.card).frame());
                    out[0] = art_menu_cards.edge(frame, start_x + 20, y);
                },
                5, 6 => out[0] = art_menu_cards.back_half(start_x + 11, y),
                else => out[0] = art_menu_cards.back_thumb(start_x + 11, y + 15),
            }
            return 1;
        },
        .slide => {
            const slid = anim.t - UiCardsMenu.lift_ticks - UiCardsMenu.turn_ticks;
            const share = @as(f32, @floatFromInt(slid)) / UiCardsMenu.slide_ticks;
            const ease = engine_ease.smoothstep(share);
            const from_x = start_x + 11;
            const from_y = start_y - 2 - lift_px + 15;
            const x = from_x + (slot[0] + 1 - from_x) * ease;
            const y = from_y + (slot[1] + 1 - from_y) * ease - arc_px * @sin(std.math.pi * share);
            out[0] = art_menu_cards.back_thumb(@round(x), @round(y));
            return 1;
        },
        .snap => return 0,
        .pull, .beat => {
            const ticks: f32 = @floatFromInt(@min(anim.t + 1, UiCardsMenu.pull_ticks));
            const share = ticks / UiCardsMenu.pull_ticks;
            const pulled = pull_px * engine_ease.smoothstep(share);
            out[0] = art_menu_cards.thumb(code, slot[0] + 1, slot[1] + 1 - pulled);
            return 1;
        },
        .fly => {
            const tick = anim.t - UiCardsMenu.pull_ticks - UiCardsMenu.beat_ticks;
            const share = @as(f32, @floatFromInt(tick + 1)) / UiCardsMenu.fly_ticks;
            const ease = engine_ease.smoothstep(share);
            const from_y = slot[1] + 1 - pull_px;
            const x = slot[0] + 1 + (start_x + 11 - slot[0] - 1) * ease;
            const flown_y = from_y + (start_y - 2 + 15 - from_y) * ease;
            const y = flown_y - arc_px * @sin(std.math.pi * share);
            out[0] = art_menu_cards.thumb(code, @round(x), @round(y));
            return 1;
        },
        .flip => {
            const tick =
                anim.t - UiCardsMenu.pull_ticks - UiCardsMenu.beat_ticks - UiCardsMenu.fly_ticks;
            const frame = @backingInt(cards.info(anim.card).frame());
            out[0] = if (tick == 0)
                art_menu_cards.edge(frame, start_x + 20, start_y - 2)
            else
                art_menu_cards.half(code, start_x + 11, start_y - 2);
            return 1;
        },
    }
}

fn cursor(out: []engine_shaders_layout.Sprite, menu: *const UiCardsMenu, at: [2]f32) usize {
    const breathe: f32 = @floatFromInt(menu.ticks / 20 % 2);
    if (menu.picking != null) {
        const spot = slot_pos(at, menu.slot);
        return corners(
            out,
            spot[0],
            spot[1],
            art_menu_card_rows.slot_w,
            art_menu_card_rows.slot_h,
            breathe,
        );
    }
    const nth = menu.pocket % UiCardsMenu.per_page;
    const spot = pocket_pos(at, nth);
    return corners(
        out,
        spot[0],
        spot[1],
        art_menu_card_rows.pocket_w,
        art_menu_card_rows.pocket_h,
        breathe,
    );
}

// every language's notes, band lines and card lines fit their page
comptime {
    @setEvalBranchQuota(10_000_000);
    for (ui_text.languages) |lang| {
        const binder = lang.binder;
        const worn = std.fmt.comptimePrint(binder.worn, .{ CardsBinder.slots, CardsBinder.slots });
        for ([_][]const u8{ binder.not_here, binder.gold_taken, binder.pick_slot, worn }) |line| {
            if (ui_text.layout.line_px(line) > band_px) @compileError("band line too wide: " ++
                line);
        }
        const kinds = card_text.kind_lines_of(lang);
        for (std.enums.values(cards.Id)) |card| {
            const kind = kinds.get(card);
            if (ui_text.layout.line_px(kind) > card_text.about_space.w) {
                @compileError("kind line too wide: " ++ kind);
            }
            const name = lang.card_texts.get(card).name;
            if (ui_text.layout.line_px_from(name, .bold) > band_px) {
                @compileError("card name too wide for the band: " ++ name);
            }
        }
    }
}

const narrowest = [2]f32{ engine_frame.base_view[0], 180 };

test "the folio fits the narrowest view and the pockets sit inside it" {
    const t = std.testing;
    const at = origin(narrowest);
    try t.expect(at[0] >= 0 and at[1] >= 0);
    for (0..UiCardsMenu.per_page) |nth| {
        const spot = pocket_pos(at, nth);
        try t.expect(spot[0] + art_menu_card_rows.pocket_w <= at[0] + art_menu_card_rows.folio_w);
        try t.expect(spot[1] + art_menu_card_rows.pocket_h <= at[1] + art_menu_card_rows.folio_h);
    }
    for (0..CardsBinder.slots) |slot| {
        const spot = slot_pos(at, slot);
        try t.expect(spot[0] + art_menu_card_rows.slot_w <= at[0] + 116);
    }
}

test "the binder draws every state inside the narrowest view" {
    const t = std.testing;
    var game = Game.init();
    game.cards.owned = CardsBinder.full();
    game.windows.top = .cards;
    var buf: [1024]engine_shaders_layout.Sprite = undefined;
    for (0..cards.count) |i| {
        game.windows.cards.pocket = @intCast(i);
        const n = draw(&buf, &game.windows.cards, &game.cards, narrowest);
        try t.expect(n > 10 and n < 700);
        for (buf[0..n]) |sprite| {
            try t.expect(sprite.x < narrowest[0] + 8 and sprite.y < narrowest[1] + 8);
        }
    }
    for (0..UiCardsMenu.anim_ticks) |tick| {
        game.windows.cards.anim = .{ .card = .haki, .slot = 1, .t = @intCast(tick) };
        const n = draw(&buf, &game.windows.cards, &game.cards, narrowest);
        try t.expect(n > 10);
    }
    for (0..UiCardsMenu.off_ticks) |tick| {
        game.windows.cards.anim = .{ .card = .haki, .slot = 1, .t = @intCast(tick), .way = .off };
        const n = draw(&buf, &game.windows.cards, &game.cards, narrowest);
        try t.expect(n > 10);
        for (buf[0..n]) |sprite| {
            try t.expect(sprite.x < narrowest[0] + 8 and sprite.y < narrowest[1] + 8);
        }
    }
}

fn glyph_bounds(list: []const engine_shaders_layout.Sprite) [4]f32 {
    var all = [4]f32{ 1e9, 1e9, -1e9, -1e9 };
    for (list) |sprite| {
        if (!art_font.is_glyph(sprite.cell)) continue;
        const bounds = art_base_measure.px_bounds(sprite);
        all = .{
            @min(all[0], bounds[0]),
            @min(all[1], bounds[1]),
            @max(all[2], bounds[2]),
            @max(all[3], bounds[3]),
        };
    }
    return all;
}

test "card names keep a px to their plate, every card" {
    const t = std.testing;
    var buf: [64]engine_shaders_layout.Sprite = undefined;
    for (std.enums.values(cards.Id)) |card| {
        const n = card_name(&buf, card, 100, 50);
        const bounds = glyph_bounds(buf[0..n]);
        const plate = card_text.plates.get(card);
        const left = 100 + @as(f32, @floatFromInt(plate.x));
        const top = 50 + @as(f32, @floatFromInt(plate.y));
        const right = left + @as(f32, @floatFromInt(plate.w));
        const bottom = top + @as(f32, @floatFromInt(plate.h));
        try t.expect(bounds[0] - left >= engine_text.margin);
        try t.expect(right - bounds[2] >= engine_text.margin);
        try t.expect(bounds[1] - top >= engine_text.margin);
        try t.expect(bottom - bounds[3] >= engine_text.margin);
    }
}

test "the card words keep a px to the left page, every card" {
    const t = std.testing;
    var game = Game.init();
    game.cards.owned = CardsBinder.full();
    var buf: [512]engine_shaders_layout.Sprite = undefined;
    const box = card_text.about_box;
    var worst: f32 = 1e9;
    for (std.enums.values(cards.Id)) |card| {
        game.windows.cards.pocket = @intCast(@backingInt(card));
        const n = words(&buf, &game.windows.cards, &game.cards, .{ 0, 0 });
        const bounds = glyph_bounds(buf[0..n]);
        const bottom: f32 = @floatFromInt(box.y + box.h);
        const right: f32 = @floatFromInt(box.x + box.w);
        worst = @min(worst, bottom - bounds[3]);
        try t.expect(bounds[0] - @as(f32, @floatFromInt(box.x)) >= engine_text.margin);
        try t.expect(right - bounds[2] >= engine_text.margin);
        try t.expect(bottom - bounds[3] >= engine_text.margin);
    }
    try t.expect(worst >= engine_text.margin);
}
