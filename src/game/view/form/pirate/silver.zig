//! the silver out of his coat as drawn: what lies in the grass, what stands on it

const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Ground = @import("Ground.zig");
const art_form_pirate_silver = @import("../../../art/form/pirate/silver.zig");
const Silver = @import("../../../system/form/pirate/Silver.zig");

/// a piece in the fingers' hold is the most: about 60 runs
pub const max_sprites = Silver.most * 100;

// what lies there is under all who stand near
const under_all = 60;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32) void {
    for (&game.silver.drops) |*drop| {
        if (!drop.is_seen()) continue;
        var layer: Layer = undefined;
        const at: [2]f64 = .{ @floatFromInt(drop.at[0]), @floatFromInt(drop.at[1]) };
        const key: f32 = @floatCast(at[1]);
        layer.begin(cam);
        const ground: Ground = .of(game, cam);
        layer.floats = ground.has_water;
        const shade = ground.shade(layer.lit_pen());
        art_form_pirate_silver.ground(drop.piece, layer.lit_pen(), shade, at, drop.frame());
        layer.put(sorted, key - under_all);
        layer.begin(cam);
        layer.floats = ground.has_water;
        art_form_pirate_silver.stands(drop.piece, layer.lit_pen(), at, drop.frame());
        layer.put(sorted, key);
    }
}
