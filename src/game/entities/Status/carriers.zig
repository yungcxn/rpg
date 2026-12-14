//! the status carriers' count: the player and every mob slot

const mobs_types = @import("../mobs/types.zig");

pub const count = mobs_types.max + 1;
