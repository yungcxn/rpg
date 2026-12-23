//! what a kind with moves of its own keeps between ticks, a row for each such mob

const entity_mob = @import("../mob.zig");

/// the kind's own word: a kite's the eighth of the turn round it he stands in, 0 none; an ogre's
/// Phase
phase: u8 = 0,
/// a kite's: the eighths he walked round it, one way up, the other down; an ogre's: his blows on
/// `place`
count: i8 = 0,
/// a spot on the ground in subpixels: where an ogre's club broke it
place: @Vector(2, i32) = .{ 0, 0 },

pub const Table = @import("engine:data/slots.zig").Of(@This(), entity_mob.max);
