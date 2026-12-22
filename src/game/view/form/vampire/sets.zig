//! the vampire's found weapon sets and his mist step on the world, each file through one layer

const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");
const player_look = @import("../../../player/look.zig");

const files = .{
    @import("bats.zig"),      @import("vein.zig"), @import("shadow.zig"), @import("bloodslash.zig"),
    @import("mist_step.zig"),
};

// a swap keeps the last set's fx flying beside the next one's
pub const max_sprites = blk: {
    var sum: usize = 0;
    for (files) |file| sum += file.max_sprites;
    break :blk sum;
};

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    if (player.form != .vampire or player.mode == .morph) return;
    const on_ground = player_look.drawn(player, player_look.sprite_at(player, look.draw_t));
    var body = on_ground;
    body.y -= player.hop_lift();
    // begin sets what it reads: a default would copy its whole 100 KB
    var layer: Layer = undefined;
    inline for (files) |file| {
        layer.begin(cam);
        file.add(sorted, &layer, game, body, cull.bottom(on_ground));
    }
}

/// mob i's sprite raised while a set holds or throws it off the ground (its feet_up keeps the
/// shadow there); a set that lifts none has no `lift`
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    inline for (files) |file| {
        if (comptime @hasDecl(file, "lift")) file.lift(game, i, sprite);
    }
}

test {
    _ = @import("test_sets.zig");
    inline for (files) |file| _ = file;
}
