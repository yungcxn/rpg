//! the body frame of a strip per swing phase that the player's poses and px blade's specs share

// a 4 frame strip holds its slash through the contact (a 5 frame strip draws each phase)
pub const four = [5]u8{ 0, 1, 1, 2, 3 };
// Shears' snip: the first blade's cut, then the off hand's on its own frame (the second cut
// half way through the active part, combat.phase)
pub const snips = [5]u8{ 0, 1, 2, 3, 3 };
