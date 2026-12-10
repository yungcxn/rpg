//! what the current swing has already hit, so a blade out for many ticks hits each thing once
// FIXME: a 6 line file read only by Hits.zig (and reset in Game.zig): Hits.Swing beside the
// code that sets it

landed: bool = false,
rang: bool = false,
kicked: bool = false,
robots: u16 = 0,
