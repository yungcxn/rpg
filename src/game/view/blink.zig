//! the hurt blink: when the player and what he holds are not drawn

const Game = @import("../Game.zig");

const blink_ticks = 4;

/// the blink stops with the world: the body rides the rewind seen
pub fn off(game: *const Game) bool {
    const cool = game.vitals.hurt_cool;
    return cool / blink_ticks % 2 == 1 and !game.worn.rewind.holding();
}
