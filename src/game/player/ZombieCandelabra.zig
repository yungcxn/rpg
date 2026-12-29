//! what of the candelabra his moves and his picture go by: where it lies, who is ahead, its wax

const combat = @import("../fight/combat.zig");
const fight_form_zombie_candelabra = @import("../fight/form/zombie/candelabra.zig");

const ZombieCandelabra = @This();

/// upright, or lying there for the next light to go on from
pub const Lies = enum { upright, felled, swept, on_big, ground };

lies: Lies = .upright,
/// a big one stands where it would fall
big_ahead: bool = false,
/// what he tears it up from is a big one's back
tears_big: bool = false,
/// all its wax is back
whole: bool = true,
/// ticks since he turned round with it as he stood
since_turned: u16 = turned_long_ago,

const turned_long_ago = @import("std").math.maxInt(u16);

/// the move a press starts as it lies
pub fn pressed(self: *const ZombieCandelabra, move: combat.Move) combat.Move {
    if (move != .light1) return move;
    return switch (self.lies) {
        .upright => if (self.big_ahead) fight_form_zombie_candelabra.fells_big else move,
        .felled => fight_form_zombie_candelabra.sweeps,
        .swept, .ground => fight_form_zombie_candelabra.tears,
        .on_big => fight_form_zombie_candelabra.grinds,
    };
}

/// the held `move` is at an end: let go, or nothing is left to draw up
pub fn round_over(self: *const ZombieCandelabra, held: bool) bool {
    return self.whole or !held;
}

test "candelabra: a light goes on from where it lies, a heavy is always the same" {
    const t = @import("std").testing;
    const own = fight_form_zombie_candelabra;
    var it: ZombieCandelabra = .{};
    try t.expectEqual(.light1, it.pressed(.light1));
    it.big_ahead = true;
    try t.expectEqual(own.fells_big, it.pressed(.light1));
    const goes_on = [_]combat.Move{ own.fells_big, own.sweeps, own.tears, own.grinds, own.tears };
    for (@import("std").enums.values(Lies), goes_on) |lies, move| {
        it.lies = lies;
        try t.expectEqual(move, it.pressed(.light1));
        try t.expectEqual(.heavy, it.pressed(.heavy));
    }
    it.whole = false;
    try t.expect(it.round_over(false) and !it.round_over(true));
}
