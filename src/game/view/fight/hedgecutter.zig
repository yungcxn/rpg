//! Hedgecutter's wall of brambles as drawn
const engine_fixed = @import("engine:fixed.zig");
const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemWeaponHedgecutter = @import("../../system/weapon/Hedgecutter.zig");

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    for (seen.runs.hedgecutter.walls.items) |wall| {
        if (!wall.stands()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |tile| {
            const box = engine_fixed.box_to_float(SystemWeaponHedgecutter.tile_box(wall.at[tile]));
            const sprite = engine_sheet_cell.sprite(
                box[0],
                box[1],
                SystemWeaponHedgecutter.cell(wall, tile),
                1,
                1,
            );
            if (engine_cull.casts_in(sprite, seen.cam, seen.view)) sorted.add(sprite);
        }
    }
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    return false;
}
