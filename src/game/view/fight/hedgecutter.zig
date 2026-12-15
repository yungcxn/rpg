//! Hedgecutter's wall of brambles as drawn
const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemsWeaponsHedgecutter = @import("../../systems/weapons/Hedgecutter.zig");

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    for (seen.runs.hedgecutter.walls.items) |wall| {
        if (!wall.stands()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |tile| {
            const box = SystemsWeaponsHedgecutter.tile_box(wall.at[tile]);
            const sprite = engine_sheet_cell.sprite(
                box[0],
                box[1],
                SystemsWeaponsHedgecutter.cell(wall, tile),
                1,
                1,
            );
            if (engine_cull.casts_in(sprite, seen.cam, seen.view)) sorted.add(sprite);
        }
    }
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shaders_layout.Sprite, _: f32) bool {
    return false;
}
