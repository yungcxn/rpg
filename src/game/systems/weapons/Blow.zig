//! a landed blow on a mob, as the held class's cut hook gets it

/// the mob struck, from where, from behind it or not
mob: usize,
from: @Vector(2, f32),
back: bool,
/// the hp it took (0: clinked, rolled or turned off) and whether the blow breaks a guard
taken: u16,
breaks: bool,
