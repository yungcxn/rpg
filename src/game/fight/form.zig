//! the player's bodies: the human and the forms the skill tree opens

const std = @import("std");

pub const Id = enum(u8) { human, wolf, cyborg, vampire, pirate, alien, zombie, dragon };

/// the forms a ring opens: every one but the human
pub const non_human = std.enums.values(Id)[1..];

comptime {
    std.debug.assert(std.enums.values(Id)[0] == .human);
}
