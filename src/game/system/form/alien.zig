//! the alien in the game: his change is his own (alien/Change.zig)

const Player = @import("../../Player.zig");

/// in and back he has cues and pictures of his own
pub fn own_change(player: *const Player) bool {
    return player.mode == .morph and player.drawn_id() == .alien;
}
