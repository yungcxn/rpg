//! where the card binder's art sits in the menu atlas under the skill tree

const std = @import("std");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const base_sheet = @import("../base/sheet.zig");
const skilltree = @import("skilltree.zig");
const card_rows = @import("card_rows.zig");

fn part(x: f32, y: f32, place: card_rows.Place) engine_shaders_layout.Sprite {
    const at_x = x - @as(f32, @floatFromInt(place.dx));
    const at_y = y - @as(f32, @floatFromInt(place.dy));
    const ty = card_rows.first_ty + place.ty;
    return skilltree.part(at_x, at_y, @intCast(place.tx), @intCast(ty), place.w, place.h);
}

pub fn folio(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.folio);
}

pub fn face(i: usize, x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.face(i));
}

pub fn half(i: usize, x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.half(i));
}

pub fn thumb(i: usize, x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.thumb(i));
}

pub fn edge(frame: usize, x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.edge(frame));
}

pub fn back(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.back);
}

pub fn back_thumb(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.back_thumb);
}

pub fn back_half(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.back_half);
}

pub fn mini(frame: usize, lit: bool, x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.mini(frame, lit));
}

pub fn mini_back(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.mini_back);
}

pub fn mini_empty(x: f32, y: f32) engine_shaders_layout.Sprite {
    return part(x, y, card_rows.mini_empty);
}

fn tile_empty(tx: usize, ty: usize) bool {
    return base_sheet.menu_tile_empty(tx, card_rows.first_ty + ty);
}

fn area_filled(place: card_rows.Place) bool {
    for (0..place.h) |dy| for (0..place.w) |dx| {
        if (tile_empty(place.tx + dx, place.ty + dy)) return false;
    };
    return true;
}

fn area_any(place: card_rows.Place) bool {
    for (0..place.h) |dy| for (0..place.w) |dx| {
        if (!tile_empty(place.tx + dx, place.ty + dy)) return true;
    };
    return false;
}

test "the atlas holds every card piece where the layout says, and is as tall as it should be" {
    const t = std.testing;
    const img = base_sheet.menu;
    try t.expectEqual(@as(u32, (card_rows.first_ty + card_rows.rows) * 16), img.h);
    try t.expect(card_rows.first_ty >= skilltree.base_ty + 12);
    try t.expect(area_filled(card_rows.folio));
    for (0..21) |i| {
        for ([_]card_rows.Place{ card_rows.face(i), card_rows.half(i), card_rows.thumb(i) }) |p| {
            try t.expect(area_any(p));
        }
    }
    for (0..5) |k| {
        try t.expect(area_any(card_rows.edge(k)));
        try t.expect(area_any(card_rows.mini(k, true)) and area_any(card_rows.mini(k, false)));
    }
    for ([_]card_rows.Place{
        card_rows.back,
        card_rows.back_thumb,
        card_rows.back_half,
        card_rows.mini_back,
        card_rows.mini_empty,
    }) |p| try t.expect(area_any(p));
}
