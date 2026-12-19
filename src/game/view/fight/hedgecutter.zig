//! Hedgecutter's wall of brambles as drawn
const fixed = @import("engine:fixed.zig");
const FightSeen = @import("Seen.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Hedgecutter = @import("../../system/weapon/Hedgecutter.zig");

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    for (seen.runs.hedgecutter.walls.items) |wall| {
        if (!wall.stands()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |tile| {
            const box = fixed.box_to_float(Hedgecutter.tile_box(wall.at[tile]));
            const sprite = cell.sprite(
                box[0],
                box[1],
                Hedgecutter.cell(wall, tile),
                1,
                1,
            );
            if (cull.casts_in(sprite, seen.cam, seen.view)) sorted.add(sprite);
        }
    }
}

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}
