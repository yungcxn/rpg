//! what of the irons his moves and his picture go by: on which side of him they are

const combat = @import("../fight/combat.zig");
const fight_form_zombie_irons = @import("../fight/form/zombie/irons.zig");

const ZombieIrons = @This();

/// they lie ahead of him, not behind
ahead: bool = false,
/// where about him they are, 36 places to a round, from his right on, clockwise
place: u8 = 0,

/// the move a press starts as they lie: they come past him to his other side
pub fn pressed(self: *const ZombieIrons, move: combat.Move) combat.Move {
    return if (move == .light1 and self.ahead) fight_form_zombie_irons.jerks_back else move;
}

test "irons: light brings them past him from where they lie" {
    const t = @import("std").testing;
    var own: ZombieIrons = .{};
    try t.expectEqual(.light1, own.pressed(.light1));
    own.ahead = true;
    try t.expectEqual(fight_form_zombie_irons.jerks_back, own.pressed(.light1));
    try t.expectEqual(.heavy, own.pressed(.heavy));
}
