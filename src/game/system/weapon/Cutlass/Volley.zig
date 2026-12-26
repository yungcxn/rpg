//! every whole x shot at once: whom, in which order, out of which hand

const entity_mob = @import("../../../entity/mob.zig");
const flip = @import("../../../art/form/pirate/pistol/flip.zig");

/// a strip frame after its fire it is in its foe
pub const Ball = struct {
    foe: u8,
    due: u32,
    way: [2]f32,
    /// the last its foe takes
    last: bool,
    grave: bool = false,
    /// under a skull it beats a plate off a banger
    sheds: bool = false,
    nth: u16,

    pub const takes = 2;
};

pub const Phase = enum {
    /// the coin's face is up, he drops his hand to his belt or tears his coat open
    draws,
    shoots,
    /// the last smoke; the coat falls shut
    ends,
    /// out of the turf, after bones
    pulls,
    /// out of the air, after a skull
    catches,
};

side: flip.Side,
/// a marked foe is behind him: both hands to both sides out of the coat, else from the hip
whirls: bool = false,
phase: Phase = .draws,
/// the tick this phase began
since: u32 = 0,
/// the marked foes, nearest first, `count` of them: every mob of the game has room
order: [entity_mob.max]u8 = @splat(0),
count: u8 = 0,
/// balls or pairs shot so far, and the tick of the next
beat: u16 = 0,
due: u32 = 0,
/// px his coat is open to each side, `cloak.widest` at most, 0: shut
coat: u8 = 0,
/// a pistol is in that hand, 0 his sword hand: under the skull he throws each away as it is empty
armed: [2]bool = .{ false, true },
/// nobody wears the whole x: one honest shot, two on the skull, at `order`'s first if there is one
honest: bool = false,
/// balls shot so far, those of who fell meanwhile too: place `at` of `order` in round `round` is
/// next, `rounds` in all
ball: u16 = 0,
at: u8 = 0,
round: u8 = 0,
rounds: u8 = 1,
/// the running beat is one of the short ones, and the hand that shot last in it
quick: bool = false,
hand: u1 = 1,
/// the last ball is out: his arms come down on `due`
spent: bool = false,
/// the ground took one: a grave a volley
dug: bool = false,
/// out of each hand, not in its foe yet
flying: [2]?Ball = @splat(null),

const Volley = @This();

/// its ball is out, or it is gone and is passed by
pub fn passes(volley: *Volley) void {
    volley.ball += 1;
    volley.at += 1;
    if (volley.at < volley.count) return;
    volley.at = 0;
    volley.round += 1;
}
