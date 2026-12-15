//! a class's branch row: from a move of `from`, a `press` (light or heavy) `at` ticks after the
// move's chain window opens (0: the window itself, later: a late press), with the stick
// `want`ed and, if `hit`, only after the blade landed, starts `to`; `turn` faces the stick first

const combat = @import("combat.zig");

// the moves a row applies to; the chain's lights are the class's first `Class.lights`
pub const Group = enum(u8) { lights, early_lights, last_light, heavies };

// what a row asks of the stick: `any` takes every stick, even none
pub const Want = enum(u8) { any, forward, back, side };

from: Group,
press: combat.Press,
want: Want = .any,
at: u16 = 0,
hit: bool = false,
to: combat.Move,
turn: bool = false,
