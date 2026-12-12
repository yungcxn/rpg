//! the cards' text on their art: name plates and the about box fit into art_menu_cards at
// comptime (rows, lines, breaking and gilding), drawn by binder.zig

const std = @import("std");
const cards = @import("../../cards.zig");
const text = @import("../../ui/text.zig");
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

pub const name_lines = blk: {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    var bad: []const u8 = "";
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        const plate = plates.get(card);
        const look = name_look(i.gold);
        const strict: text.layout.Space = .{ .w = plate.w, .h = plate.h };
        if (break_name(i.name, i.name_break, strict, look)) |laid| {
            t.set(card, laid);
        } else {
            bad = bad ++ i.name ++ " (no margin), ";
            t.set(card, i.name);
        }
    }
    if (bad.len > 0) @compileError("card names against their plates: " ++ bad);
    break :blk t;
};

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

pub const kind_lines = blk: {
    @setEvalBranchQuota(1_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        const head = switch (i.kind) {
            .trigger => [2][]const u8{ "Trigger", "trigger" },
            .constant => [2][]const u8{ "Constant", "constant" },
            .field => [2][]const u8{ "Field", "field" },
            .bound => [2][]const u8{ "Bound", "bound" },
            .gold => unreachable,
        };
        const rule: []const u8 = switch (i.rule) {
            .field => |f| switch (f) {
                .tall_plants => ", tall plants",
                .night => ", night",
            },
            .bound => |b| ", " ++ @tagName(b),
            else => "",
        };
        const first = if (i.gold) "Gold " ++ head[1] else head[0];
        t.set(card, first ++ rule);
    }
    break :blk t;
};

pub const about_lines = blk: {
    @setEvalBranchQuota(10_000_000);
    var t: std.EnumArray(cards.Id, []const u8) = .initUndefined();
    const from: u16 = about_pad;
    const about_y = about_at[1] - about_box.y + 2 * art_font.line;
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        const body = about_space.wrap(i.about, .{}, from, about_rows);
        const full = if (i.gold)
            body ++ "\n" ++ about_space.wrap(i.catch_line, .{}, from, about_rows)
        else
            body;
        about_space.require_at(from, about_y, full, .{}, "card about " ++ i.name);
        if (i.gold != (i.catch_line.len > 0)) @compileError("a catch for gold only: " ++ i.name);
        t.set(card, full);
    }
    break :blk t;
};

test "a hyphen stopgap goes once the plate holds the hyphenated name with its margin" {
    const look = name_look(false);
    const plate = plates.get(.featherweight);
    const space: text.layout.Space = .{ .w = plate.w, .h = plate.h };
    const hyphen = "Feather-\nweight";
    const needs = text.layout.extent(hyphen, look).width() + 2 * engine.text.margin;
    errdefer std.debug.print("featherweight with its hyphen needs a plate {d} px wide\n", .{needs});
    try std.testing.expect(!space.fits(hyphen, look, .center));
    try std.testing.expect(space.fits(cards.info(.featherweight).name_break, look, .center));
}

comptime {
    for (std.enums.values(cards.Id)) |card| {
        const i = cards.info(card);
        if (i.name.len == 0 or i.about.len == 0) @compileError(@tagName(card) ++ " has no words");
        if (i.gold != (i.catch_line.len > 0)) @compileError(@tagName(card) ++ ": gold/catch");
        if (name_lines.get(card).len == 0) @compileError(@tagName(card) ++ " has no name lines");
    }
}
