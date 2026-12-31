//! when the player and what he holds are not drawn: the hurt blink, and under water

const Game = @import("../Game.zig");

const blink_ticks = 4;

/// the blink stops with the world: the body rides the rewind seen
pub fn off(game: *const Game) bool {
    if (game.drowning != null) return under(game);
    const cool = game.vitals.hurt_cool;
    return cool / blink_ticks % 2 == 1 and !game.worn.rewind.holding();
}

/// the flood has him under
pub fn under(game: *const Game) bool {
    return if (game.drowning) |drowning| drowning.is_under() else false;
}
