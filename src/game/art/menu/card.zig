//! where the card binder's art sits in the menu atlas under the skill tree

const std = @import("std");
const engine_shader_layout = @import("engine:shader/layout.zig");
const base_sheet = @import("../base/sheet.zig");
const skilltree = @import("skilltree.zig");
const card_row = @import("card_row.zig");

fn part(x: f32, y: f32, place: card_row.Place) engine_shader_layout.Sprite {
    const at_x = x - @as(f32, @floatFromInt(place.dx));
    const at_y = y - @as(f32, @floatFromInt(place.dy));
    const ty = card_row.first_ty + place.ty;
    return skilltree.part(at_x, at_y, @intCast(place.tx), @intCast(ty), place.w, place.h);
}

pub fn folio(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.folio);
}

pub fn face(i: usize, x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.face(i));
}

pub fn half(i: usize, x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.half(i));
}

pub fn thumb(i: usize, x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.thumb(i));
}

pub fn edge(frame: usize, x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.edge(frame));
}

pub fn back(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.back);
}

pub fn back_thumb(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.back_thumb);
}

pub fn back_half(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.back_half);
}

pub fn mini(frame: usize, lit: bool, x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.mini(frame, lit));
}

pub fn mini_back(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.mini_back);
}

pub fn mini_empty(x: f32, y: f32) engine_shader_layout.Sprite {
    return part(x, y, card_row.mini_empty);
}

fn tile_empty(tx: usize, ty: usize) bool {
    return base_sheet.menu_tile_empty(tx, card_row.first_ty + ty);
}

fn area_filled(place: card_row.Place) bool {
    for (0..place.h) |dy| for (0..place.w) |dx| {
        if (tile_empty(place.tx + dx, place.ty + dy)) return false;
    };
    return true;
}

fn area_any(place: card_row.Place) bool {
    for (0..place.h) |dy| for (0..place.w) |dx| {
        if (!tile_empty(place.tx + dx, place.ty + dy)) return true;
    };
    return false;
}

test "the atlas holds every card piece where the layout says, and is as tall as it should be" {
    const t = std.testing;
    const img = base_sheet.menu;
    try t.expectEqual(@as(u32, (card_row.first_ty + card_row.rows) * 16), img.h);
    try t.expect(card_row.first_ty >= skilltree.base_ty + 12);
    try t.expect(area_filled(card_row.folio));
    for (0..21) |i| {
        for ([_]card_row.Place{ card_row.face(i), card_row.half(i), card_row.thumb(i) }) |p| {
            try t.expect(area_any(p));
        }
    }
    for (0..5) |k| {
        try t.expect(area_any(card_row.edge(k)));
        try t.expect(area_any(card_row.mini(k, true)) and area_any(card_row.mini(k, false)));
    }
    for ([_]card_row.Place{
        card_row.back,
        card_row.back_thumb,
        card_row.back_half,
        card_row.mini_back,
        card_row.mini_empty,
    }) |p| try t.expect(area_any(p));
}
