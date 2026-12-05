// where the card binder's art sits in the menu atlas under the skill tree (tiles of 16 px, from
// tile row first_ty): the folio, the 21 faces, halves, thumbs, kind edges, the lattice back and
// the hud minis. drawn by agent/tools/px/cards.zig (zig build px -- cards), checked below
const std = @import("std");
const engine = @import("engine");
const sheet = @import("sheet.zig");
const tree_parts = @import("tree_parts.zig");
const Renderer = engine.Renderer;

const Sprite = Renderer.Sprite;

pub const first_ty = 81;
pub const rows = 30;

pub const card_w = 44;
pub const card_h = 60;
pub const thumb_w = 22;
pub const thumb_h = 30;
pub const half_w = 22;
pub const mini_w = 10;
pub const mini_h = 14;

pub const folio_w = 240;
pub const folio_h = 176;
pub const belt_at = [2]f32{ 15, 21 };
pub const belt_pitch = 33;
pub const slot_w = 24;
pub const slot_h = 32;
pub const pocket_at = [2]f32{ 129, 18 };
pub const pocket_pitch = [2]f32{ 52, 76 };
pub const pocket_w = 46;
pub const pocket_h = 62;
pub const plate_at = [2]f32{ 4, 31 };
pub const plate_size = [2]f32{ 38, 23 };

const face_per_row = 20;

fn part(x: f32, y: f32, tx: usize, ty: usize, w: u8, h: u8) Sprite {
    return tree_parts.part(x, y, @intCast(tx), @intCast(first_ty + ty), w, h);
}

pub fn folio(x: f32, y: f32) Sprite {
    return part(x, y, 0, 0, folio_w / 16, folio_h / 16);
}

pub fn face(i: usize, x: f32, y: f32) Sprite {
    return part(x - 2, y - 2, i % face_per_row * 3, 11 + i / face_per_row * 4, 3, 4);
}

pub fn half(i: usize, x: f32, y: f32) Sprite {
    return part(x - 5, y - 2, i * 2, 19, 2, 4);
}

pub fn thumb(i: usize, x: f32, y: f32) Sprite {
    return part(x - 5, y - 1, i * 2, 23, 2, 2);
}

pub fn edge(frame: usize, x: f32, y: f32) Sprite {
    return part(x - 6, y - 2, frame, 25, 1, 4);
}

pub fn back(x: f32, y: f32) Sprite {
    return part(x - 2, y - 2, 6, 25, 3, 4);
}

pub fn back_thumb(x: f32, y: f32) Sprite {
    return part(x - 5, y - 1, 10, 25, 2, 2);
}

pub fn back_half(x: f32, y: f32) Sprite {
    return part(x - 5, y - 2, 12, 25, 2, 4);
}

pub fn mini(frame: usize, lit: bool, x: f32, y: f32) Sprite {
    return part(x - 3, y - 1, frame * 2 + @intFromBool(!lit), 29, 1, 1);
}

pub fn mini_back(x: f32, y: f32) Sprite {
    return part(x - 3, y - 1, 10, 29, 1, 1);
}

pub fn mini_empty(x: f32, y: f32) Sprite {
    return part(x - 3, y - 1, 11, 29, 1, 1);
}

fn tile_empty(tx: usize, ty: usize) bool {
    const img = sheet.menu;
    for (0..16) |row| for (0..2) |k| {
        if (img.texels[((first_ty + ty) * 16 + row) * img.w + tx * 2 + k] != 0) return false;
    };
    return true;
}

fn area_filled(tx: usize, ty: usize, w: usize, h: usize) bool {
    for (0..h) |dy| for (0..w) |dx| if (tile_empty(tx + dx, ty + dy)) return false;
    return true;
}

fn area_any(tx: usize, ty: usize, w: usize, h: usize) bool {
    for (0..h) |dy| for (0..w) |dx| if (!tile_empty(tx + dx, ty + dy)) return true;
    return false;
}

test "the atlas holds every card piece where the layout says, and is as tall as it should be" {
    const t = std.testing;
    const img = sheet.menu;
    try t.expectEqual(@as(u32, (first_ty + rows) * 16), img.h);
    try t.expect(first_ty >= tree_parts.base_ty + 12);
    try t.expect(area_filled(0, 0, folio_w / 16, folio_h / 16));
    for (0..21) |i| {
        try t.expect(area_any(i % face_per_row * 3, 11 + i / face_per_row * 4, 3, 4));
        try t.expect(area_any(i * 2, 19, 2, 4));
        try t.expect(area_any(i * 2, 23, 2, 2));
    }
    for (0..5) |k| {
        try t.expect(area_any(k, 25, 1, 4));
        try t.expect(area_any(k * 2, 29, 1, 1) and area_any(k * 2 + 1, 29, 1, 1));
    }
    try t.expect(area_any(6, 25, 3, 4) and area_any(10, 25, 2, 2) and area_any(12, 25, 2, 4));
    try t.expect(area_any(10, 29, 1, 1) and area_any(11, 29, 1, 1));
}
