//! a class's branch row: a press after a move of a group starts another move

const combat = @import("combat.zig");

// the moves a row applies to; the chain's lights are the class's first `Class.lights`
pub const Group = enum(u8) { lights, early_lights, last_light, heavies };

// `any` takes every stick, even none
pub const Want = enum(u8) { any, forward, back, side };

from: Group,
press: combat.Press,
// the stick held
want: Want = .any,
// ticks after the move's chain window opens (0: the window itself, later: a late press)
at: u16 = 0,
// only once the blade landed
hit: bool = false,
to: combat.Move,
// faces the stick first
turn: bool = false,
