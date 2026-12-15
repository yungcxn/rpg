//! Hedgecutter's wall of brambles as drawn
const Sorted = @import("../Sorted.zig");
const engine_cull = @import("engine:cull.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemsWeaponsHedgecutter = @import("../../systems/weapons/Hedgecutter.zig");

pub fn add_hedges(
    sorted: *Sorted,
    hedge: *const SystemsWeaponsHedgecutter,
    cam: [2]f32,
    view: [2]f32,
) void {
    for (hedge.walls.items) |wall| {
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
            if (engine_cull.casts_in(sprite, cam, view)) sorted.add(sprite);
        }
    }
}
