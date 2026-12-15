//! tall plants you walk through: the plant of each tile and the stalks parting around the player

const std = @import("std");
const art_ground = @import("../art/ground.zig");
const art_base_sheet = @import("../art/base/sheet.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

// a plant stands 1x2 on its tile (its top tile over the row behind), whole px aside so a
// field breaks its grid (less than half a tile: the tile stays readable from the x)
const most_nudge = 2;
// a plant sprite is one tile wide and two tall; the cell shows from the row above its tile
const plant_tiles_wide = 1;
const plant_tiles_high = 2;
const variant_shift = 8;

const hash_x_mul = 374761393;
const hash_y_mul = 668265263;
const hash_fold_mul = 1274126177;
const hash_shift_first = 13;
const hash_shift_last = 16;

fn hash(tile_x: i32, tile_y: i32) u32 {
    const x_bits: u32 = @bitCast(tile_x);
    const y_bits: u32 = @bitCast(tile_y);
    var mixed = x_bits *% hash_x_mul +% y_bits *% hash_y_mul;
    mixed = (mixed ^ (mixed >> hash_shift_first)) *% hash_fold_mul;
    return mixed ^ (mixed >> hash_shift_last);
}

// the plant's sprite on tile tx, ty as the world places it
pub fn stand(kind: art_ground.flora.Plant, tile_x: i32, tile_y: i32) engine_shaders_layout.Sprite {
    const cells = art_ground.flora.tall_plants.get(kind).stand;
    const roll = hash(tile_x, tile_y);
    const nudge: i32 = @as(i32, @intCast(roll % (2 * most_nudge + 1))) - most_nudge;

    const x: f32 = @floatFromInt(tile_x * engine_shaders_layout.tile_px + nudge);
    const y: f32 = @floatFromInt((tile_y - 1) * engine_shaders_layout.tile_px);
    const cell = cells[(roll >> variant_shift) % cells.len];
    return engine_sheet_cell.sprite(x, y, cell, plant_tiles_wide, plant_tiles_high);
}

// someone wading: the tile under their feet and what grows there
pub const Wade = struct {
    tx: i32,
    ty: i32,
    kind: art_ground.flora.Plant,

    pub const none: Wade = .{ .tx = -1, .ty = -1, .kind = .none };
};

pub fn wade_at(tall: []const art_ground.flora.Plant, map_width: usize, foot: [2]f32) Wade {
    if (foot[0] < 0 or foot[1] < 0) return .none;

    const tile_x: usize = @intFromFloat(foot[0] / engine_shaders_layout.tile_px);
    const tile_y: usize = @intFromFloat(foot[1] / engine_shaders_layout.tile_px);
    if (tile_x >= map_width or tile_y * map_width + tile_x >= tall.len) return .none;

    const kind = tall[tile_y * map_width + tile_x];
    if (kind == .none) return .none;
    return .{ .tx = @intCast(tile_x), .ty = @intCast(tile_y), .kind = kind };
}

fn is_tall(cell_bits: u32) bool {
    const cell: engine_shaders_layout.Cell = @bitCast(cell_bits);
    const rect = art_ground.flora.tall_rect;
    const in_columns = cell.tx >= rect[0] and cell.tx <= rect[2];
    return in_columns and cell.ty >= rect[1] and cell.ty <= rect[3];
}

// the tile a placed plant stands on (its nudge is under half a tile)
fn sprite_tile(sprite: engine_shaders_layout.Sprite) [2]i32 {
    const tile_x: i32 = @intFromFloat(@round(sprite.x / engine_shaders_layout.tile_px));
    const tile_y: i32 = @intFromFloat(@round(sprite.y / engine_shaders_layout.tile_px) + 1);
    return .{ tile_x, tile_y };
}

// a world prop as drawn while `wade` wades: null for the plant they stand in (drawn parted
// behind them, `parted`), its row neighbors bent away from them, everything else as is
pub fn shown(prop: engine_shaders_layout.Sprite, wade: Wade) ?engine_shaders_layout.Sprite {
    if (wade.kind == .none or !is_tall(prop.cell)) return prop;

    const tile = sprite_tile(prop);
    if (tile[1] != wade.ty) return prop;
    if (tile[0] == wade.tx) return null;
    if (@abs(tile[0] - wade.tx) != 1) return prop;

    var out = prop;
    var cell: engine_shaders_layout.Cell = @bitCast(lean_of(prop.cell));
    cell.flip = tile[0] < wade.tx;
    out.cell = @bitCast(cell);
    return out;
}

fn lean_of(cell: u32) u32 {
    for (std.enums.values(art_ground.flora.Plant)) |kind| {
        if (kind == .none) continue;
        const plant = art_ground.flora.tall_plants.get(kind);
        for (plant.stand) |stand_cell| if (stand_cell == cell) return plant.lean;
    }
    return cell;
}

// the plant `wade` stands in, bent apart around them
pub fn parted(wade: Wade) engine_shaders_layout.Sprite {
    var sprite = stand(wade.kind, wade.tx, wade.ty);
    sprite.cell = art_ground.flora.tall_plants.get(wade.kind).parted;
    return sprite;
}

// the band of stalks over the legs of a body `tiles` wide whose sprite's left edge is `x`
// and feet are at `feet_y`, frame `step` of the walk's two steps
pub fn front(wade: Wade, x: f32, feet_y: f32, step: u1) engine_shaders_layout.Sprite {
    const cell = art_ground.flora.tall_plants.get(wade.kind).front[step];
    return engine_sheet_cell.sprite(x, feet_y - engine_shaders_layout.tile_px, cell, 1, 1);
}

test "the plant you stand in parts, its row neighbors lean away, the rest stands" {
    const t = std.testing;
    const wade: Wade = .{ .tx = 10, .ty = 7, .kind = .wheat };
    try t.expect(shown(stand(.wheat, 10, 7), wade) == null);
    const right = shown(stand(.wheat, 11, 7), wade).?;
    const left = shown(stand(.wheat, 9, 7), wade).?;
    const lean = art_ground.flora.tall_plants.get(.wheat).lean;
    var right_cell: engine_shaders_layout.Cell = @bitCast(right.cell);
    const left_cell: engine_shaders_layout.Cell = @bitCast(left.cell);
    try t.expect(!right_cell.flip and left_cell.flip);
    right_cell.flip = false;
    try t.expectEqual(lean, @as(u32, @bitCast(right_cell)));

    const below = stand(.wheat, 10, 8);
    try t.expectEqual(below, shown(below, wade).?);
    const far = stand(.wheat, 12, 7);
    try t.expectEqual(far, shown(far, wade).?);
    // not wading: untouched
    try t.expectEqual(stand(.wheat, 10, 7), shown(stand(.wheat, 10, 7), .none).?);
}

test "every placed plant maps back to its tile, nudged at most 2 px" {
    for (0..40) |index| {
        const tile_x: i32 = @intCast(index * 7 % 96);
        const tile_y: i32 = @intCast(1 + index * 5 % 62);
        for ([_]art_ground.flora.Plant{ .wheat, .reeds, .foxglove }) |kind| {
            const sprite = stand(kind, tile_x, tile_y);
            const tile_left: f32 = @floatFromInt(tile_x * engine_shaders_layout.tile_px);
            try std.testing.expectEqual([2]i32{ tile_x, tile_y }, sprite_tile(sprite));
            try std.testing.expect(@abs(sprite.x - tile_left) <= most_nudge);
            try std.testing.expect(is_tall(sprite.cell));
        }
    }
}

// the lowest tile of a sprite cell `tiles_high` tiles high shows art
fn drawn(cell_bits: u32, tiles_high: u8) bool {
    const cell: engine_shaders_layout.Cell = @bitCast(cell_bits);
    return !art_base_sheet.tile_empty(cell.tx, cell.ty + tiles_high - 1);
}

test "every flora cell shows art" {
    const flora = art_ground.flora;
    for (flora.trees.values) |cell| try std.testing.expect(drawn(cell, 4));
    for ([_]u32{ flora.short, flora.short_gold }) |cell| try std.testing.expect(drawn(cell, 3));
    for ([_]u32{ flora.tall, flora.broad }) |cell| try std.testing.expect(drawn(cell, 5));
    for (std.enums.values(flora.Mix)) |mix| for (0..flora.patch_w.len) |index| {
        try std.testing.expect(drawn(flora.patch(mix, index), 2));
    };
    for ([_]art_ground.flora.Plant{ .wheat, .reeds, .foxglove }) |kind| {
        const plant = flora.tall_plants.get(kind);
        for (plant.stand) |cell| try std.testing.expect(drawn(cell, 2));
        try std.testing.expect(drawn(plant.parted, 2) and drawn(plant.lean, 2));
        try std.testing.expect(drawn(plant.front[0], 1) and drawn(plant.front[1], 1));
    }
}
