//! the status carriers' count: the player and every mob slot

const entity_mob = @import("../mob.zig");

pub const count = entity_mob.max + 1;
