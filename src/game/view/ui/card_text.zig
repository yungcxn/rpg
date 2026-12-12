//! the cards' text on their art: name plates and the about box fit into art_menu_cards at
// comptime (rows, lines, breaking and gilding), drawn by binder.zig

const std = @import("std");
const cards = @import("../../cards.zig");
const text = @import("../../ui/text.zig");
const Strings = @import("../../ui/text/Strings.zig");
const measure = @import("../../art/base/measure.zig");
const engine = @import("engine");
const art_font = @import("../../art/font.zig");
const art_menu_cards = @import("../../art/menu/cards.zig");
const card_rows = @import("../../art/menu/card_rows.zig");

pub const max_name_rows = 2;
pub const about_rows = 8;
pub const about_pad = 4;
pub const gold_name_line = art_font.cap + 3;
pub const name_line = art_font.cap + 4;

const card_in_sprite = 2;
const belt_bottom = card_rows.belt_at[1] + card_rows.slot_h;
const folio_seed = [2]u16{
    card_rows.pocket_at[0] / 2,
    belt_bottom + (card_rows.folio_h - belt_bottom) / 2,
};
const plate_seed = [2]u16{
    card_rows.plate_at[0] + card_in_sprite + card_rows.plate_size[0] / 2,
    card_rows.plate_at[1] + card_in_sprite + card_rows.plate_size[1] / 2,
};

pub const about_box = measure.flat_rect(
    .menu,
    art_menu_cards.folio(0, 0).cell,
    folio_seed[0],
    folio_seed[1],
);
pub const about_space: text.layout.Space = .{ .w = about_box.w, .h = about_box.h };
pub const about_at = [2]u16{ about_box.x + about_pad, about_box.y + 1 };

pub const plates = blk: {
    var t: std.EnumArray(cards.Id, measure.Rect) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const cell = art_menu_cards.face(@backingInt(card), 0, 0).cell;
        var rect = measure.flat_rect(.menu, cell, plate_seed[0], plate_seed[1]);
        rect.x -= card_in_sprite;
        rect.y -= card_in_sprite;
        t.set(card, rect);
    }
    break :blk t;
};

// every name plate inside its card, the about box inside the folio: a seed off its flat colour
// floods out of the art
comptime {
    for (plates.values) |p| if (p.w == 0 or p.h == 0 or p.x + p.w > card_rows.card_w or
        p.y + p.h > card_rows.card_h) @compileError("a card's name plate runs off its card");
    const b = about_box;
    if (b.w == 0 or b.h == 0 or b.x + b.w > card_rows.folio_w or b.y + b.h > card_rows.folio_h)
        @compileError("the about box runs off the folio");
}

pub fn name_look(gold: bool) text.Look {
    return .{
        .plain = if (gold) .gild else .dark,
        .line = if (gold) gold_name_line else name_line,
    };
}

pub const name_gild = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(cards.Id, bool) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        t.set(card, i.gold);
    }
    break :blk t;
};

pub const name_lines = name_lines_of(text.lang);

fn name_lines_of(comptime l: *const Strings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    var bad: []const u8 = "";
    for (std.enums.values(cards.Id)) |card| {
        const w = l.cards.get(card);
        const plate = plates.get(card);
        const look = name_look(cards.info(card).gold);
        const strict: text.layout.Space = .{ .w = plate.w, .h = plate.h };
        if (break_name(w.name, w.name_break, strict, look)) |laid| {
            t.set(card, laid);
        } else {
            bad = bad ++ w.name ++ " (no margin), ";
            t.set(card, w.name);
        }
    }
    if (bad.len > 0) @compileError("card names against their plates: " ++ bad);
    return t;
}

fn break_name(
    comptime name: []const u8,
    comptime forced: []const u8,
    comptime space: text.layout.Space,
    comptime look: text.Look,
) ?[]const u8 {
    comptime {
        if (forced.len > 0) return if (space.fits(forced, look, .center)) forced else null;
        if (space.fits(name, look, .center)) return name;

        var best: ?[]const u8 = null;
        var best_px: i32 = std.math.maxInt(i32);
        for (name, 0..) |ch, at| {
            if (ch != '-') continue;
            const split = name[0 .. at + 1] ++ "\n" ++ name[at + 1 ..];
            const px = text.layout.extent(split, look).width();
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

pub const kind_lines = kind_lines_of(text.lang);

pub fn kind_lines_of(comptime l: *const Strings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        const head = l.binder.kinds.get(i.kind);
        const rule: []const u8 = switch (i.rule) {
            .field => |f| l.binder.rule_join ++ l.binder.fields.get(f),
            .bound => |b| l.binder.rule_join ++ l.binder.bounds.get(b),
            else => "",
        };
        const first = if (i.gold) std.fmt.comptimePrint(l.binder.gold, .{head[1]}) else head[0];
        t.set(card, first ++ rule);
    }
    return t;
}

pub const about_lines = about_lines_of(text.lang);

fn about_lines_of(comptime l: *const Strings) std.EnumArray(cards.Id, []const u8) {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    const from: u16 = about_pad;
    const about_y = about_at[1] - about_box.y + 2 * art_font.line;
    for (std.enums.values(cards.Id)) |card| {
        const w = l.cards.get(card);
        const body = about_space.wrap(w.about, .{}, from, about_rows);
        const full = if (cards.info(card).gold)
            body ++ "\n" ++ about_space.wrap(w.catch_line, .{}, from, about_rows)
        else
            body;
        about_space.require_at(from, about_y, full, .{}, "card about " ++ w.name);
        t.set(card, full);
    }
    return t;
}

test "a hyphen stopgap goes once the plate holds the hyphenated name with its margin" {
    const look = name_look(false);
    const plate = plates.get(.featherweight);
    const space: text.layout.Space = .{ .w = plate.w, .h = plate.h };
    const hyphen = "Feather-\nweight";
    const needs = text.layout.extent(hyphen, look).width() + 2 * engine.text.margin;
    errdefer std.debug.print("featherweight with its hyphen needs a plate {d} px wide\n", .{needs});
    try std.testing.expect(!space.fits(hyphen, look, .center));
    const name_break = text.lang.cards.get(.featherweight).name_break;
    try std.testing.expect(space.fits(name_break, look, .center));
}

// every language's card words: present, a catch line on gold cards only, each against its box
comptime {
    for (text.languages) |l| {
        for (std.enums.values(cards.Id)) |card| {
            const w = l.cards.get(card);
            const where = @tagName(card);
            if (w.name.len == 0 or w.about.len == 0) @compileError(where ++ " has no words");
            if (cards.info(card).gold != (w.catch_line.len > 0)) @compileError(where ++ ": catch");
        }
        _ = name_lines_of(l);
        _ = about_lines_of(l);
        _ = kind_lines_of(l);
    }
}
