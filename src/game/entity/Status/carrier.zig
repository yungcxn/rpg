//! the status carriers' count: the player and every mob slot

const entity_mob = @import("../mob.zig");

pub const count = entity_mob.max + 1;
pub const player = 0;
/// burn and poison take this many times less from the player than from a mob: a stack left alone
/// costs about a half heart
pub const player_eased = 3;
