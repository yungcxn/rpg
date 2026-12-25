//! what a kind with moves of its own keeps between ticks, a row for each such mob

const entity_mob = @import("../mob.zig");

/// the kind's own word: a kite's the eighth of the turn round it he stands in, 0 none; the
/// Phase of a flesh mob
phase: u8 = 0,
/// a kite's: the eighths he walked round it, one way up, the other down; an ogre's: his blows on
/// `place`; a demon's: the flames on him; a suit's: 1 since the case was struck shut on him; a
/// sack man's: 1 once his spin met the player
count: i8 = 0,
/// a spot on the ground in subpixels: where an ogre's club broke it, a butcher's hook is
place: @Vector(2, i32) = .{ 0, 0 },

/// ticks before the attack that rests comes again (kind.zig Attack.rest)
rest: u16 = 0,
/// ticks of its own: a suit's breath left out of his cloud
clock: u16 = 0,
/// which of its looks stands there, 1 the first: a cursed swordsman's; 0 not drawn yet
level: u8 = 0,

pub const Table = @import("engine:data/slots.zig").Of(@This(), entity_mob.max);
