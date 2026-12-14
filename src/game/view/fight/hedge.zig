//! Hedgecutter's wall of brambles as drawn
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const engine = @import("engine");
const Hedge = @import("../../systems/weapons/Hedge.zig");

pub fn add_hedges(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.runs.hedge.walls.items) |wall| {
        if (!wall.stands()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |tile| {
            const box = Hedge.tile_box(wall.at[tile]);
            const sprite = engine.cell.sprite(box[0], box[1], Hedge.cell(wall, tile), 1, 1);
            if (engine.cull.casts_in(sprite, cam, view)) sorted.add(sprite);
        }
    }
}
