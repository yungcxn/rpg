//! Hedgecutter's wall of brambles as drawn

const art = @import("../../art/art.zig");
const Game = @import("../../Game.zig");
const items = @import("../../player/items.zig");
const Sorted = @import("../Sorted.zig");
const cull = @import("engine").cull;

pub fn add_hedges(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.hedge.walls.items) |w| {
        if (!w.stands()) continue;
        var it = w.up.iterator(.{});
        while (it.next()) |k| {
            const b = Game.Hedge.tile_box(w.at[k]);
            const sp = art.sprite(b[0], b[1], Game.Hedge.cell(w, k), 1, 1);
            if (cull.casts_in(sp, cam, view)) sorted.add(sp);
        }
    }
}
