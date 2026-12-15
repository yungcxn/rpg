//! the cards' text on their art: name plates and the about box fit into art_menu_cards at
// comptime (rows, lines, breaking and gilding), drawn by binder.zig

const std = @import("std");
const cards = @import("../../cards.zig");
const ui_text = @import("../../ui/text.zig");
const UiTextStrings = @import("../../ui/text/Strings.zig");
const art_base_measure = @import("../../art/base/measure.zig");
const engine_text = @import("engine:text.zig");
const art_font = @import("../../art/font.zig");
const art_menu_cards = @import("../../art/menu/cards.zig");
const art_menu_card_rows = @import("../../art/menu/card_rows.zig");

pub const max_name_rows = 2;
pub const about_rows = 8;
pub const about_pad = 4;
pub const gold_name_line = art_font.cap + 3;
pub const name_line = art_font.cap + 4;

const card_in_sprite = 2;
const belt_bottom = art_menu_card_rows.belt_at[1] + art_menu_card_rows.slot_h;
const folio_seed = [2]u16{
    art_menu_card_rows.pocket_at[0] / 2,
    belt_bottom + (art_menu_card_rows.folio_h - belt_bottom) / 2,
};
const plate_seed = [2]u16{
    art_menu_card_rows.plate_at[0] + card_in_sprite + art_menu_card_rows.plate_size[0] / 2,
    art_menu_card_rows.plate_at[1] + card_in_sprite + art_menu_card_rows.plate_size[1] / 2,
};

pub const about_box = art_base_measure.flat_rect(
    .menu,
    art_menu_cards.folio(0, 0).cell,
    folio_seed[0],
    folio_seed[1],
);
pub const about_space: ui_text.layout.Space = .{ .w = about_box.w, .h = about_box.h };
pub const about_at = [2]u16{ about_box.x + about_pad, about_box.y + 1 };

pub const plates = blk: {
    var table: std.EnumArray(cards.Id, art_base_measure.Rect) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const cell = art_menu_cards.face(@backingInt(card), 0, 0).cell;
        var rect = art_base_measure.flat_rect(.menu, cell, plate_seed[0], plate_seed[1]);
        rect.x -= card_in_sprite;
        rect.y -= card_in_sprite;
        table.set(card, rect);
    }
    break :blk table;
};

// every name plate inside its card, the about box inside the folio: a seed off its flat colour
// floods out of the art
comptime {
    for (plates.values) |plate| {
        const empty = plate.w == 0 or plate.h == 0;
        const wide = plate.x + plate.w > art_menu_card_rows.card_w or plate.y + plate.h >
            art_menu_card_rows.card_h;
        if (empty or wide) @compileError("a card's name plate runs off its card");
    }
    const box = about_box;
    const box_empty = box.w == 0 or box.h == 0;
    const box_wide =
        box.x + box.w > art_menu_card_rows.folio_w or box.y + box.h > art_menu_card_rows.folio_h;
    if (box_empty or box_wide) @compileError("the about box runs off the folio");
}

pub fn name_look(gold: bool) ui_text.Look {
    return .{
        .plain = if (gold) .gild else .dark,
        .line = if (gold) gold_name_line else name_line,
    };
}

pub const name_gild = blk: {
    @setEvalBranchQuota(1_000_000);
    var table: std.EnumArray(cards.Id, bool) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| table.set(card, cards.info(card).gold);
    break :blk table;
};

pub const name_lines = name_lines_of(ui_text.lang);

fn name_lines_of(comptime lang: *const UiTextStrings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(10_000_000);
    var table: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    var bad: []const u8 = "";
    for (std.enums.values(cards.Id)) |card| {
        const words = lang.card_texts.get(card);
        const plate = plates.get(card);
        const look = name_look(cards.info(card).gold);
        const strict: ui_text.layout.Space = .{ .w = plate.w, .h = plate.h };
        if (break_name(words.name, words.name_break, strict, look)) |laid| {
            table.set(card, laid);
        } else {
            bad = bad ++ words.name ++ " (no margin), ";
            table.set(card, words.name);
        }
    }
    if (bad.len > 0) @compileError("card names against their plates: " ++ bad);
    return table;
}

fn break_name(
    comptime name: []const u8,
    comptime forced: []const u8,
    comptime space: ui_text.layout.Space,
    comptime look: ui_text.Look,
) ?[]const u8 {
    comptime {
        if (forced.len > 0) return if (space.fits(forced, look, .center)) forced else null;
        if (space.fits(name, look, .center)) return name;

        var best: ?[]const u8 = null;
        var best_px: i32 = std.math.maxInt(i32);
        for (name, 0..) |ch, at| {
            if (ch != '-') continue;
            const split = name[0 .. at + 1] ++ "\n" ++ name[at + 1 ..];
            const px = ui_text.layout.extent(split, look).width();
            if (space.fits(split, look, .center) and px < best_px) {
                best = split;
                best_px = px;
            }
        }
        if (best != null) return best;

        const laid = space.try_wrap(name, look, null, max_name_rows) catch return null;
        return if (space.fits(laid, look, .center)) laid else null;
    }
}

pub const kind_lines = kind_lines_of(ui_text.lang);

pub fn kind_lines_of(comptime lang: *const UiTextStrings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(1_000_000);
    var table: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const card_info = cards.info(card);
        const head = lang.binder.kinds.get(card_info.kind);
        const rule: []const u8 = switch (card_info.rule) {
            .field => |field| lang.binder.rule_join ++ lang.binder.fields.get(field),
            .bound => |bound| lang.binder.rule_join ++ lang.binder.bounds.get(bound),
            else => "",
        };
        const first = if (card_info.gold)
            std.fmt.comptimePrint(lang.binder.gold, .{head[1]})
        else
            head[0];
        table.set(card, first ++ rule);
    }
    return table;
}

pub const about_lines = about_lines_of(ui_text.lang);

fn about_lines_of(comptime lang: *const UiTextStrings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(10_000_000);
    var table: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    const from: u16 = about_pad;
    const about_y = about_at[1] - about_box.y + 2 * art_font.line;
    for (std.enums.values(cards.Id)) |card| {
        const words = lang.card_texts.get(card);
        const body = about_space.wrap(words.about, .{}, from, about_rows);
        const full = if (cards.info(card).gold)
            body ++ "\n" ++ about_space.wrap(words.catch_line, .{}, from, about_rows)
        else
            body;
        about_space.require_at(from, about_y, full, .{}, "card about " ++ words.name);
        table.set(card, full);
    }
    return table;
}

test "a hyphen stopgap goes once the plate holds the hyphenated name with its margin" {
    const look = name_look(false);
    const plate = plates.get(.featherweight);
    const space: ui_text.layout.Space = .{ .w = plate.w, .h = plate.h };
    const hyphen = "Feather-\nweight";
    const needs = ui_text.layout.extent(hyphen, look).width() + 2 * engine_text.margin;
    errdefer std.debug.print("featherweight with its hyphen needs a plate {d} px wide\n", .{needs});
    try std.testing.expect(!space.fits(hyphen, look, .center));
    const name_break = ui_text.lang.card_texts.get(.featherweight).name_break;
    try std.testing.expect(space.fits(name_break, look, .center));
}

// every language's card words: present, a catch line on gold cards only, each against its box
comptime {
    for (ui_text.languages) |lang| {
        for (std.enums.values(cards.Id)) |card| {
            const words = lang.card_texts.get(card);
            const where = @tagName(card);
            const wordless = words.name.len == 0 or words.about.len == 0;
            if (wordless) @compileError(where ++ " has no words");
            const has_catch = words.catch_line.len > 0;
            if (cards.info(card).gold != has_catch) @compileError(where ++ ": catch");
        }
        _ = name_lines_of(lang);
        _ = about_lines_of(lang);
        _ = kind_lines_of(lang);
    }
}
