//! where the skill tree menu's pieces sit in the menu atlas under the tree

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const base_sheet = @import("../base/sheet.zig");
const atlas = @import("atlas.zig");
const art_hud = @import("../hud.zig");
const arm_band = @import("../form/cyborg/arm_band.zig");

pub const base_ty = atlas.tree_rows + atlas.branches * atlas.node_rows;

pub const slot_px = [2]u8{ 32, 48 };
pub const slot_anchor = [2]f32{ 16, 44 };

pub const slot_locked = 0;
pub const slot_rim = 8;
pub const slot_dear = 9;
pub const slot_levels = 10;
pub const level_rings = 5;

pub fn stage_slot(stage: u8) u8 {
    return 1 + stage;
}

pub fn level_slot(level_ring: u8) u8 {
    return slot_levels + level_ring - 1;
}

pub const ring_frames = 14;
pub const ring_first_radius = 6;
pub const arc_frames = 20;

pub const Small = enum(u8) { glint, light_big, light_mid, light_dot, capsule_pink, capsule_red };

pub const board_size = [2]u8{ 243, 38 };
pub const board_name_y = 10;
pub const board_about_y = 26;
pub const board_text_x = [2]u8{ 22, 232 };
pub const tag_size = [2]u8{ 82, 16 };
pub const tag_text_y = 5;
pub const tag_text_inset = 8;
pub const tag_middles = 2;
pub const tag_end_w = tag_size[0] - 16 - tag_middles * 16;

pub fn part(x: f32, y: f32, tx: u8, ty: u8, w: u8, h: u8) layout.Sprite {
    const size: layout.Size = .{
        .w = @intCast(w),
        .h = @intCast(h),
        .screen = true,
        .second_page = true,
    };
    const cell: layout.Cell = .{ .tx = tx, .ty = ty };
    return .{ .x = x, .y = y, .cell = @bitCast(cell), .size = @bitCast(size) };
}

pub fn node(branch: u8, slot: u8, x: f32, y: f32) layout.Sprite {
    const tx: u8 = slot * 2;
    const ty: u8 = atlas.tree_rows + branch * atlas.node_rows;
    return part(x - slot_anchor[0], y - slot_anchor[1], tx, ty, 2, 3);
}

pub fn petal(branch: u8, snow: bool, big: bool, x: f32, y: f32) layout.Sprite {
    const tx: u8 = atlas.petal_tx + @as(u8, @intFromBool(snow)) * 2 + @intFromBool(big);
    return part(x - 8, y - 8, tx, atlas.tree_rows + branch * atlas.node_rows, 1, 1);
}

pub fn ring(radius: u8, sand: bool, x: f32, y: f32) layout.Sprite {
    const f: u8 = (radius - ring_first_radius) * 2 + @intFromBool(sand);
    return part(x - 24, y - 24, f % 20 * 3, base_ty + f / 20 * 3, 3, 3);
}

pub fn arc(step: u8, x: f32, y: f32) layout.Sprite {
    return part(x - 16, y - 16, (step - 1) * 2, base_ty + 6, 2, 2);
}

pub fn small(which: Small, x: f32, y: f32) layout.Sprite {
    return part(x - 8, y - 8, @backingInt(which), base_ty + 8, 1, 1);
}

pub fn board(x: f32, y: f32) layout.Sprite {
    return part(x, y, 0, base_ty + 9, 16, 3);
}

pub fn tag_piece(x: f32, y: f32, tile: u8, tiles: u8) layout.Sprite {
    return part(x, y, 16 + tile, base_ty + 9, tiles, 1);
}

fn tile_empty(tx: usize, ty: usize) bool {
    return base_sheet.menu_tile_empty(tx, ty);
}

test "the atlas holds every piece where the layout says" {
    const t = std.testing;
    const img = base_sheet.menu;
    try t.expectEqual(@as(u32, atlas.w / 8), img.w);
    try t.expect(img.h >= (base_ty + 12) * 16);
    for (0..atlas.branches) |b| {
        for (0..atlas.slots) |slot| {
            const tx: usize = slot * 2;
            var any = false;
            for (0..3) |dy| for (0..2) |dx| {
                any = any or !tile_empty(tx + dx, atlas.tree_rows + b * atlas.node_rows + dy);
            };
            try t.expect(any);
        }
        const ty = atlas.tree_rows + b * atlas.node_rows;
        for (0..atlas.petal_tiles) |k| try t.expect(!tile_empty(atlas.petal_tx + k, ty));
    }
    for (0..ring_frames * 2) |f| {
        var any = false;
        for (0..3) |dy| for (0..3) |dx| {
            any = any or !tile_empty(f % 20 * 3 + dx, base_ty + f / 20 * 3 + dy);
        };
        try t.expect(any);
    }
    for (0..arc_frames) |i| {
        var any = false;
        for (0..2) |dy| for (0..2) |dx| {
            any = any or !tile_empty(i * 2 + dx, base_ty + 6 + dy);
        };
        try t.expect(any);
    }
    for (0..6) |i| try t.expect(!tile_empty(i, base_ty + 8));
    for (0..16) |i| try t.expect(!tile_empty(i, base_ty + 9) or !tile_empty(i, base_ty + 10));
    for (16..22) |i| try t.expect(!tile_empty(i, base_ty + 9));
}

test "the signs baked into the tree are the ones the hud shows" {
    const t = std.testing;
    try t.expectEqual(std.enums.values(arm_band.Arm).len, atlas.arm_signs.len);
    inline for (atlas.arm_signs, 0..) |name, i| {
        try t.expectEqualStrings(@tagName(@as(arm_band.Arm, @fromBackingInt(i))), name);
        const shown: layout.Cell = @bitCast(@field(art_hud.set_sign, name)[0]);
        try t.expectEqual(atlas.sign_column(i), shown.tx);
        try t.expectEqual(atlas.sign_row, shown.ty);
    }
}

test "the level slots follow the dear bud and the burst petals follow the slots" {
    const t = std.testing;
    try t.expectEqual(@as(u8, slot_dear + 1), level_slot(1));
    try t.expectEqual(@as(u8, atlas.slots - 1), level_slot(level_rings));
    try t.expectEqual(@as(u8, atlas.slots * 2), atlas.petal_tx);
    try t.expect((atlas.petal_tx + atlas.petal_tiles) * 16 <= atlas.w);
}
