//! the wolf in the game

const Player = @import("../../Player.zig");

/// in and back he has cues and pictures of his own (wolf/Change.zig)
pub fn own_change(player: *const Player) bool {
    return player.mode == .morph and player.drawn_id() == .wolf;
}
