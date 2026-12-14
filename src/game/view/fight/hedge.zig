//! Hedgecutter's wall of brambles as drawn
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const engine = @import("engine");
const Hedge = @import("../../systems/weapons/Hedge.zig");

pub fn add_hedges(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    for (game.hedge.walls.items) |w| {
        if (!w.stands()) continue;
        var it = w.up.iterator(.{});
        while (it.next()) |k| {
            const b = Hedge.tile_box(w.at[k]);
            const sp = engine.cell.sprite(b[0], b[1], Hedge.cell(w, k), 1, 1);
            if (engine.cull.casts_in(sp, cam, view)) sorted.add(sp);
        }
    }
}
