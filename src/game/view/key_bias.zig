//! the nudges to a sprite's sort key that put it just behind or in front of its neighbour

pub const wade_back: f32 = -0.1;
pub const wade_front: f32 = 0.3;
pub const sword_behind: f32 = -0.5;
pub const sword_front: f32 = 0.5;
// Dreck's flat lies on the foe it is wiped on, whose feet stand up to this far below his
pub const wiping: f32 = 26;
// a wet streak over a foe and what it wears
pub const wiped_on: f32 = 0.02;
pub const carried: f32 = 0.1;
pub const ripple: f32 = 0.2;
pub const shot: f32 = 2;
// a mob's bars and pips over every world sprite (never under a tree, a wall or the player; the
// user 2026-12-17), among themselves in their mobs' order: past any map's y
pub const overhead: f32 = 1e6;
pub const tripod_head: f32 = 0.01;
pub const tripod_lens: f32 = 0.02;
pub const muzzle_flash: f32 = 0.01;
// a body's own light over it (Ebur's bow)
pub const lit: f32 = 0.01;
// the vampire's bite clings over the mob it holds: in front of a body standing this far below
pub const clinging: f32 = 32;
