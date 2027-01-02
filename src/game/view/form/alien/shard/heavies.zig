//! what the Shard's heavies draw in the land, a file each, named as their files in the system

/// each has
///   max_sprites: the most it adds
///   add(*Drawing, *const Game): called while the Shard is awake, whatever he holds by then
///   lights(*glow.Lit, *const Game): its light by night, where it has one
pub const cowboy = @import("cowboy.zig");
