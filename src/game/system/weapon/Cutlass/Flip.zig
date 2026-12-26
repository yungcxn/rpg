//! the coin that decides: thrown off his thumb, over his palm its side, which nothing tells before

const flip = @import("../../../art/form/pirate/pistol/flip.zig");

const Flip = @This();

/// the ground under it, field px as `feet_middle` is, px over that
pub const Spot = struct { at: [2]f32, up: f32 };

/// the tick it left his thumb
thrown_at: u32,
thumb: Spot,
/// 8 px over his open hand
palm: Spot,
/// null until it lies over his palm; rolled on that tick, not before
side: ?flip.Side = null,
known_at: u32 = 0,
